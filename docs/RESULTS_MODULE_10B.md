# Resultados do Módulo 10b — Menu da jornada

> Agente 2 (Desenvolvedor), 2026-12-24. Plano: `docs/PLAN_MODULE_10.md` (aprovado, parte 10b, §3). Versão 0.10.1.

## 1. O que foi feito
- **Menu de pausa em grade de 2 colunas:** Continuar, Selos, Conquistas, Diário, Salvar e Voltar ao título. Os botões passaram de 38 para 41 px, a mesma altura dos desafios (≥ 48 pt).
- **Selos:** 8 espaços. O ganho aparece dourado, com o número, o nome e o conceito. O que falta aparece apagado, com "?" e "Selo n". O ícone é desenhado pelo jogo, um círculo com o número.
- **Conquistas:** lista local, sem ranking. As ganhas mostram a descrição; as que faltam, o nome e "?". Ao ganhar, o HUD mostra "Conquista: …!" uma vez só.
- **Diário de conceitos:** a lista de títulos, com as entradas que faltam fechadas ("?"). Tocar num título abre a explicação e o exemplo, com a fonte e o realce do código dos desafios. Ao liberar, o HUD mostra "Novo no Diário: …".
- **Voltar e Esc:** da entrada do diário para a lista, da tela para o menu e do menu para o jogo. Um intervalo mínimo entre dois Voltar evita que o Voltar duplo do Android feche o menu junto com a tela.
- **Conteúdo de exemplo (provisório):** 8 Selos com nome e conceito, 6 conquistas e 7 entradas do diário, uma para cada conceito que a vila já ensina.
- **Verificador:** código novo `bad_journey`, com exemplo inválido em `tests/fixtures/content/invalid/bad_journey.json`. O exemplo do diário passa pelas mesmas regras do código de um desafio de lógica.
- **Save:** o schema não mudou; conquistas e entradas do diário são flags (`ach.*` e `journal.*`).

## 2. Mudanças em relação ao plano
1. **A contagem de desafios na conquista chama `challenges`**, e não `done`. No diário, `done` continua sendo o id de um desafio, como nos diálogos; usar o mesmo nome para uma contagem confundiria quem escreve o conteúdo.
2. **Progresso antigo ganho sem aviso.** Ao carregar um save, o que já estava feito ganha a conquista e a entrada do diário sem mostrar aviso, para não despejar uma fila de avisos em quem já jogou a 0.10.0. Os avisos saem para o que for ganho dali em diante.
3. **Entrada extra no diário:** "Repetir enquanto". A vila já ensina esse conceito.
4. **Ícones dos Selos desenhados pelo jogo**, um círculo com o número, em vez de imagens geradas pelos scripts de arte. A arte final dos Selos fica para os capítulos.

## 3. Verificação
- **GUT:** 434 testes, todos passando. Os novos:
  - `test_journey_data` (8): um exemplo inválido por regra dos três arquivos, o estado vindo das flags, ganhar uma vez e o diário liberado;
  - `test_journey_menu` (12): em 960×540, com cliques de verdade, inclusive o pior caso de texto em Selos e Diário;
  - um teste do verificador com o conteúdo real e a fixture `bad_journey`.
- **Verificador:** 0 erros. **Build:** `BUILD_GAME_OK` (Web e APK 0.10.1).
- **Mutações** (vigia de memória, um Godot por vez): B1–B16, **15 de 16 pegas**. A B5, que tira `_in_overlay()` de `can_show_notice`, é equivalente: toda tela que cobre o mundo (menu, diálogo, desafio, duelo) já desliga os controles do herói, e o aviso também espera isso.
- **O pior caso achou dois problemas antes do tablet, corrigidos:**
  - conceitos longos estouravam o espaço do Selo: agora quebram a linha, e o espaço foi ajustado;
  - o exemplo do diário usava a fonte comum: agora usa a mesma fonte de código dos desafios.
- **Capturas** em 1920×1200 (`tests/tools/shot_journey.tscn`): menu, Selos, Conquistas, lista e entrada do Diário, e o aviso no HUD.
- **Tablet** (APK 0.10.1, toques e Voltar do Android), a 60 FPS:
  - menu em grade;
  - Selos com o 1 ganho;
  - Conquistas;
  - Diário com 4 entradas liberadas pelo save e a entrada aberta com realce;
  - o Voltar do Android passo a passo até o jogo.
  
  O progresso do save foi ganho sem aviso.
- **iPhone:** com o usuário, depois da publicação.

## 3b. Correções da auditoria (M10B-01, M10B-02)
- **M10B-01:** se o app fechasse com o aviso ainda na fila (por exemplo, na tela de acerto), o aviso se perdia. Agora o aviso mostrado liga `ach_seen.<id>` / `journal_seen.<id>`, e o jogo salva na hora. O que foi ganho e ainda não visto volta depois de carregar. O progresso que veio de um save antigo é ganho já marcado como visto.
- **M10B-02:** o verificador recusa uma condição de flag que nenhum conteúdo liga. Valem um `set_flag` de diálogo, cena, duelo ou mapa, ou uma flag que o jogo liga sozinho: `event.<id>`, `duel.won.<id>`, `seal.<n>`, `door_open.<id>` e `done.<id>`. Também recusa uma conquista que pede mais desafios do que o conteúdo tem.
- **Mutações das correções:** C1–C7, 7 de 7 pegas. **GUT:** 436 testes.
- **Re-auditoria: APROVADO.** BAIXO M10B-03 corrigido: o aviso também espera o herói parar, porque com ele andando o save recusa e o "visto" não iria para o disco. Há teste, e a mutação D1 é pega. **GUT:** 437 testes.
- **M10B-04 (informativo):** um save de teste da 0.10.1, como o do tablet, mostra uma vez os avisos do que já tinha ganho, porque as flags de "visto" ainda não existiam. A 0.10.1 não chegou a ser publicada antes disso.

## 4. Limites conhecidos
- Nomes dos Selos, conquistas e textos do diário são provisórios e passam pelo usuário nos capítulos.
- Os Selos 2 a 8 só podem ser ganhos quando existirem as cidades dos capítulos.
