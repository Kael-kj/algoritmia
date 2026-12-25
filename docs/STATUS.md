# Estado do projeto

> Atualizado ao fim de cada sessão de trabalho.

## Sessão de 2026-12-22 e 23

### Concluído
- **Módulo 0 (ambiente):** APROVADO COM RESSALVAS (`docs/AUDIT_MODULE_0.md`). Critério 7 (Docker/Supabase local) adiado pelo ADR-013.
- **Módulo 1 (esqueleto + spike):** APROVADO COM RESSALVAS (`docs/AUDIT_MODULE_1.md`, `docs/RESULTS_MODULE_1.md`). FPS 59 no tablet e no iPhone; som e teclado OK nos dois. Tag `m-1` ainda bloqueada pela versão do iOS.
- **Módulo 2 (Mundo): APROVADO** na re-auditoria (`docs/AUDIT_MODULE_2.md`, `docs/RESULTS_MODULE_2.md`). Tag **`m-2`** em `74a8e11`.
- **Módulo 3 (NPCs, diálogo e flags): APROVADO COM RESSALVAS** (`docs/AUDIT_MODULE_3.md`, `docs/RESULTS_MODULE_3.md`). Tag **`m-3`**; CI 51162846140 e deploy 51163006626 verdes; site v0.3.0 publicado.
  - Conselheiro Gabriel na vila, botão "Falar", caixa de diálogo com retrato e texto progressivo;
  - falas em `content/pt_BR/dialogues/*.json` com variantes por flag; `GameState` com flags; porta da casa trancada até a conversa;
  - correções da auditoria: um toque = um avanço (M3-01), `MAX_TEXT` 180 (M3-03);
  - FPS: tablet 60, iPhone ~59 (mesma média do Módulo 2).
- **Módulo 4 (ContentDB, esquema e linter): APROVADO COM RESSALVAS** na re-auditoria (`docs/AUDIT_MODULE_4.md`, `docs/RESULTS_MODULE_4.md`). Tag **`m-4`**; CI 51216315140 e deploy 51216423948 verdes; site v0.4.0 publicado.
  - verificador de conteúdo (19 códigos de erro, um exemplo inválido por código) no build, no CI e no deploy; inclui a regra de frases no código (M3-02);
  - ContentDB carrega o manifesto e a região `tutorial` (5 desafios de exemplo, lógica e Python); exemplos de C# e Kotlin só nos testes;
  - `docs/CONTENT_GUIDE.md`; pontos fixos 10/20/30 (ADR-016);
  - correções da auditoria: M4-01 (ALTO, linter quebrava com lista no lugar de texto), M4-02 (MÉDIO, brechas do `text_in_code`), M4-R1 e BAIXOS.
- **Módulo 5a (tela de desafio, múltipla escolha e prever saída): APROVADO COM RESSALVAS** na segunda re-auditoria (`docs/AUDIT_MODULE_5A.md`, `docs/RESULTS_MODULE_5A.md`). Tag **`m-5a`**; CI 51227744686 e deploy 51227899858 verdes; site v0.5.0 publicado.
  - Pedra do Selo na casa ("Examinar"): desafio de lógica e depois de Python; erro com ✗ + cor, Dica do Conselheiro Gabriel, acerto com ✓, explicação e Continuar;
  - ChoiceValidator + vetores de paridade (`tests/vectors/answers.json`), ChallengeService, `start_challenge` e condições `done`/`not_done` (fecha M4-B7), textos da interface em `content/pt_BR/ui.json`, fonte JetBrains Mono (OFL);
  - correções da auditoria: M5A-01 (ALTO, botões fora da tela com texto longo → rolagem + barra fixa que cresce), M5A-02/03, R1–R5, S1 (CI exige o resumo do GUT), S2;
  - tablet e iPhone: 60 FPS com o desafio aberto, botões ≥ 48 pt/dp, leitura sem zoom.
- **Módulo 5b (lacunas, ordenar linhas e achar o bug): APROVADO COM RESSALVAS** na segunda re-auditoria (`docs/AUDIT_MODULE_5B.md`, `docs/RESULTS_MODULE_5B.md`). CI 51347793124 (132/132) e deploy 51348022420 verdes; site v0.5.1 publicado. Tag **`m-5b`** (iPhone: tudo funcionando, 60 FPS).
  - validadores por tipo (`AnswerValidator`), widgets com base comum (`ChallengeWidget`), 51 vetores de paridade; a Pedra do Selo passa pelos 5 desafios;
  - lacunas: tocar lacuna → ficha ou arrastar a ficha; ordenar: tocar → tocar, arrastar pela alça ou segurando; achar o bug: linha e depois o conserto;
  - correções da auditoria: M5B-01 (rolagem com dedo lento), M5B-02 (testes de gesto), M5B-03 (rolar sobre botões), R1 (barra de rolagem no sentido certo), R2 (sem rolagem dupla) e BAIXOS.
