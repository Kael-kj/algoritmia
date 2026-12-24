# Registro de Decisões (ADR)

> Revisão 2 — 2026-12-21. Incorpora a auditoria `docs/AUDIT_PLANNING.md` e as respostas do usuário.
> Status possíveis: **Aceita** (aprovada pelo usuário) · **Aceita (técnica)** (detalhe técnico derivado de uma decisão aceita, sem escolha nova do usuário) · **Proposta** (aguarda aprovação).

---

## ADR-001 — Motor/tecnologia do jogo
- **Status:** **Aceita** — 2026-12-21
- **Contexto:** RPG 2D com mapa explorável (tilemap), Web/PWA + Android, custo zero, desenvolvedor com experiência prévia em programação. O usuário cogitou inicialmente Kotlin + Compose (citado na conversa inicial com o coordenador; não era requisito).
- **Opções:** Godot 4 (GDScript) · Flutter + Flame · Kotlin + Compose / Compose Multiplatform Web · Godot com C# (descartada: sem export Web no Godot 4).
- **Decisão:** **Godot 4.8.x** (estável desde 10/12/2026, edição padrão — não a .NET), GDScript, renderer *Compatibility*, export Web **single-threaded** com PWA. Versão fixada; não atualizar no meio de um módulo.
- **Justificativa:** tilemap/colisão/câmera nativos; um projeto gera Web e Android; single-threaded dispensa SharedArrayBuffer/COOP/COEP (funciona em hospedagem estática e no Safari iOS); GDScript parecido com Python.
- **Critério de reversão:** se o spike do Módulo 1 falhar no Safari iOS (tela preta, travamento ou < 20 FPS na cena de teste) sem solução em 2 sessões de trabalho → reavaliar com **Flutter + Flame**.

## ADR-002 — Backend
- **Revisão 3 (2026-12-23):** **suspensa na 1.0** pelo ADR-018 (sem contas, nuvem nem ranking). Vale de novo se o futuro trouxer contas.
- **Status:** **Aceita** — 2026-12-21
- **Decisão:** **Supabase Free**. Desenvolvimento e testes com **Supabase CLI local (Docker Desktop)**; projeto na nuvem usado como **staging/produção** (`reinos-prod`; um segundo projeto de nuvem `reinos-staging` é opcional — limite Free: 2 projetos ativos).
- **Justificativa:** pontuação derivada no servidor e ranking via SQL; Firebase Spark não tem Cloud Functions nem agregação no servidor; VPS grátis sem cartão é rara.
- **Consequências:** pausa por inatividade no Free (ver ADR-011); dependência de fornecedor mitigada por Postgres portável.

## ADR-003 — Anti-trapaça no ranking
- **Revisão 3 (2026-12-23):** **suspensa na 1.0** pelo ADR-018 (sem contas, nuvem nem ranking). Vale de novo se o futuro trouxer contas.
- **Status:** **Aceita (técnica)** — 2026-12-21 (revisada após auditoria M4)
- **Decisão:** o cliente envia *respostas*, nunca pontos. RPC **em lote** `submit_answers(items)` (até 25 itens) valida contra `private.challenge_keys` e grava `completions` uma vez por desafio. Ranking = soma no servidor. **Sem bônus de 1ª tentativa no MVP** (tentativas offline não chegam ao servidor, o bônus seria sem sentido). Heurísticas de trapaça só **marcam** (`flagged`) para revisão manual, nunca punem automaticamente, e ignoram envios em lote de fila offline.
- **Limitação aceita:** as respostas estão no pacote do jogo (necessário offline). Teto de pontos = soma dos desafios.
- `command_sequence` fica `ranked = false` no MVP.

## ADR-004 — Autenticação e recuperação de conta
- **Revisão 3 (2026-12-23):** **suspensa na 1.0** pelo ADR-018 (sem contas, nuvem nem ranking). Vale de novo se o futuro trouxer contas.
- **Status:** **Aceita** — 2026-12-21
- **Contexto:** o SMTP embutido do Supabase só entrega para membros da equipe do projeto e tem limite de 2 e-mails/h; SMTP próprio com domínio custa dinheiro.
- **Decisão:** convidado local + conta **e-mail + senha**, **sem SMTP no MVP** (confirmação de e-mail desativada; o e-mail é só identificador de login e não é verificado). Recuperação por **código de recuperação** exibido uma única vez no cadastro, guardado no servidor apenas como **hash** (bcrypt via `pgcrypto`), regenerável quando logado. Fluxo e limites em SECURITY.md §4.
- **Implementação:** a troca de senha via código exige a API administrativa do Auth → **Supabase Edge Function** `recover-account` (chave secreta só no ambiente da função, nunca no cliente/repo).
- **Alternativa registrada (não adotada):** login por apelido + senha com e-mail sintético interno (zero e-mail coletado). Reavaliar se a análise do ECA Digital recomendar minimizar ainda mais.
- **Futuro:** OAuth Google/GitHub; SMTP gratuito (Gmail dedicado com senha de app) se a recuperação por código gerar suporte demais.

