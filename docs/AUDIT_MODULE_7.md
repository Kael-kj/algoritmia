# Auditoria do Módulo 7 — Save local, tela de título e menu de pausa

> Auditor: Agente 3 (QA) · Data: 2026-12-23
>
> Escopo:
> - `git diff 701bbfd..d520dad` (commits `8d0dde1` e `d520dad`);
> - `PLAN_MODULE_7.md` (aprovado) e `RESULTS_MODULE_7.md`, com os desvios declarados.
>
> Método:
> - leitura integral de:
>   - `save_data.gd`, `save_migrator.gd`, `save_manager.gd`;
>   - `title.gd`, `pause_menu.gd`;
>   - os trechos novos de `world.gd`, `game_state.gd`, `game_input.gd` e `hud.gd`;
>   - o gancho `pre_run.gd` e os testes novos e alterados;
> - GUT na cópia: **203/203** (linha de base das mutações);
> - numa **cópia** no scratchpad (já apagada):
>   - **12 saves editados à mão**, abertos pela tela de título e, quando aceitos, pelo mundo;
>   - save de versão mais nova seguido de Novo jogo → Salvar → Voltar ao título;
>   - principal corrompido + backup de versão mais nova;
>   - **8 mutações próprias** contra o GUT inteiro.
>
> Somente leitura; só este arquivo foi criado. `git status` limpo, exceto por este relatório.

## Veredito

**APROVADO (com ressalvas).**

O núcleo está correto e defensivo.

**Gravação segura:**
- a ordem é `tmp` → relê → `bak` → renomeia;
- `.tmp` órfão é descartado;
- o corrompido vira `.bad` e o jogo carrega o `.bak`;
- save de versão mais nova fica `read_only` e **nunca é apagado**: conferido depois de Novo jogo, Salvar e Voltar ao título (o arquivo ficou byte a byte igual).

**Saves editados à mão (12 casos):**
- tipos trocados, `NaN`/`1e300`/`1e400`, lista no lugar de objeto, arquivo vazio, BOM, flag numérica, `schema_version` negativo e v0 com tipos errados;
- em **nenhum caso o jogo travou**: o título mostra o aviso, o arquivo vira `.bad` e só Novo jogo aparece;
- `cell` com 1e18 passa na validação, mas o mundo põe o herói no spawn.

**Salvamento automático:** só em pontos seguros, todos síncronos e com o herói parado.

**Voltar do Android:**
- no mundo abre o menu;
- o Voltar duplicado não fecha o menu recém-aberto, nas duas ordens (aviso → tecla e tecla → aviso);
- com a confirmação do título aberta, fecha a confirmação;
- durante diálogo ou transição, é ignorado sem sair do jogo.

**Achados do tablet:** os dois estão corrigidos, com testes que provam a correção (mutações J, K e L do RESULTS).

**LGPD:** o save tem só o progresso: versão, data e hora, tempo de jogo, posição e flags. `test_sem_dado_pessoal` confere.

Não há CRÍTICO nem ALTO. O único MÉDIO é de **cobertura** (ponto 7 do pedido):
- das minhas 8 mutações, **6 passam com 203/203**;
- entre elas estão as guardas "não salvar com diálogo, desafio ou transição" e "Voltar em transição não sai do jogo", que o RESULTS apresenta como cobertas (M7-01);
- o código está certo hoje; falta o teste que o segura.

**Publicar: liberado** depois do CI verde.

**Tag `m-7`: bloqueada** por:
1. M7-01 (testes das guardas; barato);
2. teste no iPhone, Safari e app na tela de início: fechar e reabrir mantém o progresso, 48 pt e FPS (pendente e declarado);
3. CI verde.

## Critérios do plano

| # | Critério | Avaliação | Evidência / comentário |
|---|---|---|---|
| 1 | Testes verdes e mutações reprovando | ✅ com ressalva | 203/203; as 12 do RESULTS reprovam (segundo o relatório); das 8 minhas, 2 reprovam e 6 sobrevivem (M7-01) |
| 2 | Progresso mantido ao fechar/reabrir (APK, Safari, tela de início) | ✅ APK · ⏳ iPhone | Tablet: fechar à força → Continuar volta à porta da casa (RESULTS) |
| 3 | Save corrompido nunca trava nem apaga o backup | ✅ | 12 saves editados sem travar; o corrompido vai para `.bad`, nunca para `.bak` (mutação N8 reprova 3 testes); principal ruim + backup mais novo → `read_only`, backup intacto |
| 4 | Voltar no mundo abre o menu | ✅ | `test_voltar_sem_overlay_abre_o_menu` (com o Voltar duplicado), `test_voltar_do_android_fecha_a_confirmacao` |
| 5 | Nenhum dado pessoal | ✅ | Campos fixos (`FIELDS`), campo extra é recusado; `test_sem_dado_pessoal` |
| 6 | ≥ 48 pt, 60 FPS | ✅ calculado/tablet · ⏳ iPhone | Botões de 38 px × 1,30 ≈ 49 pt; Menu 64×38; 60 FPS no tablet |