- **Replanejamento — Revisão 3 (jogo de história): APROVADO** pelo usuário em 2026-12-23 (`docs/PLAN_REVISION_3.md`; ADR-017 a ADR-020). Jornada com Vila + 8 Selos + Torre, duelos de lógica, andar em grade, progressão do zero até criar a própria lógica, Python depois da 1.0, sem contas nem ranking. ROADMAP, REQUIREMENTS, PROJECT_OVERVIEW, README e avisos em ARCHITECTURE/SECURITY/TESTING atualizados.
- **Módulo 6 (movimento em grade + D-pad): APROVADO** na re-auditoria (`docs/AUDIT_MODULE_6.md`, `docs/RESULTS_MODULE_6.md`). Tag **`m-6`**; CI 51379442623 (161/161) e deploy 51379761103 verdes; site v0.6.0 publicado; iPhone: tudo funcionando, 60 FPS.
  - herói anda tile a tile em 4 direções (GridMover), toque rápido vira, B corre; D-pad + A/B com multitoque; A age no tile da frente; porta pela chegada no tile;
  - correções da auditoria: M6-01 (o passo para na porta), M6-02 a M6-05 e M6-07.
- **Módulo 7 (save local, tela de título e menu de pausa): APROVADO** na re-auditoria (`docs/AUDIT_MODULE_7.md`, `docs/RESULTS_MODULE_7.md`). Tag **`m-7`**; CI 51404192734 (213/213) e deploy 51404475032 verdes; site v0.7.0 publicado; iPhone (Safari e tela de início): tudo funcionando.
  - save em `user://save.json` com gravação segura, backup, `.bad` para corrompido, migração por versão e save de versão mais nova nunca sobrescrito; salvamento automático (mapa, desafio, conversa) e manual;
  - tela de título (Continuar com resumo, Novo jogo com confirmação, avisos) e menu de pausa (botão Menu, Esc/Tab, Voltar do Android: fecha M5A-S3);
  - achados do tablet: camada invisível engolia os toques do título; Voltar duplicado do Android fechava o menu recém-aberto;
  - correções da auditoria: M7-01 (testes das guardas; um teste deixava um mundo solto na raiz) a M7-08; M6-R1 fechado (porta em campo aberto, mapa de fixture).
