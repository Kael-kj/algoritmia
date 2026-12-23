# Plano do Módulo 8b — Montar o programa: lógica

> Agente 1 (Arquiteto), 2026-12-23. Base: ROADMAP (8a–8c), RF-25, Revisão 3 §4.2 (Selos 3–6) e §5.4, ADR-019, resultados e auditoria do 8a. Traz M8A-R1 e M8A-R2.

## 1. Objetivo
Dar ao "montar o programa" as peças dos Selos 3 a 6:

| Selo | Conceito | "Criar" no fim do Selo (Revisão 3) | Peça nova |
|---|---|---|---|
| 3 | Condição | Desviar de obstáculos que mudam a cada tentativa | `se … então … senão … fim` + sensores |
| 4 | Variáveis | Contar moedas no caminho | `moedas ← 0`, `moedas ← moedas + 1` |
| 5 | Repetir enquanto | Andar até a parede sem saber a distância | `enquanto … faça … fim` |
| 6 | Lógica combinada | Abrir portas com duas condições | `e`, `ou`, `não` e comparações (`moedas = 3`, `<`, `>`) |

Tudo continua sendo avaliado **por objetivo**, agora quase sempre em **vários cenários**: o mesmo programa precisa funcionar em mapas diferentes. É isso que obriga a usar `se` e `enquanto` em vez de decorar o caminho.

## 2. As peças

### 2.1 Sensores (o que o herói "vê")
| Sensor | Verdadeiro quando |
|---|---|
| `frente livre` | o tile à frente não é árvore nem borda |
| `há chave aqui` | há uma chave no tile do herói |
| `há moeda aqui` | há uma moeda no tile do herói |
| `na bandeira` | o herói está na bandeira |

Letra nova na grade: `M` (moeda). A moeda fica no chão e não é recolhida; serve para contar.

### 2.2 Blocos novos (texto em pseudocódigo colorido, como no 8a)
```
se frente livre então        enquanto não na bandeira faça        moedas ← 0
    andar                        andar                            moedas ← moedas + 1
senão                        fim
    virar à direita
fim
```
- **`se`**: o `senão` é opcional. Um toque no bloco `se` da paleta cria `se … então / fim`, e um botão **senão** na linha do `se` liga e desliga essa parte.
- **`enquanto`**: mesmo jeito de montar do `repita` (corpo entre a linha e o `fim`).
- **Variáveis**: o desafio declara os nomes (até 2, por exemplo `moedas`), e cada uma começa em 0.
  - `x ← N` (N de 0 a 9);
  - `x ← x + 1` ou `x ← x − 1`.
- **Comparações** (dentro de uma condição): `x = N`, `x < N`, `x > N`.

### 2.3 Como escolher a condição
Ao tocar na condição de uma linha `se` ou `enquanto`, abre um **painel de condição** por cima do programa:
```
┌ condição ─────────────────────────────────┐
│ [não]  [frente livre ▾]                    │
│ [e / ou / —]                               │
│ [não]  [moedas] [<] [3]                    │
│                         [Pronto]           │
└────────────────────────────────────────────┘
```
- Cada parte é um botão que troca de valor a cada toque: o sensor ou a variável, o operador e o número. É o mesmo jeito do número do `repita`.
- Só aparecem os sensores e as variáveis que o desafio libera.
- Uma condição tem no máximo **2 partes**, ligadas por `e` ou `ou`, e cada parte pode ter `não`. Isso cobre o Selo 6 ("duas condições") sem virar uma árvore difícil de montar no celular.

### 2.4 Paleta
Com muitos blocos, a paleta passa a ter **2 linhas**. A primeira traz as ações (`andar`, `virar`, `pegar`). A segunda traz o controle e as variáveis (`repita`, `se`, `enquanto`, `←`). Só aparecem os blocos que o desafio libera, então os primeiros Selos continuam com 1 linha.

## 3. Regras do simulador
- **Contagem de passos:**
  - cada bloco executado conta 1, **inclusive cada teste de condição** do `se` e do `enquanto`;
  - o limite sobe para **500**, porque agora as condições também contam;
  - assim, `enquanto frente livre` sem nada dentro (laço que não anda) também é encerrado.
- **Animação:** quando uma condição é testada, a linha acende e mostra **sim** ou **não** ao lado, por um instante. O aluno vê por que o programa entrou ou não no `se`.
- **Objetivo:** além da bandeira e das chaves, cada cenário pode exigir o valor final de uma variável: `"expect": {"moedas": 3}`. Cenários diferentes com contagens diferentes impedem que o aluno escreva `moedas ← 3` direto.
- **Erros novos:** variável fora do permitido, número fora de 0 a 9 e condição malformada. Na resposta, tudo isso é programa inválido; no conteúdo, é `bad_program`.

