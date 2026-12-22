# Requisitos

> Revisão 2 — 2026-12-21. Legenda de fase: **MVP** · **FUT** (futuro). Prioridade: **A** essencial · **M** importante · **B** desejável.

## 1. Requisitos Funcionais (RF)

### Exploração e mundo
| ID | Requisito | Fase | Prio |
|---|---|---|---|
| RF-01 | Mover o personagem em mapa 2D visto de cima (tilemap), com colisão. | MVP | A |
| RF-02 | Controle por toque (joystick virtual ou tocar-para-andar); teclado (WASD/setas) no desktop. | MVP | A |
| RF-03 | Botão "Interagir" perto de NPC/objeto. | MVP | A |
| RF-04 | Transição entre mapas (vila ⇄ região ⇄ dungeon). | MVP | A |
| RF-05 | Barreiras que se abrem ao concluir desafios (flags). | MVP | A |
| RF-06 | Viagem rápida entre regiões desbloqueadas. | FUT | B |
| RF-07 | Inventário (chaves/cosméticos). No MVP, chaves são flags. **Nunca** loot boxes. | FUT | B |

### Diálogo e narrativa
| ID | Requisito | Fase | Prio |
|---|---|---|---|
| RF-10 | Caixa de diálogo com nome, retrato opcional, texto progressivo, botão avançar. | MVP | A |
| RF-11 | Diálogos em arquivos JSON, não no código. | MVP | A |
| RF-12 | Fala condicional por flag (antes/depois do desafio). | MVP | M |
| RF-13 | Escolhas com ramificação. | FUT | B |
| RF-14 | **Personagem Mentor inspirado em pessoa real** (professor e mentor do usuário), como NPC guia da história. **Pré-requisitos (bloqueantes):** autorização por escrito da pessoa retratada para uso do nome, da aparência estilizada e do papel no jogo público, guardada fora do repositório; descrição feita pelo usuário (sem coletar fotos ou dados de redes sociais); a pessoa pode pedir alteração ou remoção a qualquer momento (versões futuras e site; o histórico público do Git permanece, ADR-015). Sprite gerado por `tools/art/make-character.ps1`. Pedido do usuário em 2026-12-22. **Definido no ADR-015: "Conselheiro Gabriel", guia de tutoriais e dicas.** | MVP (Módulo 3) | A |

### Desafios
| ID | Requisito | Fase | Prio |
|---|---|---|---|
| RF-20 | Múltipla escolha. | MVP | A |
| RF-21 | Prever a saída. | MVP | A |
| RF-22 | Completar lacunas (fichas de um banco de tokens). | MVP | A |
| RF-23 | Ordenar linhas (arrastar; indentação faz parte da linha). | MVP | A |
| RF-24 | Achar o bug (tocar a linha; correção opcional). | MVP | A |
| RF-25 | Comandos do personagem (grade; `andar/virar/repetir/se`). Fora do ranking no MVP. | MVP | M |
| RF-26 | Código em fonte monoespaçada com realce básico para **pseudocódigo pt-BR e Python** (MVP); C# e Kotlin no FUT (tokenizador já testado com fixtures no MVP). | MVP/FUT | M |
| RF-27 | Feedback imediato: certo/errado, explicação, dica após erro. | MVP | A |
| RF-28 | Desafios funcionam offline (validação local para feedback). | MVP | A |
| RF-29 | Códex (glossário dos conceitos aprendidos). | FUT | M |
| RF-30 | Comparação "mesmo código em Python/C#/Kotlin". | FUT | M |
| RF-31 | Regiões de C# e Kotlin. | FUT | A |

