# Plano do Módulo 7 — Save local, tela de título e menu de pausa

> Agente 1 (Arquiteto), 2026-12-23. Roadmap Revisão 3. **Aguarda aprovação do usuário.**

## 1. Objetivo
O progresso deixa de sumir quando o jogo fecha. Entram:
- a **tela de título** com *Novo jogo* e *Continuar*;
- o **menu de pausa**.

Tudo fica **só no aparelho** (ADR-018). Nada vai para a internet e não há conta.

## 2. O que é salvo
Um único espaço de save, como nos jogos de Game Boy, num arquivo JSON em `user://save.json`. No navegador, o Godot guarda esse arquivo no armazenamento do site (IndexedDB).

| Campo | Conteúdo |
|---|---|
| `schema_version` | Versão do formato (começa em 1) |
| `game_version` | Versão do jogo que salvou (ex.: 0.7.0) |
| `saved_at` | Data e hora (relógio do aparelho) |
| `play_seconds` | Tempo de jogo |
| `map`, `cell`, `facing` | Onde o herói está e para onde olha |
| `flags` | Todas as flags: portas abertas, chave da casa, desafios concluídos (`done.<id>`) |

Nada de dado pessoal: sem nome, e-mail nem idade. Experiência, nível e Selos entram nos Módulos 9 e 10, com uma migração do formato.

## 3. Quando salva
- **Automático:**
  - ao trocar de mapa (depois do fade);
  - ao concluir um desafio;
  - ao terminar um diálogo que mudou alguma flag.
- **Manual:** *Salvar* no menu de pausa, com o aviso "Jogo salvo".
- **Nunca no meio** de um diálogo, desafio, transição ou passo: o save guarda o herói parado no centro de um tile.

Recomendo o salvamento automático além do manual. Um aluno que fecha a aba sem salvar não perde a última meia hora, e isso não muda a sensação de Game Boy.

## 4. Proteções do arquivo
- **Gravação segura:**
  1. grava em `save.tmp`;
  2. relê e confere;
  3. guarda o save anterior como `save.bak`;
  4. renomeia `save.tmp` para `save.json`.

  Se o jogo fechar no meio, um dos dois arquivos continua bom.
- **Arquivo corrompido** (JSON inválido, campo faltando ou com tipo errado, mapa ou spawn inexistente):
  1. o arquivo ruim vira `save.bad`;
  2. o jogo carrega o `save.bak`;
  3. aparece o aviso "Seu último save estava danificado; voltamos ao anterior".

  Sem backup bom, o jogo começa do zero com um aviso e nunca trava.
- **Migração:** a função `SaveMigrator.migrate(dados)` leva um save antigo até a versão atual, passo a passo. Um save de versão **mais nova** que o jogo (de uma versão futura aberta numa antiga) não é apagado: o jogo avisa e não grava por cima.
- **Validação ao carregar:**
  - flags só com o formato de id conhecido;
  - mapa e spawn existentes;
  - tile livre; se não estiver, o herói vai para o spawn inicial do mapa;
  - limites de tamanho: no máximo 2.000 flags e 64 KB.

## 5. Tela de título
A tela provisória do Módulo 1 dá lugar a:
- nome do jogo;
- **Continuar**, só se houver save, com o tempo de jogo e o nome do mapa;
- **Novo jogo**. Se já houver save, pede confirmação ("Começar de novo apaga o progresso salvo. Continuar?") e só apaga quando o novo jogo salva pela 1ª vez;
- a versão do jogo.

O botão do spike de plataformas continua, mas **só em build de debug**.

## 6. Menu de pausa
- **Como abre:**
  - botão **Menu** no canto superior direito, com pelo menos 48 pt, só no mundo;
  - teclado: Esc ou Tab;
  - **Voltar do Android** no mundo. Hoje ele fecha o jogo, que é o M5A-S3. Com o menu aberto, Voltar fecha o menu.
- **Itens agora:** *Continuar*, *Salvar* e *Voltar ao título* (salva antes).
- **Itens futuros:** Selos, Conquistas e Diário (Módulo 10) e Opções (Módulo 15).
- Com o menu aberto, o mundo para e os controles de toque somem, como nos diálogos.
- Navegável por toque e por teclado (setas + Z/Enter).

## 7. Como fica no código