## ADR-005 — Hospedagem Web e distribuição Android
- **Status:** **Aceita** — 2026-12-21
- **Decisão:**
  1. **Web/PWA é o canal principal em todas as plataformas**, inclusive Android (Chrome → "Instalar app").
  2. Hospedagem: **GitHub Pages** com repositório **público**.
  3. **APK é secundário:** apenas para testes do desenvolvedor, instalado via **ADB** (fora do escopo da verificação de desenvolvedor do Android).
  4. **[Atualizado 2026-12-22]** Publicação inicial pela **conta pessoal** `Kael-kj` (repositório público `Kael-kj/algoritmia`, Pages em `https://kael-kj.github.io/algoritmia/`), autorizada pelo usuário ("Pode publicar"). Regra: **nenhum outro site Pages nesta conta** enquanto o jogo usar essa origem (o armazenamento local é por origem). Migrar para organização continua possível antes do lançamento público (Módulo 13). Texto original da proposta: Para evitar origem compartilhada (auditoria M10), publicar a partir de uma **organização GitHub gratuita dedicada** ao jogo (URL `https://<org>.github.io/`). Alternativa sem organização: publicar pela conta pessoal e não hospedar nenhum outro site Pages nessa conta. Não é pré-requisito do Módulo 0 nem do Módulo 1.
- **Risco documentado (não adotado agora):** *Android developer verification* em vigor no Brasil desde 30/09/2026 para dispositivos certificados; expansão global prevista para 2027. Opções futuras para distribuir APK a alunos: conta de **distribuição limitada** (grátis, até 50 aparelhos; confirmar se o perfil de pagamentos do Google exige cartão) ou conta completa (**US$ 25**, viola o orçamento — só com decisão explícita do usuário). Ver R7.

## ADR-006 — Formato do conteúdo
- **Status:** **Aceita (técnica)**
- **Decisão:** JSON por região em `game/content/pt_BR/`, `schema_version`, IDs estáveis/imutáveis, linter automático; seed de respostas do servidor gerado do mesmo JSON.

## ADR-007 — Diálogos
- **Status:** **Aceita (técnica)**
- **Decisão:** sistema próprio mínimo em JSON (linear + condição por flag + ações). Dialogic avaliado no futuro.

## ADR-008 — Arte e áudio
- **Status:** **Aceita (técnica)**
- **Decisão:** Kenney (CC0) como base visual única 16×16, fontes OFL com acentos, áudio CC0; registro obrigatório em `assets/LICENSES.md`.

## ADR-009 — Desafios sem digitação
- **Status:** **Aceita** (o usuário aceitou formatos sem execução)
- **Decisão:** todos os desafios por toque/arraste.

## ADR-010 — Escopo do MVP e tom
- **Status:** **Aceita** — 2026-12-21
- **Decisão:** MVP = **Lógica + Python**. C# e Kotlin em versões futuras. Tom da história **épico**. Nome: **Algoritmia** (definido pelo usuário em 2026-12-22; substitui o provisório "Reinos do Código"). Contato público do projeto: **suportealgoritmia@gmail.com**, conta criada só para o jogo, de modo que o e-mail pessoal do usuário não aparece na política nem no repositório.

## ADR-011 — Disponibilidade e backup do Supabase Free
- **Revisão 3 (2026-12-23):** **suspensa na 1.0** pelo ADR-018 (sem contas, nuvem nem ranking). Vale de novo se o futuro trouxer contas.
- **Status:** **Aceita (técnica)** — 2026-12-21
- **Decisão:** RPC `ping()` **grava** um heartbeat; workflow agendado do GitHub Actions a cada 3 dias usando só a chave publishable. Como o GitHub desativa workflows agendados após **60 dias sem atividade** no repositório público, há um checklist de "volta às aulas" (verificar painel, restaurar projeto pausado, reativar workflow). Backup: `supabase db dump` **manual mensal para a máquina do usuário**, compactado com senha, **nunca** no repositório nem em artifacts do Actions (contém dados pessoais). Restauração testada no Supabase local.

