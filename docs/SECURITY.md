# Segurança, Anti-trapaça, LGPD e ECA Digital

> **Revisão 3 (2026-12-23):** a 1.0 não tem backend, contas nem ranking (ADR-018). As seções sobre Supabase, RLS, RPCs, anti-trapaça, autenticação, apelido, sincronização e LGPD de conta ficam **suspensas**, como referência para o futuro. Na 1.0 nenhum dado sai do aparelho. Partes novas (grade, duelos, eventos de história, Montar o programa) são detalhadas no plano de cada módulo.

> Revisão 2 — 2026-12-21. **O repositório é PÚBLICO**: tudo o que é commitado, e todo artifact ou log do GitHub Actions, deve ser tratado como publicado.

## 1. Chaves e segredos

| Item | Onde fica | Público? |
|---|---|---|
| URL do projeto + chave **`sb_publishable_...`** | Config do cliente (`backend_config.gd`) e *Actions variables* (keepalive) | **Sim, por design.** A proteção vem de grants, RLS e RPCs |
| Chave **`sb_secret_...`** | Somente no ambiente das **Edge Functions** (injetada pelo Supabase) e no painel | **Nunca** no app, no repositório, em workflows ou em logs |
| Chaves legadas `anon`/`service_role` | **Não usar** (em depreciação) | — |
| Senha do Postgres (prod) | Gerenciador de senhas do usuário | Nunca no repositório |
| Dumps e backups do banco | Disco do usuário, fora do repositório, em arquivo `.7z` com senha (AES-256) | **Nunca** no repositório nem em artifacts do Actions (contêm e-mails = dados pessoais) |
| Keystore de debug | Gerada e gerenciada pelo Godot, fora do projeto | — |
| Keystore de release (futuro) | Fora do repositório, com 2 backups | Nunca no repositório |
| `export_presets.cfg` | Commitado **sem** senhas, sem `script_encryption_key` e sem caminhos pessoais. As credenciais ficam em `.godot/export_credentials.cfg` (ignorado) | — |
| `.env`, `supabase/.env`, `local.properties` | Ignorados | — |

**Antes de cada push:** revisar o diff. **Opcional:** usar o *secret scanning / push protection* do GitHub, gratuito em repositório público.

## 2. Banco de dados (Supabase)

- **RLS ativada em todas as tabelas**, como defesa em profundidade.
- **Nenhum GRANT de tabela** para `anon` ou `authenticated`. Todo acesso passa por RPC.
- Funções `SECURITY DEFINER` seguem estas regras:
  - `SET search_path = ''` e nomes totalmente qualificados;
  - checam `auth.uid()` e a existência do perfil;
  - recebem `REVOKE EXECUTE ... FROM public, anon` e `GRANT EXECUTE ... TO authenticated`;
  - **única exceção:** `ping`, liberada para `anon`.
- Schema `private` não exposto ao Data API. Contém:
  - `challenge_keys`
  - `recovery_codes`
  - `blocked_words`
  - `heartbeat`
  - `recovery_attempts`
- Limites de tamanho: `save_states.data` ≤ 64 KB; apelido com 3 a 16 caracteres.
- Toda mudança no banco é feita por migração versionada, testada no Supabase **local** antes de `prod`. Alterações manuais no painel de `prod` são proibidas.
- Depois de cada migração em `prod`, rodar o **Security Advisor**. O critério é zero itens de nível ERROR.

## 3. Anti-trapaça no ranking

**Princípio:** o cliente envia respostas, nunca pontos.

**Funcionamento de `submit_answers(items)`:**
1. Exige `auth.uid()` com perfil existente e não banido. Um JWT de conta já excluída gera erro, e nada é recriado.
2. **Limites por usuário** (não por IP, para não prejudicar uma turma no mesmo Wi-Fi):
   - até 25 itens por lote;
   - até 6 lotes por minuto;
   - até 120 itens por hora.

   Ao exceder, retorna o código `RATE_LIMIT`. O cliente trata isso como "tentar depois" (backoff) e não perde a fila. O MVP tem cerca de 25 desafios, então um aluno que jogou tudo offline sincroniza em um único lote.
3. Para cada item:
   - confere se o desafio existe e se `ranked = true`;
   - compara a resposta, normalizada, com `private.challenge_keys` (incluindo alternativas aceitas);
   - registra em `attempts`;
   - se a resposta estiver certa e o desafio ainda não tiver sido concluído, insere em `completions` com `points_awarded = challenges.points`.
