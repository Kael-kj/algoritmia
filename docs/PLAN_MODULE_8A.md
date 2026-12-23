# Plano do Módulo 8a — Montar o programa (base)

> Agente 1 (Arquiteto), 2026-12-23. Base: ROADMAP (Módulos 8a–8c), RF-25, Revisão 3 §4 e §5.4, ADR-019. Traz a pendência M5C-R1.

## 1. Objetivo
É o primeiro desafio em que o aluno **cria**, em vez de escolher ou ordenar uma resposta pronta:
1. ele monta um programa com blocos (`andar`, `virar`, `pegar`, `repita`);
2. aperta **Rodar**;
3. vê o herói executar, passo a passo, numa grade pequena.

Vale **qualquer programa que cumpra o objetivo** (chegar à bandeira, pegar a chave), e não uma resposta fixa (ADR-019: "ver → praticar → **criar**").

É a base dos 8b (`se`, `enquanto`, variáveis), 8c (procedimentos, listas) e 9 (duelos).

## 2. Como o aluno usa

```
┌─ enunciado ──────────────────────────────────────┐
│ Leve o herói até a bandeira e pegue a chave.      │
├─ grade ────────────┬─ programa ───────────────────┤
│ 🌳 🌳 🌳 🌳 🌳      │ 1 andar                      │
│ 🌳 🧝→ . 🔑 🌳      │ 2 andar                      │
│ 🌳 .  🌳 .  🌳      │ 3 pegar                      │
│ 🌳 .  .  🚩 🌳      │ 4 virar à direita   ◀ escolhido│
│ 🌳 🌳 🌳 🌳 🌳      │ 5 repita 2 vezes             │
│                    │ 6     andar                  │
│                    │ 7 fim                        │
├─ blocos ───────────┴──────────────────────────────┤
│ [andar] [virar ⟲] [virar ⟳] [pegar] [repita]  [Apagar] [▶ Rodar] │
└───────────────────────────────────────────────────┘
```

- **Montar, sem arrastar:**
  - tocar num bloco da paleta põe esse bloco **depois da linha escolhida** (ou no fim);
  - tocar numa linha do programa escolhe essa linha;
  - **Apagar** tira a linha escolhida (o `repita` sai com o que está dentro).
- **Montar arrastando:** arrastar da paleta para um ponto do programa, ou arrastar uma linha para outro lugar. Reaproveita o arrasto do 5b, já testado no iPhone.
- **`repita`:**
  - o número é um botão: cada toque muda o valor, de 2 a 9;
  - o que fica entre `repita` e `fim` é o corpo;
  - escolher a linha do `repita` e tocar num bloco põe o bloco **dentro**, no começo do corpo; escolher o `fim` põe **depois**.
  - Um `repita` dentro de outro vale.
- **Rodar:**
  - o herói anda na grade com o mesmo ritmo do mundo (0,25 s por passo), e a linha que está rodando fica acesa;
  - durante a animação, o programa não muda; um toque em **Rodar** de novo pula para o fim.
- **Resultado:**
  - **certo:** ✓, explicação, Continuar (como nos outros desafios);
  - **errado:** o herói para onde o programa falhou, aparece o motivo em português ("O herói bateu numa árvore."), e a Dica do Gabriel fica disponível;
  - o programa **não é apagado**, para o aluno corrigir.
- **O texto dos blocos é pseudocódigo colorido** (Módulo 5c). O aluno já vê o programa como código, e essa é a ponte do concreto para o abstrato (ADR-019).

## 3. Decisões para você

**3.1 Como o herói vira** *(recomendo a)*
- **a) Relativo: `andar` + `virar à esquerda/direita`.** É o que o RF-25 e o roteiro listam. O herói já olha para um lado no mundo (Módulo 6), e o `se a frente está livre` do 8b depende disso. Os blocos de virar mostram uma seta curva.
- **b) Absoluto: setas ↑ ↓ ← → ("andar para cima").** É mais fácil no primeiro contato, mas não tem `virar` e complica o 8b.

**3.2 Desafios de exemplo agora** *(recomendo sim)*
Entram 2 desafios provisórios na Pedra do Selo, depois dos 5 atuais, para você testar no iPhone:
1. levar o herói até a bandeira (andar e virar);
2. pegar 2 chaves num corredor usando `repita`, com limite de blocos que não deixa resolver só com `andar`.

O conteúdo de verdade entra nos Módulos 11 e 12.

## 4. O desafio no conteúdo (JSON)
O tipo reservado `command_sequence`, nunca usado, passa a se chamar **`build_program`**.

```json
{
  "id": "lg.tutorial.caminho.001", "type": "build_program", "language": "logica",
  "prompt": "Pegue a chave e leve o herói até a bandeira.",
  "blocks": ["andar", "virar", "pegar", "repita"],
  "max_blocks": 6,
  "scenarios": [
    {"rows": ["#####", "#H.K#", "#.#.#", "#..G#", "#####"], "facing": "right"}
  ],
  "solution": [{"do": "andar"}, {"do": "andar"}, {"do": "pegar"}, {"do": "virar", "to": "direita"},
               {"do": "repita", "times": 2, "body": [{"do": "andar"}]}],
  "explanation": "...", "hints": ["..."]
}
```

- **Grade:** até 8×6, com uma letra por tile:
  - `#` árvore (parede), `.` grama, `H` herói (com `facing`), `K` chave, `G` bandeira;
  - outros tiles do mapa (pedras, cerca) ficam para depois.
- **Objetivo:** vem da própria grade.
  - Com `G`, o programa tem de **terminar** na bandeira.
  - Com `K`, tem de **pegar todas** as chaves.