## Achados

### CRÍTICO
Nenhum.

### ALTO
Nenhum.

### MÉDIO

#### M7-01 — Guardas centrais do salvamento e do Voltar sem teste: 6 mutações sobrevivem com 203/203

| Mutação | Resultado |
|---|---|
| N3 — `save_now` sem conferir diálogo nem desafio abertos | **sobrevive** |
| N7 — `save_now` sem conferir `_busy` (transição) | **sobrevive** |
| N4 — `on_back` devolve `open_menu()`: Voltar durante transição ou passo **sai do jogo** | **sobrevive** |
| N5 — tempo de jogo continua contando com o menu aberto | sobrevive |
| N6 — leitura sem o limite de 64 KB | sobrevive |
| N1 — gravação sem reler o `.tmp` e conferir | sobrevive |
| N2 — `.tmp` órfão não é descartado | reprova (`test_temporario_…`) |
| N8 — corrompido sobrescreve o `.bak` | reprova (3 testes) |

- **O que falta:** só a guarda "meio do passo" tem teste (`test_nao_salva_no_meio_do_passo`).
  - O RESULTS e o plano dizem "nunca salva no meio do passo, diálogo, desafio ou transição" (ponto 3 do pedido), mas três dessas quatro guardas podem sumir sem nenhum teste reprovar.
  - Do mesmo modo, o comportamento "Voltar durante a transição não sai do jogo" (comentário em `on_back`) não tem teste.
- **Efeito hoje:** nenhum. Os chamadores atuais de `save_now` já estão em pontos seguros, e `on_back` devolve `true`.
- **Risco:** os Módulos 9 e 10 vão acrescentar pontos de salvamento (XP, Selos, conquistas).
- **Testes sugeridos:**
  - `save_now()` com diálogo aberto, com a tela de desafio aberta e com `_busy = true` (logo depois de `door_entered`) → `false` e nada gravado;
  - `GameInput.handle_back()` durante a transição → `true`, sem sair, menu fechado;
  - `play_seconds` não avança com o menu aberto;
  - arquivo de 65 KB → `DAMAGED_LOST`;
  - (opcional) `_write` substituível para simular a releitura diferente.

### BAIXO

- **M7-02 — A migração v0 lança SCRIPT ERROR com tipos errados.**
  - `{"schema_version":0,"position":[{},1],"flags":{}}` → `Nonexistent 'float' constructor`.
  - `"play_seconds":{}` → `Nonexistent 'int' constructor`, em `save_migrator.gd:42`.
  - O resultado final é seguro (a função aborta, o save vira `.bad` e aparece o aviso), mas num build de debug isso para no depurador.
  - Correção: checar o tipo antes de `float()`/`int()` em `_v0_to_v1`.
  - A v0 é fictícia, mas o caminho existe no código de produção.
- **M7-03 — Mensagens pensadas só para o navegador.**
  - `save_failed` ("Não deu para salvar **neste navegador**…") e `warn_save_too_new` ("**Atualize a página**") aparecem também no APK.
  - Com um save de versão mais nova (`read_only`), *Salvar* mostra `save_failed`, que fala em navegador, quando o motivo é outro.
  - Sugestão: textos neutros e uma mensagem própria para "save de versão mais nova: o progresso desta sessão não será gravado".
- **M7-04 — A conversa que muda flags e abre desafio não salva as flags.**
  - Em `_on_dialogue_finished`, `save_now()` só roda quando `challenge.is_empty()`.
  - Se o diálogo liga uma flag **e** abre um desafio que o aluno abandona (Sair), a flag só é gravada no próximo salvamento automático.
  - Sugestão: salvar as `state_actions` antes de abrir o desafio.
- **M7-05 — O isolamento dos testes depende do gancho `pre_run`.**
  - Só a rodada com `.gutconfig.json` (linha de comando, build e CI) aponta o `SaveManager` para `user://gut_saves/`.
  - Uma rodada pelo painel do GUT no editor usa outra configuração, e então os `before_each` com `SaveManager.delete_save()` **apagam o save de verdade** desta máquina, como já aconteceu uma vez (RESULTS).
  - Sugestão: nos testes que tocam o save, `before_all` com `assert_ne(SaveManager.dir, "user://")`, ou apontar a pasta ali mesmo.