4. **Sem bônus no MVP.** O ranking é a soma dos pontos. O teto é a soma de todos os desafios ranqueados.
5. **Heurísticas apenas marcam `flagged` para revisão manual**, nunca punem automaticamente:
   - muitas respostas *erradas* enviadas ao servidor (o cliente só envia respostas certas, então erros indicam manipulação);
   - envios **fora de lote** em ritmo humano impossível.

   Lotes vindos da fila offline são ignorados por essas heurísticas.

**Limitações assumidas:**
- As respostas estão no pacote do jogo, necessário para jogar offline. Usar hash não resolve, porque o espaço de respostas é pequeno.
- Desafios `command_sequence` ficam com `ranked = false` no MVP.
- Contas múltiplas não são impedidas. A mitigação futura é ranking por turma com código de convite.

## 4. Autenticação e recuperação por código

- Login com e-mail + senha:
  - senha com no mínimo 8 caracteres, conforme a política do Supabase Auth;
  - confirmação de e-mail desativada;
  - **sem SMTP**.
- O e-mail **não é verificado** e só serve para login. Ele nunca é exibido a outros jogadores.
- Os *Rate Limits* do Auth são ajustados no painel para comportar 40 cadastros do mesmo IP em 10 minutos. A configuração é revisada após o beta.
- **Logout** chama `/auth/v1/logout`, que revoga o refresh token, e apaga os tokens locais.

**Código de recuperação:**
| Aspecto | Definição |
|---|---|
| Geração | No servidor (`create_profile` / `regenerate_recovery_code`), com gerador criptográfico (`gen_random_bytes`). São 16 caracteres Crockford Base32 (≈ 80 bits), exibidos como `XXXX-XXXX-XXXX-XXXX` |
| Armazenamento | Apenas o **hash bcrypt** (`pgcrypto crypt(..., gen_salt('bf', 10))`) em `private.recovery_codes`. O código em texto puro existe só na resposta da RPC e na tela do jogador |
| Exibição | Uma única vez, com botão "copiar" e orientação para anotar ou tirar print. O jogador precisa marcar "guardei meu código" antes de continuar. O jogo **não** salva o código localmente |
| Uso | Edge Function `recover-account` recebe e-mail + código + nova senha. Se o código for válido: troca a senha via API admin, encerra todas as sessões (*sign out global*), invalida o código e gera e exibe um novo |
| Limites | Por conta: 5 falhas → `locked_until` de 1 hora; 10 falhas em 24 h → 24 horas de bloqueio. Por IP: 10 tentativas por hora (`private.recovery_attempts`; o IP fica guardado como hash e é apagado após 24 h) |
| Respostas | Mensagem genérica ("e-mail ou código inválido"), igual para e-mail inexistente, código errado e conta bloqueada. Tempo de resposta uniforme |
| Regeneração | Quando logado, "Gerar novo código" invalida o anterior |
| Logs | O código e o hash nunca vão para logs (verificado no teste S21) |
| Risco residual | Quem perder o código e a senha perde a conta. Ver R8: o jogo lembra periodicamente de guardar o código |

## 5. Apelido e moderação
- Regex `^[A-Za-z0-9_]{3,16}$`; unicidade por `lower(nickname)`.
- Comparação normalizada com `private.blocked_words`, que trata acentos e leetspeak (`0→o`, `1→i`, `3→e`, `4→a`, `5→s`, `@→a`).
- O administrador (usuário, pelo painel e SQL) pode renomear um jogador para `jogador_XXXX`, aplicar `banned = true` e revisar casos `flagged`.
- Não existe outro texto livre público.

## 6. LGPD

