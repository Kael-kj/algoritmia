# Plano do Módulo 3 — Interação, NPCs, diálogo e flags

Autor: AGENTE 1 (Arquiteto). Data: 2026-12-22. Status: **aprovado pelo usuário em 2026-12-22**; implementado (ver `RESULTS_MODULE_3.md`).
Base: ROADMAP §Módulo 3, RF-03, RF-05, RF-10, RF-11, RF-12, RF-14, RNF-06, RNF-12, ADR-015.

## 1. O que o jogador vai ver
1. Na Vila de Origem está o **Conselheiro Gabriel**, perto da casa.
2. A **porta da Casa do Aprendiz começa trancada**. Ao encostar nela, aparece "Está trancada. Talvez alguém na vila tenha a chave."
3. Perto do Gabriel, surge o botão **"Falar"** (≥ 48 dp). No teclado, a tecla é E, Espaço ou Enter.
4. Abre uma **caixa de diálogo** com o nome, um retrato (o rosto do sprite ampliado) e o texto aparecendo letra por letra. Um toque completa o texto e o próximo avança.
5. No fim da conversa, ele entrega a chave: a flag `house_key` é ligada e a **porta se abre** (ação `open_door`).
6. Ao falar com ele de novo, **a fala é outra** ("Já foi ver a casa? Lá dentro...").
7. Enquanto o diálogo está aberto, o personagem não anda.

## 2. Arquitetura
| Peça | Arquivo | Papel |
|---|---|---|
| `GameState` (autoload) | `scripts/autoload/game_state.gd` | Flags em memória (`set_flag`, `has_flag`, sinal `flag_changed`). O save em disco fica para o módulo do SaveManager. |
| `DialogueRunner` | `scripts/logic/dialogue_runner.gd` | Lógica pura (testável sem cena): carrega o JSON, valida, escolhe a variante pela flag, entrega as falas uma a uma e devolve as ações no fim. |
| `DialogueBox` | `scenes/ui/dialogue/dialogue_box.tscn/.gd` | Interface: nome, retrato, texto progressivo e indicador ▶. Usa o `DialogueRunner`. |
| `Npc` | `scenes/actors/npc/npc.tscn/.gd` | Personagem parado, com área de interação; vira para o jogador ao conversar. |
| `CharacterFrames` | `scripts/logic/character_frames.gd` | Monta as animações a partir da folha 48×64. Hoje isso está dentro do `Player`; passa a ser compartilhado com os NPCs. |
| Interação | `GameInput` + HUD | Ação `interact`; o botão "Falar"/"Examinar" aparece quando há algo ao alcance. |
| Mapas | `village.json` | Novos campos: `npcs` (id, sprite, célula, direção, diálogo) e `locked` na porta (flag exigida + diálogo de "trancada"). Validados pelo `MapData`. |
| Conteúdo | `content/pt_BR/dialogues/village.json` | Todas as falas. Nenhum texto de diálogo fica em `.gd`. |

### Formato do diálogo (JSON)
```json
{
  "speakers": {"gabriel": {"name": "Conselheiro Gabriel", "sprite": "mentor"}},
  "dialogues": {
    "gabriel_intro": {
      "variants": [
        {"if": {"flag": "house_key"}, "lines": [{"who": "gabriel", "text": "..."}]},
        {"lines": [{"who": "gabriel", "text": "..."}],
         "actions": [{"set_flag": "house_key"}, {"open_door": "house"}]}
      ]
    },
    "house_locked": {"variants": [{"lines": [{"text": "Está trancada..."}]}]}
  }
}
```
- O jogo usa a **primeira variante** cuja condição é verdadeira, e a última fica sem condição.
- Ações aceitas: `set_flag`, `clear_flag` e `open_door`. O `start_challenge` fica reservado para o Módulo 5; se aparecer agora, dá erro claro.
- **Validação ao carregar**, com erro que diz o arquivo e o id: falante, diálogo ou ação desconhecidos; variante sem falas; última variante com condição; texto vazio; tamanho máximo de texto.

## 3. Falas do Conselheiro Gabriel (rascunho para você aprovar o tom, ADR-015)
**Primeira conversa:**
1. "Olá! Você deve ser o novo aprendiz. Eu sou o Gabriel, conselheiro aqui da vila."
2. "Aqui em Algoritmia, tudo funciona com lógica: passos claros, um depois do outro."
3. "E já vou avisando: aqui não existe dúvida burra. Perguntar é o primeiro passo de qualquer programa."
4. "Tome, a chave da Casa do Aprendiz. Ela é sua agora. Lá dentro começa a sua jornada."
5. "Se travar em algum momento, é só vir falar comigo. A gente resolve junto."

**Depois da chave:**
1. "Já foi ver a casa? Pode entrar sem pressa."
2. "Errar faz parte. Cada erro mostra um caminho que a gente ainda não conhecia."

## 4. Testes
- **Unitários do `DialogueRunner`:** escolha da variante pela flag, ações devolvidas no fim, avanço até o fim, reinício, e erro claro para falante, diálogo ou ação inválidos (critério 1).
- **Unitários do `GameState`:** ligar e desligar flags e o sinal `flag_changed`.
- **`MapData`:** campos `npcs` e `locked` válidos e inválidos (NPC em célula sólida ou em cima de spawn ou porta; diálogo inexistente).
- **Integração com a cena do mundo:**
  - a porta trancada não leva à casa e mostra a fala de "trancada";
  - depois de conversar com o Gabriel, a flag liga, a porta abre e a fala muda (critérios 2 e 3);
  - os controles ficam desligados durante o diálogo.
- **Teste de conteúdo:** nenhum texto das falas aparece em arquivos `.gd` (critério 4, o equivalente automatizado do `grep`), e todos os diálogos citados nos mapas existem.
- **Manual:** tablet (APK) e iPhone (site), com o toque no botão Falar, o texto progressivo, o FPS e o tamanho do texto legível.

## 5. Critérios de aceite (ROADMAP)
1. Testes verdes.
2. A fala muda depois da flag.
3. A porta abre por uma ação do diálogo.
4. Nenhum texto de diálogo em `.gd`.

Critérios extras deste plano:
- botão de interação com ≥ 48 dp e contraste AA (RNF-12);
- ≥ 30 FPS no tablet e no iPhone.

## 6. Fora do escopo (fica para depois)
- Escolhas com ramificação (RF-13, futuro).
- Salvar as flags em disco (módulo do SaveManager). Até lá, **fechar o jogo tranca a porta de novo**.
- Dicas do Gabriel quando o jogador trava num desafio (junto com os desafios, Módulo 5+).
- Textos da interface ("Falar", "Jogar") em arquivo de tradução: fica para o módulo de conteúdo (Módulo 4), junto com o ContentDB.

## 7. Riscos
- **Toque duplo:** o mesmo toque pode abrir o diálogo e já avançar a primeira fala. Por isso o diálogo ignora a entrada no primeiro quadro.
- **NPC bloqueando o caminho:** o `MapData` recusa NPC na frente de porta ou spawn, e o teste de alcance a pé passa a considerar o NPC sólido.
- **Fonte pequena no celular:** o texto usa a escala do projeto (480×270 ampliado). Vou verificar a legibilidade no tablet e no iPhone.
