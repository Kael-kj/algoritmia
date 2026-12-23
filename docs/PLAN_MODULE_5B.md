# Plano do Módulo 5b — Lacunas, ordenar linhas, achar o bug

Autor: AGENTE 1 (Arquiteto). Data: 2026-12-23. Status: **aprovado pelo usuário em 2026-12-23** (com as 3 decisões propostas).
Base: ROADMAP §Módulo 5b, RF-22, RF-23, RF-24, RF-27, RF-28, RNF-05, RNF-06, RNF-12, TESTING §2, ADR-016; aprendizados do 5a (M5A-01, M5A-R1, M5A-S1).

## 1. O que o jogador vai ver
A Pedra do Selo passa a fazer **5 perguntas em sequência**: as 2 do 5a e depois as 3 novas (lacunas, ordenar linhas, achar o bug). Quem já resolveu as 2 primeiras vai direto para a 3ª. Tudo continua com erro sem penalidade, Dica do Gabriel depois do 1º erro, explicação e Continuar no acerto, e Sair a qualquer momento.

### 1.1 Completar lacunas (RF-22)
1. O código aparece com **espaços vazios** destacados (`____`), e embaixo fica um **banco de fichas** (`3`, `2`, `-`, `+`).
2. **Tocar:** a primeira lacuna vazia fica selecionada (borda dourada). Tocar numa ficha coloca o valor nela, e a seleção passa para a próxima vazia. Tocar numa lacuna já preenchida a seleciona de novo, e tocar outra ficha troca o valor.
3. **Arrastar:** também dá para arrastar uma ficha até uma lacuna.
4. As fichas **não somem do banco**: a mesma ficha pode servir para mais de uma lacuna. O formato já permite a resposta repetir uma ficha.
5. Quando todas estão preenchidas, o botão **"Verificar"** é liberado.
6. **Erro:** ✗ e a mensagem de erro; as fichas ficam no lugar para o jogador trocar. A tela **não diz qual lacuna está errada**, porque isso entregaria a resposta; quem ajuda é a Dica.
7. **Acerto:** ✓ nas lacunas e a explicação.

### 1.2 Ordenar linhas (RF-23)
1. As linhas aparecem **embaralhadas** (nunca já na ordem certa), em fonte monoespaçada, com a indentação visível. Cada linha tem uma **alça** (≡) à esquerda.
2. **Arrastar:** segurar a linha e arrastar até a nova posição. Uma marca mostra onde ela vai cair. Perto da borda da área, a lista rola sozinha.
3. **Tocar (acessibilidade, critério 3 do ROADMAP):** tocar numa linha a seleciona; tocar em outra linha move a selecionada para aquela posição. Tocar de novo na mesma linha desfaz a seleção.
4. **"Verificar"** sempre liberado. Aceita a ordem de `answer.order` **ou qualquer uma de `alternatives`**.
5. **Erro:** ✗ e a mensagem; as linhas ficam como estão para ajustar. **Acerto:** ✓ e a explicação.

### 1.3 Achar o bug (RF-24)
1. O código aparece com **cada linha tocável**.
2. **Sem `fixes`:** tocar na linha é a resposta. Linha errada: ✗ nela e ela fica desativada, como nas opções do 5a. Linha certa: ✓.
3. **Com `fixes`:** tocar na linha certa marca a linha com ✓ e mostra a pergunta **"Qual é o conserto?"** com as opções de conserto, que funcionam como a múltipla escolha. Só a combinação linha + conserto conclui o desafio. Linha errada: ✗ na linha, como acima.

## 2. Arquitetura
| Peça | Arquivo | Papel |
|---|---|---|
| Validadores | `scripts/logic/validators/fill_blanks_validator.gd`, `order_lines_validator.gd`, `find_bug_validator.gd` | Lógica pura `is_correct(challenge, answer) -> bool`, sem erro para resposta malformada. Formatos: `{"blanks": [ids]}`, `{"order": [ids]}`, `{"line": id}` ou `{"line": id, "fix": id}`. Mais `check_line(challenge, line)` para o 1º passo do achar o bug. |
| `ChallengeService` | `scripts/autoload/challenge_service.gd` | `SUPPORTED` ganha os 3 tipos. Com isso, o linter passa a aceitar `start_challenge` para eles (regra do M5A-02). |
| Base dos widgets | `scenes/challenges/widgets/challenge_widget.gd` (novo) | Interface comum: `setup(challenge, ...)`, sinal `answered(answer)`, `show_wrong(answer)`, `show_right(answer)`. O `ChoiceWidget` passa a seguir essa base. A `ChallengeScreen` deixa de conhecer cada tipo e só escolhe o widget pelo `ChallengeService.widget_of`. |
| `FillBlanksWidget` | `scenes/challenges/widgets/fill_blanks/` | Código com lacunas como botões (≥ 41 px de altura no toque), banco de fichas e Verificar. |
| `OrderLinesWidget` | `scenes/challenges/widgets/order_lines/` | Lista reordenável: arrastar com marca de destino, rolagem automática na borda, tocar → tocar, Verificar. |
| `FindBugWidget` | `scenes/challenges/widgets/find_bug/` | Linhas tocáveis e, se houver, a etapa do conserto (reusa o `ChoiceWidget`). |
| Interface | `content/pt_BR/ui.json` | Chaves novas: `check` ("Verificar"), `choose_fix` ("Qual é o conserto?"), `blank_hint` (texto de acessibilidade da lacuna). O linter exige todas (`UI_KEYS`). |
| Conteúdo | `content/pt_BR/dialogues/house.json` | A sequência da pedra ganha 3 variantes (`not_done`) com `start_challenge` para os 3 desafios novos, antes da fala de silêncio. |
| Ícone | `tools/art/make-icons.ps1` | Gera o ícone da alça (≡, 10×10), porque a fonte padrão pode não ter o símbolo. Sem download. |