- **Módulo 5c (realce de sintaxe): APROVADO** na re-auditoria (`docs/AUDIT_MODULE_5C.md`, `docs/RESULTS_MODULE_5C.md`). Tag **`m-5c`**; CI 51416552550 (242/242) e deploy 51416828097 verdes; site v0.7.1 publicado; iPhone: tudo funcionando.
- **Módulo 8a (montar o programa): APROVADO** na re-auditoria (`docs/AUDIT_MODULE_8A.md`, `docs/RESULTS_MODULE_8A.md`). Tag **`m-8a`**; CI 51432606285 (280/280) e deploy 51432928912 verdes; site v0.8.0 publicado; iPhone: tudo funcionando.
  - simulador em grade (`andar`, `virar`, `pegar`, `repita`), limite de 200 passos, avaliação por objetivo em um ou mais cenários;
  - tela com grade animada, programa com rolagem própria, paleta por toque ou arrasto; 2 desafios de exemplo na Pedra do Selo;
  - correções da auditoria: gesto de 2 dedos não vale como toque (M8A-01), toque que escorrega vale (M8A-02).
  - tokenizador genérico (pseudocódigo, Python; C# e Kotlin só nos testes), lista única de palavras do pseudocódigo (`pseudo_lang.gd`, base do 8a), cores com contraste AA medido contra 27 fundos;
  - cor no painel, lacunas, ordenar e achar o bug, sem mudar layout nem toque; botões marcados mais escuros;
  - verificador usa o tokenizador: fecha M4-B4 e M4-R4; correções da auditoria M5C-01 a M5C-03.
- **Módulo 8b (`se`, `enquanto`, variáveis e lógica combinada): APROVADO** na re-auditoria (`docs/AUDIT_MODULE_8B.md`, `docs/RESULTS_MODULE_8B.md`). Versão 0.8.1, 318 testes. Tag **`m-8b`**; CI 51463078741 (318/318) e deploy 51463599860 verdes; site v0.8.1 publicado; tablet com a versão final OK; iPhone: tudo funcionando.
  - sensores, `se/senão`, `enquanto`, atribuição, condições com e/ou/não; testes de condição contam passo (500); `expect` por cenário;
  - painel de condição (Voltar/Pronto), botões Condição/senão/Mapa, sim/não na animação, paleta compacta em 2 linhas; 3 desafios de exemplo;
  - fecha M8A-R1 e M8A-R2; correções da auditoria: M8B-01 (Voltar do Android fecha só o painel), M8B-02 (a conclusão é salva na hora do acerto e ao ir para o segundo plano, vindo do Módulo 7), M8B-03, M8B-07, M8B-08;
  - incidente: uma mutação sem limite de passos encheu a memória e derrubou o Windows (tela azul); mutações agora rodam com o vigia de memória (TESTING.md).
- **Módulo 8c (procedimentos e listas): APROVADO** na re-auditoria (`docs/AUDIT_MODULE_8C.md`, `docs/RESULTS_MODULE_8C.md`). Versão 0.8.2, 347 testes. Tag **`m-8c`**; CI 51481310885 (347/347) e deploy 51481814449 verdes; site v0.8.2 publicado; tablet e iPhone: funcionando.
  - `definir`/chamada (sem chamada nem `para cada` dentro de definição), `para cada` com `repita pedido vezes`, `entregar` e fila de pessoas com lista por cenário;
  - definição fixa no topo, animação entrando na definição, lista com o item da vez, "recebido/pedido" na grade; paleta com regra de largura (2 linhas automáticas);
  - fecha M8B-04; correções da auditoria M8C-01 a M8C-05; no tablet, procedimento e fila montados só com toques (60 FPS).
- **Módulo 9 (duelos de lógica): APROVADO** na re-auditoria (`docs/AUDIT_MODULE_9.md`, `docs/RESULTS_MODULE_9.md`). Versão 0.9.0, 389 testes. Tablet: rival, guardiã, erro, acerto, fuga e Voltar na animação conferidos (60 FPS). CI 51496658979 (389/389) e deploy 51497127218 verdes; site v0.9.0 publicado. iPhone: funcionando (usuário). Tag **`m-9`**.
- **Conselheiro Gabriel (RF-14, ADR-015):** autorização confirmada (inclusive repositório público e histórico permanente); sprite `mentor.png`, fora da CC BY/MIT.

- **Módulo 10 (mundo da jornada): APROVADO** em duas partes (`docs/PLAN_MODULE_10.md`). 10a (eventos e rotas, v0.10.0, `docs/RESULTS_MODULE_10A.md`, tag `m-10a`) e 10b (menu da jornada: Selos, Conquistas e Diário, v0.10.1, `docs/RESULTS_MODULE_10B.md`). 437 testes; CI 51640130008 e deploy 51640766013 verdes. iPhone: funcionando (usuário). Tag **`m-10b`**.

- **Módulo 10c (desafios próprios por duelo): APROVADO** na re-auditoria (`docs/PLAN_MODULE_10C.md`, `docs/RESULTS_MODULE_10C.md`). Versão 0.10.2, 444 testes; CI 51670207274 e deploy 51670782027 verdes. Tablet e iPhone: funcionando (usuário). Tag **`m-10c`**.

- **Módulo 11 (currículo e verificador): APROVADO** na re-auditoria (`docs/PLAN_MODULE_11.md`, `docs/RESULTS_MODULE_11.md`). Versão 0.11.0, 459 testes; CI 51702127224 e deploy 51702661510 verdes. Tablet e iPhone: funcionando (usuário). Tag **`m-11`**. Para o plano do Módulo 12 (M11-04): trocar `duelo_caio.003` (fala de enquanto) e `duelo_iris.003–005` (repita e se no guardião do Selo 1).

### Em andamento
Planejar a adaptação da tela à orientação (pedido do usuário, abaixo).

**Pedido do usuário para depois do 11 (2026-12-24):** adaptar a tela à orientação do celular no site. No iPhone, na horizontal, o botão A e o Menu ficam cortados pela barra do Safari (área segura); na vertical, o mapa fica pequeno no meio com faixas cinzas grandes em cima e embaixo. Precisa de plano próprio.

### Problemas conhecidos
- Docker/WSL2 adiado (ADR-013), agora suspenso: a 1.0 não tem backend (ADR-018). O usuário rodou DISM e `sfc /scannow` no Windows (arquivos corrompidos reparados).
- PWA no iPhone guarda a versão antiga até apagar os dados do site ou reinstalar o ícone → botão "Atualizar" no Módulo 13.
- adb: o servidor reinicia entre comandos → usar `adb wait-for-device`.
- Na tela de título, o Voltar do Android ainda sai do jogo sem perguntar ("Sair do jogo?" no Módulo 13). Safari pode apagar o save de sites sem uso por 7 dias: aviso de instalar na tela de início no Módulo 16.
- Pendentes do Auditor: M8C-06 (estimativa de largura 1 px abaixo em rótulos de 12 letras; rever se o limite ou a fonte mudar), M8B-05 (aviso no verificador para o pior caso de layout → Módulos 11–13), reordenar linhas arrastando (desvio do 8a, ainda em aberto), M5C-04 (leitor de tela e texto grande com a cor por cima → Módulo 15), M7-09 (no navegador, fechar a aba logo depois de salvar pode perder a última gravação; não observado no iPhone), M6-R2 (parado na porta segurando não vira; sem efeito prático), M6-06 (NPC descartado vira parede; o verificador pega), M5B-04 (vetores de `alternatives` e achar o bug sem conserto → Módulo 8b), M5B-R3 (bloqueio de 150 ms depois de rolar: rever se perder toque), M5B-S1 (teste da barra pode provar o sentido; o usuário preferiu manter), M5A-04 (botões de 41 px no limite de 48 pt no Safari: rever se o layout mudar), M5A-07/08 (contrato da resposta e `rev`/`content_version` no evento → Módulos 7 e 8b), M4-R3/R5 (limites conhecidos do `text_in_code`), `m-1` (versão do iOS), fixar actions por SHA e PRs do Dependabot (Módulo 13), package id antes do Módulo 14, fonte 11 px (Módulo 13).

### Próxima tarefa
1. Planejar a adaptação da tela à orientação (pedido do usuário); depois, o **Módulo 12** (Capítulo 1).
2. Informar a versão do iOS para liberar a tag `m-1`.

### Testes executados nesta sessão
- GUT 242/242 local e no CI (Módulo 5c); 11 mutações reprovam (7 + 4 das correções); fuzz do tokenizador (300 × 4 linguagens; o Auditor rodou 16.000).
- iPhone (site v0.7.1, Módulo 5c): tudo funcionando (relato do usuário).
- GUT 280/280 local e no CI (Módulo 8a); 10 mutações + 7 das correções reprovam.
- Tablet (APK 0.8.0): os 2 desafios por toque e arrasto, rolagem da lista, 60 FPS.
- iPhone (site v0.8.0, Módulo 8a): arrastar sem rolar nem dar zoom, toques, animação, 2 dedos e escorregão: tudo funcionando (relato do usuário).
- APK no tablet (Módulo 5c): prever a saída e achar o bug coloridos, ✗/✓ alinhados, toques normais, 60 FPS.
- GUT 213/213 local e no CI (Módulo 7); 22 mutações reprovam (12 do Desenvolvedor + 10 da auditoria).
- iPhone (site v0.7.0, Módulo 7): tudo funcionando no Safari e no app da tela de início (relato do usuário).
- APK no tablet (Módulo 7): novo jogo, Salvar, Voltar ao título, fechar à força e reabrir → Continuar volta à porta da casa; Voltar abre e fecha o menu sem sair; confirmação do Novo jogo; 60 FPS.
- GUT 161/161 local e no CI (Módulo 6); fuzz de 2.000 quadros do GridMover; 10 mutações reprovam.
- iPhone (site v0.6.0, Módulo 6): tudo funcionando, 60 FPS (relato do usuário).
- APK no tablet (Módulo 6): D-pad, A no Gabriel e na Pedra, entrar e sair da casa andando, deslizar entre setas, 59–60 FPS.
- GUT 132/132 local e no CI (Módulo 5b); mutações confirmam os testes de gesto, da rolagem lenta, do rolar sobre botões e da barra de rolagem.
- APK no tablet (Módulo 5b): os 5 desafios em sequência, arrasto e toque nas fichas e linhas, achar o bug com conserto; com listas temporárias de 10 linhas: dedo lento rola, rolar sobre botões não marca, rolagem 1:1 sem dobrar; 59–60 FPS.
- GUT 107/107 local e no CI (Módulo 5a); mutações confirmam que os testes novos reprovam sem as correções; CI reprova se os testes param no meio.
- APK no tablet (Módulo 5a): fluxo completo da Pedra do Selo, Voltar fecha só o desafio, arrastar não marca, 60 FPS.
- iPhone (site v0.5.1, Módulo 5b): tudo funcionando, 60 FPS (relato do usuário).
- iPhone (site v0.5.0): tudo funcionando, 60 FPS (relato do usuário).
- GUT 82/82 local e no CI (Módulo 4); falhas propositais (pontos errados, frase num `.gd`) reprovam o build e o script do CI.
- APK no tablet: conversa com o Gabriel, porta destrancada, entrada na casa, um toque = um avanço, 60 FPS.
- Navegador do PC: Gabriel, botão Falar, caixa de diálogo, 2ª fala.
- iPhone (site v0.3.0): roteiro completo sem erros, FPS mantido (relato do usuário).

### Último commit
Ver `git log -1` (esta página entra no commit "docs: fecha o Módulo 8a").