- **M7-06 — Teclado: Z não aciona os botões do título e do menu.**
  - O plano (§6) diz "setas + Z/Enter". Z é só `interact`, e os `Button` respondem a `ui_accept` (Enter/Espaço).
  - O público é de toque, então o impacto é pequeno. Corrigir: incluir Z em `ui_accept` ou atualizar o plano.
- **M7-07 — Código sem uso em produção.**
  - `SaveManager.summary()` e `delete_save()` só são usados pelos testes. O comentário de `delete_save` ("novo jogo confirmado") já não vale, porque o novo jogo não apaga.
  - `has_save()` também só aparece nos testes.
  - Remover ou corrigir os comentários.
- **M7-08 (informativo) — Mapa do save inexistente.**
  - O plano (§4) põe "mapa ou spawn inexistente" entre os casos de `.bad` + `.bak`.
  - A implementação, mais simples, começa no mapa inicial com as flags do save. É razoável, mas não está listado como desvio.
  - Saves com BOM (Bloco de Notas antigo) contam como danificados.
- **M7-09 (informativo, não verificado) — Web.**
  - No navegador, o Godot sincroniza o `user://` com o IndexedDB depois de fechar um arquivo gravado.
  - Operações que só renomeiam ou removem, como mandar o corrompido para `.bad` no carregamento, só são persistidas na próxima gravação. Não há perda, porque o carregamento seguinte refaz a operação.
  - Fechar a aba logo depois de salvar pode perder a última gravação, por causa da sincronização assíncrona.
  - Vale observar no teste do iPhone.

## Verificações específicas pedidas

| Tema | Resultado |
|---|---|
| 1. Gravação segura e recuperação | ✅ A ordem está certa. Se o jogo cair entre `bak` e renomear, sobram `.bak` (anterior) e `.tmp` (descartado): perde-se só a última gravação, como documentado. Corrompido → `.bad` (N8 reprova). `.tmp` órfão descartado (N2 reprova). `TOO_NEW` no principal ou no backup → `read_only`, nada é apagado nem sobrescrito (experimento). A releitura não tem teste (M7-01/N1) |
| 2. Save editado à mão | ✅ Nunca trava (12 casos). Tipos, limites (flags ≤ 2000, 64 KB, formato de flag), campo extra ou ausente, `facing` e mapa com id inválido são recusados. Mapa inexistente → mapa inicial. Tile ocupado, fora do mapa ou gigante → spawn. Ressalva: M7-02 |
| 3. Salvamento automático | ✅ no código: depois do fade (`_busy` já falso, herói parado), ao fechar o desafio concluído (1 quadro depois, antes de o herói processar), ao fim da conversa com flags. Testes: só o "meio do passo" (M7-01); M7-04 |
| 4. Voltar do Android | ✅ Menu no mundo; duplicado ignorado nas duas ordens (o guard de 400 ms vale para o `back()` e para o `ui_cancel`; o `just_closed` evita reabrir); confirmação do título fecha; diálogo e transição: ignorado sem sair (sem teste, M7-01/N4) |
| 5. Achados do tablet | ✅ Camadas de layout com `IGNORE` (centros do título, da confirmação e do menu); a sombra do menu com `STOP` é intencional e some com o `CanvasLayer` escondido. `_blockers` é um bom teste genérico. Voltar duplicado: teste com tecla depois do aviso |
| 6. LGPD | ✅ Sem dado pessoal; `saved_at` é a hora local do aparelho, não identifica ninguém |
| 7. Testes que testam de fato | Arquivo, migração, recuperação, título e menu: ✅ (N2 e N8 reprovam; J, K e L do RESULTS). Guardas do salvamento e do Voltar: ❌ (M7-01) |

## O que bloqueia o quê

| Pendência | Bloqueia publicar? | Bloqueia a tag `m-7`? |
|---|---|---|
| M7-01 guardas sem teste | Não (o código atual está certo) | **Sim** (testes baratos, antes dos Módulos 9 e 10) |
| Teste no iPhone (Safari e tela de início: fechar/reabrir, 48 pt, FPS) | Não (é feito no site publicado) | **Sim** (usuário) |
| CI verde depois do push | **Sim** | **Sim** |
| M7-02 a M7-09 | Não | Não (M7-02/03/05 recomendados junto com o M7-01) |

