# Resultados do Módulo 8b — Montar o programa: lógica

> Agente 2 (Desenvolvedor), 2026-12-23. Plano: `PLAN_MODULE_8B.md` (aprovado). Versão 0.8.1.

## 1. O que entrou

### Simulador (`scripts/logic/program_sim.gd`)
- **Sensores:** `frente_livre`, `ha_chave`, `ha_moeda` e `na_bandeira`. Letra nova `M` (moeda), que não é recolhida.
- **Blocos novos:**
  - `se` (com `else` opcional);
  - `enquanto`;
  - `atribuir`: `value` de 0 a 9, ou `add` de +1 ou −1.
- **Variáveis:** até 2, declaradas pelo desafio, começando em 0.
- **Condição:** no máximo 2 partes ligadas por `and` ou `or`, cada uma com `not`. Uma parte é um sensor ou uma comparação (`=`, `<`, `>` com N de 0 a 9). `check_cond` recusa todo o resto: 3 partes, `não` duplo, `não` em volta de `e`/`ou`, e assim por diante.
- **Passos:**
  - cada bloco executado conta 1, **inclusive cada teste de condição**, e o limite subiu para **500**;
  - cada passo guarda `test`/`result` (para o sim/não) e `vars`;
  - o `path` agora intercala o ramo: `[0, "body", 1, "then", 0]`.
- **Objetivo:** `expect` por cenário (de 0 a 99). Com isso, uma grade sem `G` nem `K` também é válida. Motivo novo: `wrong_value`.
- **Chamadas:** `run`, `run_all` e `check_program` recebem os sensores e as variáveis do desafio.

### Validador e verificador
- `ProgramValidator` passa `sensors` e `variables` ao simulador.
- `content_linter`:
  - campos opcionais `sensors` (só nomes conhecidos, sem repetir) e `variables` (até 2; minúsculas, até 12 caracteres, não pode ser palavra da linguagem);
  - `expect` só com variável declarada;
  - `se`/`enquanto` exigem sensores ou variáveis, e `atribuir` exige variáveis;
  - `_unknown_fields` do cenário aceita `expect`.
- 8 chaves de texto novas no `ui.json`, todas com até 80 caracteres e listadas em `UI_KEYS`.

### Tela (`program_widget.gd`, `program_grid.gd`, `pseudo_lang.gd`)
- **Linhas em pseudocódigo colorido:** `se … então`, `senão`, `enquanto … faça`, `fim`, `x ← N` e `x ← x + 1`.
- **Onde entra um bloco novo:**
  - com `se`, `enquanto` ou `repita` escolhido: no começo do corpo;
  - com `senão` escolhido: no começo do senão;
  - com `fim` escolhido: depois do bloco.
- **Painel de condição:**
  - abre sozinho quando um `se`/`enquanto` novo entra e esconde a grade e a paleta (que ficam paradas);
  - tem os botões que trocam de valor (não, sensor ou variável, operador, número e e/ou/—);
  - mostra o texto da condição em cima, atualizado a cada toque;
  - **Voltar** desfaz o que mudou; **Pronto** guarda.
- **Botões de ação na barra:**
  - **Condição** abre o painel da linha escolhida;
  - **senão** liga e desliga, na linha do `se` ou na própria linha senão. Ao ligar, a linha senão fica escolhida e à vista;
  - **Mapa** troca o cenário mostrado;
  - Apagar e Rodar continuam.
- **Valor na própria linha:** o botão da atribuição troca o valor (0 a 9, +1, −1). Com 2 variáveis, um botão troca também qual variável recebe o valor.
- **Animação:** num teste de condição, a linha fica **verde (sim)** ou **vermelha (não)**. Embaixo da grade aparecem o sim/não e o valor das variáveis (`moedas = 1`).
  - Essa linha de estado já ocupa seu espaço antes de rodar, para a tela não pular.
  - Rodar anima o cenário que falhou; se todos passaram, o que está na grade.
- **Erros:** com vários cenários, a mensagem diz o mapa ("Mapa 2: No fim, moedas ficou 2, mas devia ser 3.").
- **Paleta em 2 linhas** quando há mais de 7 botões: os blocos em cima e as ações embaixo. Nesse modo (compacto):
  - os botões têm 37 px lógicos, ou seja, ≈ 48 pt no pior caso do M5A-04 (×1,30);
  - a grade fica menor e pode descer a 0,75;
  - aparecem 2 linhas do programa;
  - em telas mais altas que 270 (tablet 16:10 = 300), a sobra vai para a grade.
