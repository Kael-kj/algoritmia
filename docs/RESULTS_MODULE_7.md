# Resultados do Módulo 7 — Save local, tela de título e menu de pausa

> Agente 2 (Desenvolvedor), 2026-12-23. Plano aprovado: `docs/PLAN_MODULE_7.md`. Versão 0.7.0.

## O que mudou
- **`SaveData`** (`scripts/logic/save_data.gd`, lógica pura):
  - `build()` monta o save com as flags ordenadas;
  - `validate()` devolve o motivo da recusa, que vai só para o log;
  - limites: 2.000 flags e 64 KB;
  - formato de flag: `a_b.c_d`, com até 6 partes de até 40 caracteres.
- **`SaveMigrator`** (`scripts/logic/save_migrator.gd`):
  - migra passo a passo (`STEPS`), com uma v0 fictícia para testar o caminho;
  - versão mais nova → `TOO_NEW`.
- **`SaveManager`** (autoload novo):
  - gravação segura: `save.tmp` → relê e confere → anterior vira `save.bak` → renomeia;
  - arquivo ruim vira `save.bad`, e o jogo volta ao `.bak`;
  - `.tmp` que sobrou de uma gravação interrompida é descartado;
  - save de versão mais nova → `read_only`: nunca é apagado nem sobrescrito;
  - aviso (`warning`) para a tela de título;
  - pasta configurável (`dir`).
- **`GameState`:** tempo de jogo (`play_seconds`, só conta no mundo), `flags()`/`load_flags()` e `pending_save`, que leva o save do título ao mundo.
- **Tela de título** (`scenes/title/`), agora a cena principal. A `scenes/boot` provisória foi removida.
  - *Continuar* aparece só com save e mostra "Vila de Origem · N min de jogo".
  - *Novo jogo* pede confirmação quando há save, com o foco começando em "Não".
  - Mostra os avisos do save e a versão. O botão do spike só aparece em build de debug.
- **Menu de pausa** (`scenes/ui/pause_menu/`): *Continuar*, *Salvar* (com "Jogo salvo!") e *Voltar ao título* (salva antes).
  - Abre pelo botão **Menu** (64×38 px ≈ 83 pt no pior caso), por Esc/Tab ou pelo **Voltar do Android** no mundo (M5A-S3).
  - O mundo para e os controles de toque somem.
- **`World`:**
  - começa do save ou do zero;
  - salvamento automático ao carregar um mapa, ao concluir um desafio e ao fim de uma conversa que mudou flags;
  - nunca salva no meio do passo, diálogo, desafio ou transição;
  - tile do save ocupado → spawn inicial; mapa do save sumido → mapa inicial;
  - `map_pattern` configurável (mapas de fixture).
- **`GameInput`:** ação `menu`; grupo `back_fallback` (o mundo), consultado antes de sair do jogo.
- **`ui.json`:** 14 textos novos. Saíram "Falar"/"Examinar", sem uso desde o Módulo 6.

## Desvios do plano
- **`GameState`** não ganhou `to_dict()/from_dict()` nem um sinal `changed`. O save é montado pelo `World` (`save_now`), que já sabe quando o momento é seguro (herói parado, sem diálogo). Um sinal genérico salvaria no meio do passo.
- **Os testes de título e de menu ficaram no `test_world_save.gd`**, em vez de arquivos próprios, porque usam os mesmos ajudantes. Os casos pedidos estão todos lá.
- **Achados no tablet**, corrigidos e com teste:
  1. *Toques do título não chegavam aos botões.* A camada do painel de confirmação cobre a tela toda e, mesmo escondida, pegava o toque. O mesmo podia ocorrer no menu. Agora as camadas de layout usam `MOUSE_FILTER_IGNORE`. O teste `test_nada_cobre_os_botoes_*` procura qualquer controle visível que pegue o toque por cima do centro de cada botão.
  2. *O Voltar do Android abria e fechava o menu na hora.* O Android manda o Voltar duas vezes: o aviso do sistema e a tecla. O menu agora ignora um Voltar que chega até 400 ms depois de abrir.
- **Voltar com a confirmação aberta** fecha a confirmação em vez de sair do jogo: a tela de título entrou no grupo `back_handlers`.
- **Testes nunca tocam o save real:** o gancho `tests/hooks/pre_run.gd` (`pre_run_script` do GUT) aponta o `SaveManager` para `user://gut_saves/`. Antes disso, uma rodada da bateria deixou um save de teste na pasta real do jogo nesta máquina; ele foi apagado.