### 2.1 Toque e arrasto
- O arrasto usa o **drag and drop dos Controls do Godot**, que funciona com toque porque o toque chega como mouse (`emulate_mouse_from_touch`). No site, a página já tem `touch-action: none`: o navegador não rola nem dá zoom no canvas (critério 2).
- **Conflito com a rolagem:** a área do desafio rola (correção do M5A-01). Para não brigar com o arrasto, o arrasto começa **pela alça ou por um toque segurado** (~0,3 s); um gesto rápido continua rolando a área. Arrastar uma ficha no fill_blanks não conflita, porque o banco fica fora da área que rola.
- **Um toque = um efeito** (M3-01): os widgets ignoram o toque do mesmo quadro em que a tela abriu, e o arrasto não dispara toque ao soltar.

### 2.2 Layout (480×270 lógicos)
- Mantém a estrutura do 5a: corpo com rolagem e barra de baixo que cresce com a mensagem. O **Verificar** fica na barra, ao lado de Dica e Sair, sempre à vista.
- **Lacunas:** o código ocupa o corpo; o banco de fichas fica fixo logo acima da barra, numa faixa de até 2 fileiras de botões de 41 px. Se houver muitas fichas, a faixa rola na horizontal.
- **Ordenar:** uma linha por item, com 41 px de altura. Com 12 linhas, a lista passa da tela e rola (com rolagem automática durante o arrasto).
- **Achar o bug:** uma linha por item, com 41 px; os consertos aparecem abaixo das linhas.

## 3. Testes
- **Validadores** (TESTING §2), para cada tipo:
  - resposta certa e cada erro relevante: lacuna trocada, ordem trocada, linha errada e conserto errado;
  - **`alternatives`** aceitas em ordenar linhas;
  - achar o bug **com e sem `fixes`**: com `fixes`, só a linha não basta; sem `fixes`, um `fix` sobrando é recusado;
  - malformadas (nulo, tipo errado, ids inexistentes, número errado de lacunas, ordem com linha repetida ou faltando) → `false` sem erro;
  - todo desafio desses tipos no conteúdo real passa pelos vetores.
- **Paridade:** `tests/vectors/answers.json` ganha os vetores dos 3 tipos.
- **Widgets:**
  - lacunas: tocar/selecionar/trocar, Verificar bloqueado até preencher, mesma ficha em duas lacunas;
  - ordenar: mover por toque → toque, embaralhamento nunca começa na ordem certa;
  - achar o bug: as duas etapas.
  - O arrasto é testado com os métodos de drag and drop dos Controls; o arrasto com o dedo é testado no aparelho.
- **Integração:** a pedra apresenta os 5 desafios em sequência até a fala de silêncio; erro → Dica → acerto em cada tipo novo.
- **Layout:** conteúdo no limite do linter para cada tipo novo (12 linhas, 12 fichas, consertos de 80 caracteres). Os botões ficam dentro da tela em 480×270, e cada teste é conferido com uma mutação que precisa reprovar (lição do M5A-R2).
- **Aparelhos** (tablet pelo APK, iPhone pelo site):
  - arrastar com o dedo sem rolar nem dar zoom na página;
  - tocar → tocar;
  - toque único;
  - leitura e FPS com cada tela aberta.

## 4. Critérios de aceite (ROADMAP)
1. Testes verdes, incluindo `alternatives` e `fix` opcional.
2. Arrastar funciona com o dedo no Android e no iPhone sem rolar nem dar zoom na página.
3. Alternativa por toque (origem → destino) disponível.
4. Extra (como no 5a): alvos ≥ 48 dp/pt, certo/errado por ícone e cor, ≥ 30 FPS, versão **0.5.1**.

## 5. Fora do escopo
- Realce de sintaxe (5c, junto com as pendências M4-B4/R4 do verificador).
- Comandos do personagem (6).
- Save do progresso (7).
- Pontos e ranking (8b/11).
- Desafios novos além dos 5 do tutorial (Módulo 12).

## 6. Riscos
- **Arrasto dentro de área com rolagem** é o ponto mais delicado. Mitigação: alça e toque segurado, e o tocar → tocar como caminho que sempre funciona; teste no aparelho antes de fechar.
- **Espaço na tela com 12 linhas** em 480×270: só cabem ~4 linhas de 41 px. Mitigação: rolagem automática no arrasto e tocar → tocar, que não depende de ver a lista inteira.
- **Fichas iguais a texto de código** no banco (ex.: `"`, `:`): a fonte monoespaçada e botões largos o bastante para 1 caractere (mínimo 41×41 px).

## 7. Decisões para o usuário
1. **A pedra faz as 5 perguntas em sequência** (proposta). A alternativa seria espalhar os desafios novos em outros objetos da casa, o que fica melhor com o conteúdo do Módulo 12.
2. **No erro das lacunas, não mostrar qual lacuna está errada** (proposta), para não entregar a resposta; a Dica ajuda.
3. **Sem download de assets:** o ícone da alça é gerado por script.