## ADR-012 — Idade mínima e ECA Digital
- **Revisão 3 (2026-12-23):** **suspensa na 1.0** pelo ADR-018 (sem contas, nuvem nem ranking). Vale de novo se o futuro trouxer contas.
- **Status:** **Aceita** — 2026-12-21
- **Decisão:** público **13+**. Conta na nuvem permitida a partir de 13 anos com: faixa etária declarada (13–15, 16–17, 18+ — sem data de nascimento), **ciência/consentimento do responsável para 13–17** (mecanismo a validar no texto oficial do ECA Digital — SECURITY.md §7), ranking **opt-in desmarcado**, sem chat/mensagens, sem publicidade, sem perfilamento, sem loot boxes, apelido moderado. Convidado (sem dados no servidor) sempre disponível.

## ADR-013 — Docker/Supabase local adiado
- **Revisão 3 (2026-12-23):** **suspensa na 1.0** pelo ADR-018 (sem contas, nuvem nem ranking). Vale de novo se o futuro trouxer contas.
- **Status:** **Aceita** — 2026-12-22 (decisão do usuário: "Pular Docker por ora")
- **Contexto:** Docker Desktop 4.103.0 e WSL 3.0.5 instalados; VT-x ativo na BIOS (hipervisor rodando). Porém os recursos do Windows *Plataforma de Máquina Virtual*, *WSL* e *Hyper-V*, ativados em 2026-12-21, seguem com instalação pendente: o servicing do Windows (CBS) adia a aplicação a cada reinício ("Deferring startup/shutdown processing at users request"). O Windows também registrou, em 2026-12-18, 5.074 corrupções não reparadas no armazenamento de componentes. O critério 7 do Módulo 0 fica **adiado**, e não reprovado.
- **Decisão:** o Módulo 0 é concluído sem o critério 7. Nada até o Módulo 7 depende do Supabase.
- **Gatilho obrigatório:** antes do **Módulo 8a**, escolher uma destas opções, com aprovação do usuário:
  1. Destravar o Docker com `DISM /Online /Enable-Feature /FeatureName:VirtualMachinePlatform /All` (reinício feito pelo próprio DISM) ou com "Atualizar e reiniciar"; se falhar, `DISM /Online /Cleanup-Image /RestoreHealth`.
  2. Usar um **projeto Supabase Free separado só para desenvolvimento/testes** (sem dados reais, sem cartão), como já previsto no fallback do risco R16. Consequências: pgTAP roda contra a nuvem (exige cuidado para nunca apontar para o projeto de produção), e o teste de restauração de backup do ADR-011 passa a ser feito nesse projeto de desenvolvimento.
- **Não muda:** a stack (Supabase Free) e a arquitetura.

---

## Divergências com o Auditor (AUDIT_PLANNING.md)

| Achado | Recomendação do Auditor | O que foi feito | Justificativa |
|---|---|---|---|
| A3 | Considerar conta/ranking só 18+ (ou 16+) e menores como convidados | **Mantido 13+** com salvaguardas (ADR-012) | Decisão explícita do usuário. Riscos mitigados por dados mínimos, opt-in, ciência do responsável e revisão do texto oficial antes do Módulo 9b (bloqueante) |
| M8 | Incluir 3–5 desafios de amostra de C# e Kotlin no MVP | **Parcial:** sem conteúdo jogável de C#/Kotlin; incluídas **fixtures de teste** (não distribuídas) de C# e Kotlin para validar formato, linter e tokenização | O usuário confirmou MVP = Lógica + Python; as fixtures cobrem o risco técnico apontado (chaves, `;`, indentação) sem custo de conteúdo |
| M10 | Conta/organização dedicada ou Cloudflare Pages | **Organização GitHub dedicada** (gratuita) mantendo GitHub Pages | Usuário escolheu GitHub Pages público; organização resolve a origem compartilhada sem trocar de provedor |
| A1 | Opções (a) Brevo, (b) Gmail dedicado, (c) código de recuperação | **(c)**, por decisão do usuário; (b) registrada como futuro | Zero dependência de e-mail e de terceiro adicional na política |
| C1 | Conta de distribuição limitada para o APK | **Não adotada agora**; APK só via ADB | Usuário decidiu Web/PWA como canal principal; opção mantida como futura |
| B2 | Confirmar ou remover a preferência por Kotlin | **Mantida**, com a fonte indicada | A preferência foi registrada na conversa inicial com o coordenador |