## 4. Conteúdo (JSON)
```json
{
  "type": "build_program",
  "blocks": ["andar", "virar", "se", "enquanto", "atribuir"],
  "sensors": ["frente_livre", "ha_moeda"],
  "variables": ["moedas"],
  "scenarios": [
    {"rows": ["#######", "#HM.M.G", "#######"], "facing": "right", "expect": {"moedas": 2}},
    {"rows": ["#######", "#H.MMMG", "#######"], "facing": "right", "expect": {"moedas": 3}}
  ],
  "solution": [ ... ]
}
```
- Blocos: `{"do": "se", "cond": C, "then": [...], "else": [...]}`, `{"do": "enquanto", "cond": C, "body": [...]}` e `{"do": "atribuir", "var": "moedas", "value": 0}` ou `{"do": "atribuir", "var": "moedas", "add": 1}`.
- Condição `C`: `{"sense": "frente_livre"}`, `{"var": "moedas", "op": "<", "value": 3}`, `{"not": C}`, `{"and": [C, C]}` ou `{"or": [C, C]}`.
- O verificador continua **rodando a solução** em todos os cenários. Ele também confere se os sensores e as variáveis usados na solução foram liberados.

## 5. Desafios de exemplo
Como no 8a, entram **3 desafios provisórios** na Pedra do Selo, depois dos 7 atuais:
1. **Condição:** o mesmo programa em 2 corredores com a árvore em lugares diferentes (`se frente livre … senão virar`);
2. **Enquanto:** andar até a bandeira sem saber a distância, em 3 cenários de comprimentos diferentes;
3. **Variável:** contar as moedas do caminho em 2 cenários.

O conteúdo de verdade entra nos Módulos 11 a 13.

## 6. Pendências trazidas
- **M8A-R1:** teste para a guarda de 2 dedos no arrasto da paleta.
- **M8A-R2:** zerar a contagem de dedos quando o app perde o foco, como no D-pad (M6-05).
- **Reordenar linhas arrastando:** continua fora, porque no iPhone não fez falta. Fica registrado como decisão.

## 7. Como fica no código

| Arquivo | Mudança |
|---|---|
| `scripts/logic/program_sim.gd` | Condições, sensores, variáveis, `se` e `enquanto`, contagem de passos nova, resultado do teste nos passos (para o "sim/não") |
| `scripts/logic/validators/program_validator.gd` | Confere `expect`, sensores e variáveis liberados |
| `scripts/logic/content_linter.gd` | `sensors`, `variables`, `expect`, letra `M`, solução com as peças novas |
| `scripts/logic/pseudo_lang.gd` | Texto de cada bloco e condição; `←` |
| `scenes/challenges/widgets/program/` | Blocos novos, linha `senão`, painel de condição, paleta em 2 linhas, "sim/não" na animação |
| `scenes/challenges/widgets/challenge_widget.gd` | M8A-R2 |
| `content/pt_BR/ui.json`, `regions/tutorial.json`, `dialogues/house.json` | Textos e os 3 desafios de exemplo |
| `tests/` | Simulador, tela, verificador e vetores |
| `docs/CONTENT_GUIDE.md` | Peças novas |
| `project.godot` | Versão 0.8.1 |

## 8. Testes
- **Simulador:**
  - cada sensor;
  - `se` com e sem `senão`;
  - `enquanto` que termina e que não termina, inclusive o laço vazio;
  - variáveis e comparações;
  - `e`, `ou`, `não`;
  - `expect` em vários cenários;
  - o limite de 500 contando as condições;
  - aninhamento (`se` dentro de `enquanto` dentro de `repita`).
- **Vetores:**
  - para cada desafio de exemplo, **duas soluções diferentes aceitas**;
  - programas que passam num cenário e falham em outro;
  - programas malformados.
- **Verificador:** `bad_program` para cada caso novo; solução que usa sensor ou variável não liberados.
- **Tela (cliques e toques de verdade):**
  - montar `se`/`senão` e `enquanto`;
  - painel de condição (cada botão, `não`, `e`/`ou`, Pronto e Voltar);
  - `←` com variável e número;
  - "sim/não" na animação;
  - paleta em 2 linhas sem cortar nada em 480×270;
  - M8A-R1 e M8A-R2.
- **Mutações:** condição invertida; `senão` ignorado; `enquanto` testando só uma vez; condições sem contar passos; `expect` não conferido; `e` virando `ou`.
- **Aparelhos:** tablet e iPhone. O que observar: montar uma condição de 2 partes só com toques, a animação a 60 FPS e a paleta de 2 linhas.

## 9. Critérios de aprovação
1. Testes verdes e mutações reprovando.
2. Vetores certos e errados, com duas soluções aceitas por desafio.
3. Laços que não terminam, inclusive o vazio, encerrados com aviso.
4. Um programa que só funciona num dos cenários é recusado.
5. Todo desafio tem a solução verificada em todos os cenários.
6. Botões com pelo menos 48 pt e 60 FPS no tablet e no iPhone; o painel de condição usável só com toques.

## 10. Riscos
| Risco | Mitigação |
|---|---|
| Painel de condição confuso no celular | Máximo de 2 partes; cada parte com botões grandes que trocam o valor; o texto da condição em pseudocódigo aparece em cima, atualizado a cada toque |
| Paleta de 2 linhas tirando espaço da grade | Só nos desafios que liberam muitos blocos; o teste de layout cobre o pior caso (todos os blocos) |
| Animação longa com `enquanto` | Pular continua; o "sim/não" dura pouco |
| Programa com muitas linhas (`se` + `senão` + `fim`) | Lista com rolagem própria (8a); linha que roda sempre à vista |

## 11. Fora deste módulo
- Procedimentos e listas: 8c.
- Portas, alavancas e NPCs na grade: quando um capítulo precisar (Módulos 12 a 14).
- Mais de 2 variáveis, números acima de 9 e texto: não fazem falta nos Selos da 1.0.