| Exigência | Como atendemos |
|---|---|
| Base legal | Consentimento (art. 7º, I) para a conta e o ranking. Melhor interesse do adolescente (art. 14) |
| **Dados mínimos** | E-mail (só para login), apelido, faixa etária (não a data de nascimento), registros de consentimento, progresso e datas. **Não coletamos:** nome real, telefone, localização, contatos, identificadores de publicidade, analytics de terceiros |
| Consentimento | Caixas desmarcadas, com versão e data gravadas: termos/política, ranking (opt-in, separado) e ciência/consentimento do responsável para 13–17 |
| Transparência | `web/privacy.html` e `web/termos.html` em linguagem simples, voltada a adolescentes. O controlador e o contato aparecem como **suportealgoritmia@gmail.com** (PERGUNTA sobre incluir nome). A política informa: operador (Supabase), local de armazenamento, retenção, direitos e ausência de anúncios |
| Direitos | **Exclusão no jogo** (Edge Function `delete-account` → cascata). Acesso, correção e portabilidade por e-mail no MVP |
| Transferência internacional | Região São Paulo se disponível no plano Free. Caso contrário, isso é declarado na política |
| Retenção (proposta) | Contas sem login por 24 meses: aviso e exclusão. `attempts` com mais de 90 dias: apagados ou agregados. Hash de IP de recuperação: 24 h. Backups: apenas os 3 últimos dumps mensais. **PERGUNTA** ao usuário para confirmar |
| Segurança | Grants/RLS, HTTPS, segredos fora do cliente, origem dedicada no GitHub Pages, backups cifrados |
| Incidente | Revogar chaves, avaliar a comunicação à ANPD e aos titulares, registrar em `docs/OPERATIONS.md` |
| Convidado | Nenhum dado pessoal sai do aparelho |

## 7. ECA Digital (Lei 15.211/2025)

> **Status: análise preliminar.** O Auditor usou fontes secundárias. **Toda afirmação abaixo deve ser conferida no texto oficial** (Planalto) **e no Decreto 12.880/2026, além dos guias da ANPD, antes do Módulo 9b** (pré-condição bloqueante). Informações apuradas: vigência desde **17/03/2026**; aplica-se a produtos e serviços de TI direcionados a crianças e adolescentes ou de **acesso provável** por eles. Um jogo educativo para estudantes de 13 anos ou mais se enquadra.

| Tema (a verificar no texto oficial) | Medida no projeto |
|---|---|
| Privacidade e proteção **por padrão** (configuração mais protetiva) | Ranking **desligado** por padrão; perfil sem dados além do apelido; convidado sem servidor |
| Minimização de dados e vedação de perfilamento para publicidade | Sem anúncios, sem analytics de terceiros, sem perfilamento. Os dados servem só para jogar e para o ranking |
| Vedação de *loot boxes* em jogos | Nenhuma caixa de recompensa aleatória, compra ou moeda. Recompensas são determinísticas |
| Comunicação entre usuários e riscos de contato | **Sem chat, mensagens, amizades ou perfis públicos detalhados.** O único dado público é o apelido moderado + pontos, e somente com opt-in |
| Supervisão parental e vinculação a responsável (o alcance para jogos sem interação social é **a verificar**) | MVP: para 13–17, o jogador declara que o responsável está ciente e concorda, e o jogo oferece um texto para compartilhar com ele. **Se o texto oficial exigir mais** (ex.: consentimento verificável ou conta do responsável para menores de 16), implementar antes do M9b ou restringir a conta na nuvem dessa faixa ao modo convidado |
| Aferição de idade (o guia da ANPD cita prazo de adequação em mar/2027 — **a verificar**) | Faixa etária autodeclarada, sem coleta de documentos. Reavaliar quando o guia definitivo for publicado. A autodeclaração pode ser insuficiente em contextos de risco; o jogo não tem conteúdo impróprio |
| Linguagem acessível | Política e termos com resumo em tópicos curtos, em linguagem para adolescentes |
| Canal de denúncia e resposta | E-mail de contato na política e nas configurações. Futuro: botão "denunciar apelido" |

## 8. Disponibilidade e backup
- **Keepalive:** o workflow agendado (a cada 3 dias) chama `ping()`, que **grava** uma linha em `private.heartbeat`. O GitHub desativa workflows agendados após **60 dias** sem atividade no repositório; por isso existe o checklist "volta às aulas" em `docs/OPERATIONS.md`:
  1. abrir o painel do Supabase e restaurar o projeto, se ele estiver pausado;
  2. reativar o workflow;
  3. testar login e ranking.
- **Backup:** uma vez por mês, o usuário roda `supabase db dump` (dados + schema) na própria máquina e compacta com senha. O backup **nunca** vai para o repositório nem para artifacts. Ficam guardados os 3 últimos dumps. A restauração é testada no Supabase local (M8c e a cada 6 meses).

## 9. Cadeia de suprimentos
- Addons somente de fontes oficiais, com versão fixada e licença registrada.
- GitHub Actions:
  - versões fixadas;
  - `permissions:` mínimas (deploy do Pages: `pages: write`, `id-token: write`);
  - sem `pull_request_target` com checkout de código de terceiros.
- Dependabot e secret scanning ativados no repositório público.