## ADR-014 — Licença do repositório e áudio no iOS
- **Status:** **Aceita** — 2026-12-22 (decisões do usuário após a auditoria do Módulo 1, M1-02 e M1-03)
- **Licença:** código sob **MIT** (`LICENSE`); conteúdo (história, desafios, docs, arte própria) sob **CC BY 4.0** (`LICENSE-CONTENT.md`); arquivos de terceiros mantêm as próprias licenças (`game/assets/LICENSES.md`).
- **Áudio no iOS:** `navigator.audioSession.type = 'ambient'`. O jogo **respeita a chave de silencioso** e não interrompe a música de outros apps. O desbloqueio do áudio dentro do evento de toque continua (`html/head_include`). Consequência: com o iPhone no silencioso, o jogo fica mudo. Uma dica na tela inicial ou nas Configurações (Módulo 7) deve avisar o jogador.

## ADR-015 — Personagem Mentor: Conselheiro Gabriel (RF-14)
- **Status:** **Aceita** — 2026-12-22 (decisões do usuário)
- **Autorização:** a pessoa retratada (professor e mentor do usuário) autorizou por mensagem. A prova fica **com o usuário, fora do repositório**. Ela pode pedir alteração ou remoção a qualquer momento, e isso tem prioridade sobre o conteúdo (vale para versões futuras e o site; o histórico público do Git não é apagado, ver correção abaixo).
- **Nome no jogo:** "Conselheiro Gabriel". Sem sobrenome e sem nenhum dado de contato ou rede social no jogo ou no repositório. Observação registrada: "Gabriel" é o primeiro nome real; o usuário pode trocar por um nome fictício se quiser.
- **Papel:** guia do jogo inteiro. Dá os tutoriais de cada mecânica e as **dicas quando o jogador trava** num desafio (ligado às dicas progressivas dos desafios).
- **Personalidade e tom das falas:** querido e atencioso; explica de forma leve para todos entenderem; não deixa ninguém sair com dúvida; **"não existe dúvida burra"**. As falas dele devem acolher o erro ("Errar faz parte, vamos ver juntos?"), nunca ridicularizar, e sempre terminar com um próximo passo concreto.
- **Aparência:** sprite 16×16 **estilizado** gerado por `tools/art/make-character.ps1`, a partir de uma **descrição** (cabelo, barba, óculos, cor de roupa). Fotos de referência enviadas pelo usuário servem só para essa descrição: **não são salvas no repositório nem incluídas no jogo**.
- **Correção após a auditoria do Módulo 2 (M2-03), 2026-12-22:**
  - a caracterização do personagem (sprite, preset, nome, falas) fica **fora da CC BY 4.0 e da MIT** (todos os direitos reservados, uso só no jogo), registrado em `LICENSE-CONTENT.md`;
  - **limite da remoção:** se a pessoa pedir, o personagem sai das versões futuras e do site publicado, mas o repositório é público: **commits antigos e forks já feitos não podem ser apagados**. **Confirmado pelo usuário em 2026-12-22:** a pessoa autorizou sabendo que o repositório é público e que o histórico permanece.

## ADR-016 — Pontos fixos por dificuldade
- **Status:** **Substituída pelo ADR-020** em 2026-12-23 (antes: Aceita em 2026-12-22). A tabela 10/20/30 continua no verificador, agora como experiência.
- **Decisão:** `points` não é livre: dificuldade 1 = 10, 2 = 20, 3 = 30. O verificador de conteúdo (`bad_points`) reprova qualquer outro valor.
- **Motivo:** o ranking soma pontos (ADR sobre `submit_answers`); com tabela fixa, ninguém infla o ranking escrevendo um desafio fácil que vale muito, e o teto de pontos fica previsível.
- **Consequência:** mudar a tabela exige nova ADR e recálculo no servidor (Módulo 8b).

## ADR-017 — Jogo de história no estilo dos RPGs de Game Boy, com limite de originalidade
- **Status:** **Aceita** — 2026-12-23 (usuário aprovou `docs/PLAN_REVISION_3.md`)
- **Contexto:** o usuário pediu uma história "no estilo Fire Red de Game Boy": andar só em 4 direções, sequência de mapas e história, batalhas e conquistas.
- **Decisão:** o jogo segue o **gênero e a sensação**:
  - andar em grade em 4 direções;
  - cidades ligadas por rotas;
  - rivais que desafiam ao ver o herói;
  - guardião por cidade que dá uma insígnia (aqui, o **Selo**);
  - ponto de descanso e menu de pausa.