## Testes
- **GUT 203/203** e build completo (testes, verificador, Web e APK) OK.
- **Testes novos:**
  - `test_save_data`: 10, migrador incluído;
  - `test_save_manager`: 11;
  - `test_world_save`: 21, entre eles salvar e recarregar, tile ocupado, mapa sumido, meio do passo, desafio, conversa, menu (Esc, diálogo, Salvar, Voltar ao título), M6-R1, título (Continuar, Novo jogo, confirmação, aviso de dano, Voltar) e o teste de controles cobrindo botões.
- **M6-R1:** mapas de fixture `campo` e `sala`, com uma porta em campo aberto. Segurando a direção, o herói para em cima da porta e troca de mapa.
- **Atualizado:** `test_voltar_sem_overlay_abre_o_menu` (antes, o Voltar saía do jogo), agora também com o Voltar duplicado.
- **Mutações:** todas reprovam pelo menos um teste.

| # | Mutação | Falhas |
|---|---|---|
| A | Gravar sem guardar o backup | 4 |
| B | Não conferir a versão do save | 2 |
| C | Salvar no meio do passo | 1 |
| D | Voltar no mundo sai do jogo | 1 |
| E | Save corrompido apagado em vez de virar `.bad` | 1 |
| F | Não salvar ao concluir desafio | 1 |
| G | Novo jogo apaga o save na hora | 1 |
| H | Voltar ao título sem salvar | 1 |
| I | Título fora do grupo do Voltar | 1 |
| J | Camada da confirmação sem `IGNORE` | 1 |
| K | Camada transparente por cima do menu | 1 |
| L | Voltar duplicado fecha o menu recém-aberto | 1 |

## Aparelhos
- **Tablet Android (APK), 60 FPS:**
  - novo jogo → mundo, com salvamento automático no log;
  - menu → *Salvar* ("Jogo salvo!") → *Voltar ao título*;
  - fechar o app à força → reabrir → *Continuar* devolve o herói à porta da casa, virado para cima;
  - Voltar abre o menu, o segundo Voltar fecha, e o app continua aberto;
  - confirmação do Novo jogo → *Não* → o save continua.
- **iPhone (Safari e app na tela de início): pendente.** Depende da publicação do site.

## Pendências
- Teste no iPhone depois de publicar (critério 2 do plano).
- O aviso de instalar na tela de início, por causa da regra de 7 dias do Safari, fica para o Módulo 16, como no plano.

## Correções da auditoria (docs/AUDIT_MODULE_7.md)
- **M7-01 — guardas sem teste.** Testes novos:
  - não salva com diálogo aberto, com desafio aberto, nem na transição; o Voltar na transição é consumido sem sair do jogo e sem abrir o menu;
  - o tempo de jogo para com o menu aberto;
  - arquivo acima de 64 KB é recusado;
  - a releitura do `.tmp` pega uma gravação errada. Para isso há um gancho só de teste, `SaveManager.after_temp_write`.
  - **Achado no caminho:** `test_titulo_sem_save_so_tem_novo_jogo` trocava a cena de verdade e deixava um `World` solto na raiz pelo resto da bateria. Esse mundo respondia ao Voltar e por isso a mutação N4 sobrevivia. Agora o teste registra a troca de cena, e o `after_each` reprova qualquer `World` ou `Title` solto na raiz.
- **M7-02:** a migração v0 confere os tipos antes de `float()`/`int()`. Teste com três saves de tipos errados.
- **M7-03:** textos neutros, sem "navegador" nem "página". Texto novo `save_read_only`: com um save de versão mais nova, *Salvar* explica que nada será gravado.
- **M7-04:** a conversa que muda flags salva antes de abrir o desafio.
- **M7-05:** `SaveSandbox.enter()` (`tests/hooks/save_sandbox.gd`) no `before_all` de todo arquivo de teste que abre o mundo, e no `shot_challenge`. Assim o isolamento vale também pelo painel do GUT no editor.
- **M7-06:** Z também aciona botões (`ui_accept`).
- **M7-07:** `summary()` removido; o comentário de `delete_save` foi corrigido.
- **M7-08:** declarado aqui como desvio. Um mapa do save que não existe leva ao mapa inicial com as flags do save, e não ao `.bad` + `.bak`: as flags continuam valendo e o jogo não perde nada. O save com BOM agora é lido (teste).
- **M7-09:** será observado no teste do iPhone.

**GUT 213/213.**

| Mutação | Falhas |
|---|---|
| N1 — gravar sem reler o `.tmp` | 1 |
| N3 — salvar com diálogo aberto | 1 |
| N3b — salvar com desafio aberto | 1 |
| N4 — Voltar na transição sai do jogo | 1 |
| N5 — tempo conta com o menu aberto | 1 |
| N6 — ler sem o limite de 64 KB | 1 |
| N7 — salvar na transição | 1 |
| M7-02 — migração v0 sem conferir os tipos | 1 |
| M7-04 — conversa com desafio não salva as flags | 1 |
| M7-06 — sem Z | 1 |