- **`scenarios`:** um ou mais mapas, e o programa tem de passar em **todos**. No 8a quase sempre é um só; no 8b vários cenários impedem uma solução decorada.
- **`max_blocks`:** limite opcional, que força o uso do `repita`. Um `repita` com o corpo conta 1 + o corpo.
- **`solution`:** obrigatória. O verificador **roda** essa solução em todos os cenários e recusa o desafio se ela não funcionar ou se passar do limite de blocos. Assim nunca sai um desafio impossível.

## 5. Regras do simulador
- **Comandos:**
  - `andar`: um tile para a frente;
  - `virar` (esquerda ou direita): gira sem andar;
  - `pegar`: pega a chave do tile em que o herói está;
  - `repita N`: N de 2 a 9.
- **Erros que param o programa**, com o motivo:
  - bater numa árvore ou sair da grade (o herói esbarra e para);
  - `pegar` onde não há chave;
  - passar do **limite de 200 passos** (um `repita 9` dentro de outro `repita 9` dentro de outro…). Hoje é o que garante "laço infinito encerrado"; no 8b, o `enquanto` usa o mesmo limite.
- **Fim sem erro mas sem cumprir o objetivo:** "O programa acabou antes da bandeira." ou "Faltou pegar 1 chave."
- **Mais blocos que o permitido:** o aviso aparece ao tocar Rodar, e o programa não roda.
- **Resposta (para o validador e os vetores):** `{"program": [...]}` no mesmo formato da `solution`.

## 6. Como fica no código

| Arquivo | Mudança |
|---|---|
| `scripts/logic/program_sim.gd` (novo) | Lógica pura: roda um programa num cenário e devolve o resultado e a lista de passos (para a animação) |
| `scripts/logic/validators/program_validator.gd` (novo) | Certo = passa em todos os cenários e respeita `max_blocks` |
| `scripts/logic/pseudo_lang.gd` | `esquerda`, `direita`; texto de cada bloco |
| `scenes/challenges/widgets/program/` (novo) | Grade, programa, paleta, arrasto e animação |
| `scripts/autoload/challenge_service.gd` | `build_program` suportado |
| `scripts/logic/content_linter.gd` | Regras do tipo novo, solução que funciona; M5C-R1 (aspa simples e `\` no fim da linha valem também para as linhas do achar o bug) |
| `content/pt_BR/ui.json` | Rodar, Apagar, motivos de erro, "repita N vezes" |
| `content/pt_BR/regions/tutorial.json` | Os 2 desafios de exemplo (se aprovado em 3.2) |
| `tests/vectors/answers.json` | Programas certos e errados |
| `docs/CONTENT_GUIDE.md` | Como escrever um `build_program` |
| `project.godot` | Versão 0.8.0 |

## 7. Testes
**Unitários:**
- `test_program_sim`:
  - cada comando e cada erro (árvore, borda, pegar sem chave, limite de passos);
  - `repita` aninhado;
  - objetivo com bandeira, chaves e os dois;
  - vários cenários;
  - a lista de passos bate com o estado final.
- **Vetores:** programas certos e errados para cada desafio de exemplo. Incluem **duas soluções diferentes aceitas** (critério 3 do roteiro) e um programa que estoura o limite de passos (critério 2).
- `test_content_linter`:
  - grade torta;
  - sem herói ou com dois;
  - letra desconhecida;
  - solução que não chega;
  - solução acima de `max_blocks`;
  - bloco fora da paleta;
  - M5C-R1.

**Integração (`test_program_widget`):**
- tocar na paleta acrescenta o bloco; escolher uma linha e tocar insere depois dela; dentro do `repita`; Apagar;
- número do `repita`;
- arrastar da paleta e reordenar;
- Rodar anima e acende a linha; o certo conclui o desafio; o errado mostra o motivo e não apaga o programa;
- o limite de blocos avisa sem rodar;
- layout a 960×540 sem nada cortado;
- clique de verdade nos botões (lição do Módulo 7).

**Mutações:**
- sem limite de passos;
- `repita` rodando uma vez a menos;
- objetivo ignorando as chaves;
- esbarrar sem parar o programa;
- `max_blocks` não conferido.

**Aparelhos:** tablet e iPhone. Montar só com toques e montar arrastando, sem a página rolar nem dar zoom (critério 4 do roteiro), a 60 FPS durante a animação.

## 8. Critérios de aprovação
1. Testes verdes e mutações reprovando.
2. Vetores de programas certos e errados (critério 1 do roteiro).
3. Programa que não termina é encerrado com aviso (critério 2).
4. Duas soluções diferentes aceitas no mesmo desafio (critério 3).
5. Arrastar no iPhone sem a página rolar nem dar zoom (critério 4).
6. Todo desafio `build_program` tem solução verificada.
7. Botões com pelo menos 48 pt e 60 FPS no tablet e no iPhone.

## 9. Riscos
| Risco | Mitigação |
|---|---|
| Tela de 480×270 apertada para grade + programa + paleta | Grade de até 8×6, desenhada em escala para caber; programa com rolagem; paleta fixa embaixo, como o banco de fichas do 5b |
| Inserir no lugar certo (dentro ou fora do `repita`) confundir | Linha escolhida sempre destacada, mostrando onde o próximo bloco entra; `fim` visível |
| Animação longa entediar | Toque em Rodar de novo pula para o fim |
| Arrasto disputando com a rolagem do programa | Mesma regra do ordenar do 5b (segurar para arrastar), já testada |

## 10. Fora deste módulo
- `se/senão`, `enquanto`, variáveis e comparações: 8b.
- Procedimentos e listas: 8c.
- Portas, alavancas e outros objetos na grade: quando um Selo precisar.
- Blocos só com ícone (sem palavra) para o tutorial: avaliar no Módulo 12, com o enredo.
- Os 5 desafios atuais continuam até o currículo do Módulo 11 (ADR-019).