### Conta, progresso e ranking
| ID | Requisito | Fase | Prio |
|---|---|---|---|
| RF-40 | Jogar como **convidado** (somente local, nenhum dado no servidor). | MVP | A |
| RF-41 | Criar conta e entrar com **e-mail + senha** (sem confirmação por e-mail). | MVP | A |
| RF-41a | No cadastro, exibir **uma vez** um **código de recuperação** com opção de copiar e instrução para guardar; exigir confirmação "guardei meu código". | MVP | A |
| RF-41b | **Recuperar acesso** informando e-mail + código de recuperação + nova senha; após sucesso, novo código é gerado e exibido. | MVP | A |
| RF-41c | **Gerar novo código** quando logado (invalida o anterior). | MVP | A |
| RF-41d | Logout revoga a sessão no servidor (`/auth/v1/logout`) e apaga tokens locais. | MVP | A |
| RF-42 | Migrar progresso de convidado para a conta ao criá-la (inclui respostas guardadas na fila). | MVP | M |
| RF-43 | Apelido público único (3–16, `[A-Za-z0-9_]`, sem diferenciar maiúsculas), filtrado por lista de palavras proibidas. | MVP | A |
| RF-44 | Save local e sincronização com a nuvem quando online. | MVP | A |
| RF-45 | Respostas corretas enviadas **em lote** ao servidor para validação; só desafios validados contam no ranking. | MVP | A |
| RF-46 | Ranking: top 50 (apelido + pontos) e minha posição; **só aparecem jogadores com opt-in** e não banidos. | MVP | A |
| RF-47 | Cadastro com: faixa etária (13–15, 16–17, 18+; menores de 13 bloqueados), aceite dos termos e da política (caixas desmarcadas, versão gravada), ciência/consentimento do responsável para 13–17, opt-in de ranking **desmarcado**. | MVP | A |
| RF-48 | **Excluir minha conta** e todos os dados, dentro do jogo. | MVP | A |
| RF-49 | Alterar apelido; ativar/desativar participação no ranking. | MVP | M |
| RF-50 | OAuth Google/GitHub. | FUT | B |
| RF-51 | Ranking por turma (código de convite), conquistas. | FUT | B |
| RF-52 | Exportar meus dados — MVP por solicitação ao e-mail de contato. | FUT | M |
| RF-53 | **Não haverá** chat, mensagens entre jogadores, texto livre público (exceto apelido moderado), anúncios ou compras. | MVP | A |

### Configurações
| ID | Requisito | Fase | Prio |
|---|---|---|---|
| RF-60 | Volume música/efeitos, mudo. | MVP | M |
| RF-61 | Tamanho de texto (normal/grande). | MVP | M |
| RF-62 | Links para política de privacidade, termos e créditos/licenças. | MVP | A |
| RF-63 | Exibir versão do jogo e botão "verificar atualização" (PWA). | MVP | M |

## 2. Requisitos Não Funcionais (RNF)

| ID | Requisito | Fase |
|---|---|---|
| RNF-01 | **Custo R$ 0**: nada que exija cartão ou cobrança por uso. | MVP |
| RNF-02 | Android: versão mínima = `min_sdk` padrão do Godot 4.8 (registrar no Módulo 0; **SUPOSIÇÃO** API 24+). | MVP |
| RNF-03 | Web: Chrome Android e **Safari iOS** (versão mínima medida no Módulo 1 com o iPhone do usuário), sem COOP/COEP (single-threaded). | MVP |
| RNF-04 | Download web inicial ≤ **15 MB comprimido** (meta; valor medido em `docs/ENVIRONMENT.md`). APK de desenvolvimento sem meta. | MVP |
| RNF-05 | ≥ 30 FPS em Android intermediário e iPhone de teste. | MVP |
| RNF-06 | Textos em pt-BR externalizados. | MVP |
| RNF-07 | Conteúdo em arquivos versionados com linter no CI. | MVP |
| RNF-08 | Jogável offline após o 1º carregamento (exceto login, ranking). | MVP |
| RNF-09 | Cliente usa **somente** a chave `sb_publishable_...`; chaves `sb_secret_...` só no ambiente das Edge Functions. Nenhum segredo no repositório público. | MVP |
| RNF-10 | Tabelas com RLS ativada **e sem GRANT** ao Data API para `anon`/`authenticated`; todo acesso via RPC com `GRANT EXECUTE` explícito. | MVP |
| RNF-11 | Conformidade com **LGPD** e **ECA Digital**: dados mínimos, privacidade por padrão, consentimento, política em linguagem acessível, exclusão de conta. | MVP |
| RNF-12 | Acessibilidade: contraste AA, alvos de toque ≥ 48 dp (≈ 9 mm), não depender só de cor. | MVP |
| RNF-13 | Assets com licença compatível (preferência CC0), registrados em `assets/LICENSES.md`. | MVP |
| RNF-14 | Testes automatizados de validadores, simulador, linter, fila de sync, save e regras do backend (local/Docker). | MVP |
| RNF-15 | Deploy Web automático via GitHub Actions; APK construído localmente. | MVP |
| RNF-16 | Submissão/ranking < 2 s em 4G (exceto projeto pausado). | MVP |
| RNF-17 | Suportar uma turma de **40 alunos cadastrando-se no mesmo Wi-Fi** (mesmo IP) em 10 minutos — limites do Auth ajustados. | MVP |
| RNF-18 | Sem SDKs de terceiros de analytics, anúncios ou rastreamento. | MVP |