## Re-auditoria (2026-12-23)

> Escopo: `git diff d520dad..ce5f73e`.
>
> Método:
> - leitura das correções em `save_manager.gd`, `save_migrator.gd`, `world.gd`, `game_input.gd` e `ui.json`;
> - leitura do `SaveSandbox` e dos testes novos;
> - GUT numa cópia no scratchpad (já apagada): **213/213 (1279 asserts)**;
> - **11 mutações** rodadas contra o GUT inteiro: as 6 que sobreviviam, a N3 separada em duas e 4 mutações novas sobre as correções.
>
> Somente leitura; só esta seção foi acrescentada.

| Achado | Situação | Evidência |
|---|---|---|
| M7-01 | ✅ | Todas as mutações que sobreviviam agora reprovam (tabela de mutações abaixo) |
| M7-02 | ✅ | O tipo é conferido antes de `float()`/`int()`. A mutação "sem a checagem" reprova `test_v0_com_tipos_errados_e_recusada` (e o SCRIPT ERROR volta a aparecer) |
| M7-03 | ✅ | Os textos ficaram neutros e há a chave nova `save_read_only` (com `UI_KEYS` no verificador). A mutação "Salvar ignora `read_only`" reprova `test_salvar_com_save_de_versao_mais_nova` |
| M7-04 | ✅ | O salvamento roda antes de abrir o desafio. A mutação "sem salvar" reprova 2 testes |
| M7-05 | ✅ | `SaveSandbox.enter()` aparece no `before_all` dos 4 arquivos que abrem o mundo e no `shot_challenge`. O `test_save_manager` usa a própria pasta `user://test_saves/`. O `after_each` reprova qualquer `World`/`Title` solto na raiz, que era a causa real de a N4 sobreviver. Boa descoberta |
| M7-06 | ✅ | Z em `ui_accept`. O teste confere só o mapeamento, o que é suficiente aqui |
| M7-07 | ✅ | `summary()` removido. O comentário de `delete_save` está corrigido |
| M7-08 | ✅ declarado | Ver a nota sobre o BOM abaixo |

**Mutações:**

| Mutação | Resultado |
|---|---|
| N1 — sem reler o `.tmp` | reprova (`test_gravacao_conferida_pela_releitura`) |
| N3a — salva com diálogo aberto | reprova (`test_nao_salva_com_dialogo_aberto`) |
| N3b — salva com desafio aberto | reprova (`test_nao_salva_com_desafio_aberto`) |
| N4 — Voltar na transição sai do jogo | reprova (`test_nao_salva_nem_sai_do_jogo_na_transicao`) |
| N5 — tempo conta com o menu | reprova (`test_tempo_de_jogo_para_com_o_menu`) |
| N6 — sem limite de 64 KB na leitura | reprova (`test_arquivo_grande_demais_e_recusado`) |
| N7 — salva na transição | reprova (`test_nao_salva_nem_sai_do_jogo_na_transicao`) |
| M7-04 desfeito | reprova (2 testes) |
| Mensagem de `read_only` desfeita | reprova |
| v0 sem checagem de tipos | reprova |
| `trim_prefix` do BOM removido | **sobrevive** |

**Nota sobre o BOM (BAIXO, informativo):**
- O `trim_prefix` do BOM é redundante: o `FileAccess.get_as_text()` do Godot já descarta o BOM UTF-8, e por isso a mutação sobrevive.
- Retifico o que escrevi no M7-08. O caso com BOM do meu experimento ia para `.bad` por outro motivo: o JSON estava incompleto, só com `schema_version`. O BOM não tinha culpa.
- O teste `test_save_com_bom_e_lido` continua válido como teste de comportamento. A linha do `trim_prefix` pode ficar como defesa.

### Veredito final
**APROVADO.**
- Todos os achados estão corrigidos, com testes que reprovam as mutações correspondentes.
- Não sobra CRÍTICO, ALTO nem MÉDIO.
- **Publicar: liberado.** A autorização do usuário foi repassada pelo coordenador; o CI precisa ficar verde depois do push.

### Status

| Pendência | Bloqueia a tag `m-7`? |
|---|---|
| Teste no iPhone (Safari e app na tela de início: fechar/reabrir mantém o progresso, 48 pt, FPS; observar o M7-09) | **Sim** (usuário, depois de publicar) |
| CI verde depois do push | **Sim** |
| M7-01 a M7-08 | Não (resolvidos) |
| M7-09, nota do BOM | Não |