- **Limite:** **não copia nenhum jogo existente**:
  - nenhum nome, criatura, personagem, mapa, música, som, sprite ou texto da Pokémon ou de outro jogo;
  - o mundo, o enredo, os personagens, a arte (gerada pelos nossos scripts ou CC0) e a música (CC0) são originais e ficam registrados em `LICENSES.md`.
- **Conferência:** o Auditor verifica a originalidade em cada capítulo.
- **Consequência:** o roteiro vira a Revisão 3, com 8 Selos e uma Torre final.

## ADR-018 — Sem contas, nuvem nem ranking na 1.0
- **Status:** **Aceita** — 2026-12-23 (pedido do usuário: "esquecer ranking e fazer um game de história por enquanto")
- **Decisão:**
  - a 1.0 é um jogo de história **100% local**: save só no aparelho, sem cadastro, sem servidor, sem ranking;
  - os ADR-002, 003, 004, 011, 012 e 013 ficam **suspensos**;
  - os Módulos 8a–11 da Revisão 2 saem do roteiro, como referência no histórico do Git.
- **Consequências:**
  - sem Supabase nem Docker;
  - **nenhum dado pessoal sai do aparelho**, então a LGPD e o ECA Digital se resumem a uma política de privacidade curta dizendo isso;
  - a idade mínima de 13+ continua como público-alvo, sem cadastro que a verifique;
  - custo continua R$ 0.

## ADR-019 — Progressão pedagógica e regras do verificador
- **Status:** **Aceita** — 2026-12-23 (usuário: os desafios atuais são complexos; a meta é levar quem nunca viu lógica até criar a própria lógica)
- **Decisão:**
  - **Uma ideia nova por desafio.**
  - **Ver → praticar → criar em cada Selo.** O "criar" é o tipo *Montar o programa*, avaliado pelo objetivo (qualquer solução que funciona vale).
  - **Do concreto ao abstrato:** ações e setas, depois blocos com palavras, depois pseudocódigo pt-BR.
  - **Python só depois da 1.0**, como tradução dos 8 Selos.
  - **Ordem dos Selos:** Sequência, Repetição, Condição, Variáveis, Repetir enquanto, Lógica combinada, Procedimentos e Listas.
- **Implementação (Módulo 11, 2026-12-24):** `curriculum.json` + `CurriculumData`, código `bad_curriculum`, só na ordem da jornada; os conceitos saem também dos blocos, das condições e das palavras-chave (CONTENT_GUIDE §6d).
- **Garantia:** o verificador de conteúdo (Módulo 11) reprova:
  - conceito usado antes de ser apresentado;
  - mais de um conceito novo num desafio;
  - código maior que o limite do Selo;
  - dificuldade que cai mais de 1 nível entre desafios seguidos.
- **Consequência:** os 5 desafios de exemplo saem do tutorial. Os de Python ficam guardados para o capítulo de Python.

## ADR-020 — Duelos de lógica e experiência
- **Status:** **Aceita** — 2026-12-23 (escolha do usuário: "Duelos de lógica"). Substitui o ADR-016.
- **Decisão:** batalha por turnos com energia do jogador e do rival.
  - **Turno:**
    - **Programar:** mini-desafio. Acertou, o golpe acerta, com dano pela dificuldade; errou, o rival acerta e a explicação aparece.
    - **Dica:** o rival ganha a vez.
    - **Fugir:** só contra rival opcional.
  - **Derrota:** volta ao ponto de descanso sem perder nada.
  - **Experiência:** os pontos 10/20/30 por dificuldade viram experiência, que sobe o nível; o nível aumenta a energia máxima.
  - **Sem farmar:** cada rival luta uma vez; o campo de treino serve para revisão.
  - **Desafios próprios (Módulo 10c, 2026-12-24, aprovado pelo usuário):** errar custa energia e **repete o mesmo desafio** (com as dicas já vistas e sem a explicação, que só aparece no acerto; M10C-01); só o acerto avança. Cada duelo tem desafios exclusivos, em número suficiente para a luta não repetir nenhum, e a revanche começa num ponto sorteado. Motivo: os duelos reaproveitavam os desafios dos terminais e a lista dava voltas, então o aluno via os mesmos problemas e já sabia a resposta.
- **Motivo:** batalha com a cara de RPG clássico, mas onde só se vence **aprendendo**. Errar ensina, em vez de punir.