- **Moeda na grade:** tile (9, 7) do tiny_town.

### Pendências do 8a
- **M8A-R1:** teste com dedos de verdade. O dedo 0 tenta arrastar da paleta com o dedo 1 na tela, e nenhum arrasto começa.
- **M8A-R2:** `_touches` é zerado em `APPLICATION_FOCUS_OUT`, `WM_WINDOW_FOCUS_OUT` e `APPLICATION_PAUSED`. Teste: o dedo 1 "perdido" não marca o toque seguinte como gesto de 2 dedos.
- **Reordenar arrastando:** continua fora (decisão do plano).

### Correção de passagem
`ChallengeWidget.mark(b, "")` tirava as bordas mas deixava as cores brancas que a marca põe. Um botão desativado que tinha sido marcado continuava parecendo ativo (visto no tablet com o botão senão). Agora as cores saem junto (`MARK_COLORS`).

### Conteúdo
3 desafios provisórios na Pedra do Selo, depois dos 7 atuais:
- **`lg.tutorial.desvio.001`:** `se`, 2 mapas;
- **`lg.tutorial.ate_chegar.001`:** `enquanto`, 3 corredores;
- **`lg.tutorial.moedas.001`:** variável e `expect`, 2 mapas.

## 2. Mudanças em relação ao plano
| Plano | Feito | Por quê |
|---|---|---|
| Botão **senão** na linha do `se` | Na barra de ações, agindo na linha escolhida, como o novo botão Condição | Na linha, cobria o texto de condições longas (visto nas capturas) |
| Paleta: 1ª linha ações, 2ª linha controle | 1ª linha todos os blocos, 2ª linha as ações | Com Condição, senão e Mapa, as ações já enchem uma linha |
| Sim/não "ao lado" da linha | A linha fica verde ou vermelha, e o texto "sim"/"não" fica embaixo da grade | Não há espaço ao lado da linha em 480 px |

## 3. Verificação
- **GUT:** 310/310 (eram 280 no 8a).
  - `test_program_sim`: 25 testes;
  - `test_program_widget_8b`: 19, todos com cliques e toques de verdade;
  - linter: +1 teste com 12 casos;
  - `answers.json`: 99 vetores (+21), com 2 soluções aceitas para cada desafio novo.
- **Build** (`tools/build-game.ps1`): testes, APK de debug e Web OK.
- **Mutações: 27, todas reprovam:**
  - simulador (11): sensor, `<`, `e`→`ou`, senão rodando com condição verdadeira, `expect` ignorado, 3 partes, sensor não liberado, `add` sem sinal, `ha_moeda` olhando chaves, `enquanto` testando só uma vez, condição sem contar passo;
  - tela (12): senão no lugar errado, apagar senão apaga o `se`, paleta não some no painel, linha sempre verde, guarda de 2 dedos, mapa na mensagem, variáveis não zeram ao editar, mapa animado, Voltar que não desfaz, cor da marca, linha de estado reservada, senão escolhido ao ligar;
  - toque (1): foco não zera os dedos;
  - verificador (3): `expect` sem variável, nome reservado, `atribuir` sem variáveis.
  - Corrigido no caminho: 4 mutações sobreviveram na primeira rodada (S4, W7, L1 e T1–T3); os testes foram reforçados até reprovarem.
- **Incidente:** a mutação S9 tira o limite de passos do teste de condição. Sem o vigia, o Godot encheu a memória (32 GB) e o Windows do usuário caiu com tela azul (0xEF, 2026-12-23 18:18). Nenhum arquivo se perdeu; o original foi restaurado da cópia da mutação. Desde então, as mutações rodam com um **vigia que encerra o Godot ao passar de 2 GB** (TESTING.md). A S9 roda agora com o vigia e é pega.
- **Tablet (Samsung, 1920×1200, APK 0.8.1):**
  - desafio `desvio` montado só com toques (repita, se, painel com e/ou, Voltar, senão, rolar a lista, número do repita) e concluído nos 2 mapas;
  - sim em verde durante a animação, **60 FPS**;
  - 3 problemas vistos ali e corrigidos: a tela pulava quando o sim/não aparecia, o senão parecia ativo depois do acerto e o senão ligado não ficava escolhido;
  - a última versão foi conferida por captura em 1920×1200, sem reinstalar de novo.
- **iPhone:** pendente (o usuário testa no site publicado).