| Arquivo | Mudança |
|---|---|
| `scripts/logic/save_data.gd` (novo) | Montar, validar e ler o dicionário do save; lógica pura |
| `scripts/logic/save_migrator.gd` (novo) | Migrações por versão; lógica pura |
| `scripts/autoload/save_manager.gd` (novo autoload) | Gravação segura, backup, corrompido, `has_save()`, `load_game()`, `save_game()`, `delete()`; pasta configurável para os testes |
| `scripts/autoload/game_state.gd` | `to_dict()`/`from_dict()` das flags, tempo de jogo; sinal `changed` para o salvamento automático |
| `scenes/title/` (novo) | Tela de título, que passa a ser a cena principal |
| `scenes/ui/pause_menu/` (novo) | Menu de pausa; entra no grupo `back_handlers` |
| `scenes/ui/hud/` | Botão Menu |
| `scenes/world/world.gd` | Começa do save ou do novo jogo; salva automaticamente nos pontos da §3; pasta de mapas configurável (fixture de teste) |
| `scripts/autoload/game_input.gd` | Voltar no mundo abre o menu em vez de sair |
| `content/pt_BR/ui.json` | Textos novos (menu, avisos, confirmação) |
| `project.godot` | Cena principal = título; versão 0.7.0 |

## 8. Testes
**Unitários:**
- `test_save_data`: ida e volta; cada campo inválido é recusado; limites; flag com formato estranho.
- `test_save_migrator`: v0 fictícia → v1; versão mais nova recusada; versão atual intacta.
- `test_save_manager` (pasta temporária):
  - gravação segura;
  - `.tmp` sobrando de uma gravação interrompida;
  - corrompido → `.bad` + backup + aviso;
  - sem backup → começa do zero;
  - apagar.

**Integração:**
- `test_world_save`:
  - salvar e recarregar volta ao mesmo mapa, tile, direção e flags (porta da casa aberta, desafio concluído);
  - o salvamento automático dispara ao trocar de mapa e ao concluir um desafio, e não dispara no meio do passo;
  - tile do save ocupado → spawn inicial.
- `test_title`: Continuar só com save; Novo jogo com save pede confirmação.
- `test_pause_menu`: abre e fecha com Esc e com o Voltar; o mundo não anda com o menu aberto; Salvar grava; Voltar ao título salva.
- **M6-R1:** mapa de fixture com uma porta em campo aberto; andar até ela segurando a direção para em cima da porta e troca de mapa.

**Mutações:** sem backup; sem conferir a versão; salvamento automático no meio do passo; Voltar saindo do jogo no mundo.

**Aparelhos:** fechar e reabrir mantém o progresso:
- no APK, fechando o app pelo multitarefa;
- no Safari do iPhone, fechando a aba;
- no **app instalado na tela de início**.

Também: menu com pelo menos 48 pt e 60 FPS.

## 9. Critérios de aprovação
1. Testes verdes e mutações reprovando.
2. Progresso mantido ao fechar e reabrir no Android (APK) e no iPhone (Safari e tela de início).
3. Save corrompido nunca trava o jogo e nunca apaga o backup.
4. Voltar no mundo abre o menu em vez de fechar o jogo.
5. Nenhum dado pessoal no save.
6. Botões do título e do menu com pelo menos 48 pt; 60 FPS no tablet e no iPhone.

## 10. Riscos
| Risco | Mitigação |
|---|---|
| **Safari apaga dados de sites não usados por 7 dias** (regra de privacidade do iOS) | Vale para o site aberto no Safari, não para o app instalado na tela de início. O jogo vai **recomendar instalar na tela de início** (aviso no título, Módulo 16). Se o usuário quiser, um "código do save" para copiar e colar pode entrar no Módulo 16 |
| Navegador em modo anônimo não guarda nada | Aviso no título quando a gravação falha |
| Save editado à mão | Sem ranking não há o que trapacear; a validação só impede que o jogo quebre |
| Mudança de formato nos Módulos 9 e 10 | `schema_version` + migração com teste a cada mudança |

## 11. Fora deste módulo
- Selos, conquistas e diário no menu: Módulo 10.
- Opções (volume, texto grande): Módulo 15.
- Aviso de instalar na tela de início e botão Atualizar: Módulo 16.
- Vários espaços de save: não planejado.