## 4. Limites conhecidos e achados
- **Pior caso de layout:** grade 8×6 + paleta em 2 linhas + limite de blocos + variáveis + enunciado de **2 linhas**, numa tela de 270 de altura. A tela rola uns 10 px, com a grade e os botões à vista e nada coberto. Com enunciado de 1 linha, cabe sem rolar; os 3 desafios reais cabem. O guia de conteúdo (§4.6) pede enunciado curto nesses casos. Não há regra do verificador para isso.
- **No acerto, a mensagem de 2–3 linhas faz a tela rolar** e a lista perde 8 px de largura. Isso já acontecia nas outras telas.
- **Achado fora do escopo (Módulo 7):** a conclusão só é salva quando o desafio é **fechado** (Continuar). Quem acerta e fecha o app antes de tocar em Continuar perde aquela conclusão (visto no tablet). Não mudei, porque é a regra de salvamento do Módulo 7. Proposta: salvar também no `challenge_completed` e ao perder o foco.
- **Desafios com um só sensor:** o painel deixa montar "frente livre ou frente livre". É inofensivo; o conteúdo pode liberar mais sensores.
- **Documentação desatualizada fora do escopo:** o ARCHITECTURE ainda fala em Supabase "a verificar no Módulo 8a" (§ Região e limites). Está suspenso pelo ADR-018; fica para a revisão de documentos.

## 5. Correções da auditoria (AUDIT_MODULE_8B.md)
- **M8B-01 (MÉDIO):** o Voltar passa primeiro pelo widget (`ChallengeWidget.handle_back()`). Com o painel de condição aberto, o `ProgramWidget` fecha só o painel, desfazendo como no botão Voltar, e o desafio continua aberto. O mesmo Voltar chega como tecla e como aviso do sistema; o segundo, dentro de 400 ms, não fecha o desafio, nas duas ordens. Teste: `test_voltar_do_android_fecha_so_o_painel`. Mutações B1–B3 reprovam.
- **M8B-03 (BAIXO):** `ProgramSim.too_big` reconhece um programa acima de 60 blocos ou de 4 níveis. O validador devolve o motivo `too_big`, e a tela mostra "Grande demais: use até 60 blocos e até 3 blocos um dentro do outro." Testes: `test_grande_demais` e `test_programa_grande_demais_explica`. Mutações G1–G3 reprovam.
- **M8B-07 (BAIXO):** o comentário do `ChallengeService` diz como o salvamento funciona hoje.
- **M8B-02 (MÉDIO, vem do Módulo 7; o usuário aprovou corrigir agora):** o `World` ouve `ChallengeService.challenge_completed` e salva **na hora do acerto**, com a tela de desafio ainda aberta. Também salva quando o app vai para o segundo plano ou a janela fecha (`APPLICATION_PAUSED`, `APPLICATION_FOCUS_OUT`, `WM_CLOSE_REQUEST`).
  - `save_now(allow_challenge := false)`: por padrão continua recusando com o desafio aberto, e a trava do M7-01 e o teste dela continuam valendo. Diálogo aberto, passo e transição sempre recusam.
  - O save danificado (somente leitura) continua protegido pelo `SaveManager`.
  - Testes: `test_acertar_salva_antes_de_fechar_o_desafio`, `test_resposta_errada_nao_salva`, `test_segundo_plano_salva`, `test_segundo_plano_nao_salva_no_passo_nem_no_dialogo` e `test_segundo_plano_somente_leitura_nao_grava`.
  - Mutações K1–K6 reprovam. A K5 sobreviveu na primeira rodada: a checagem de somente leitura no `World` era redundante com a do `SaveManager`, então saiu; a mutação na do `SaveManager` (K5b) reprova.
- **M8B-04 e M8B-05:** ficam como sugestões. **M8B-06:** reinstalar no tablet antes da tag (com aviso ao usuário).
- GUT: 318/318.

## 6. Tablet com a versão final (M8B-06)
APK 0.8.1 de 3f0b653, instalado em 2026-12-23. A instalação passou sem pedir confirmação; o usuário autorizou a depuração USB com "Sempre permitir".
- A grade do desvio aparece maior (usa a sobra de altura) e roda a 60 FPS.
- **M8B-01:** com o painel de condição aberto, o Voltar do Android (`keyevent 4`) fechou só o painel. O desafio e o programa continuaram.
- **M8B-02:** o desvio foi montado só com toques e deu resposta certa. O app foi fechado à força (`am force-stop`) sem tocar em Continuar. Ao reabrir e tocar na pedra, ela mostrou o desafio seguinte (os 3 corredores): a conclusão ficou salva.
