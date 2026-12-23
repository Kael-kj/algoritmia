# Plano do Módulo 5c — Realce de sintaxe

> Agente 1 (Arquiteto), 2026-12-23. Base: ROADMAP (Módulo 5c e nota da Revisão 3), RF-26 e pendências M4-B4 e M4-R4 do Auditor.

## 1. Objetivo
O código dos desafios ganha cores. Palavras-chave, comandos, textos entre aspas, números e comentários ficam cada um com uma cor, como num editor de verdade. Isso ajuda o aluno a enxergar a estrutura do programa, porque o bloco do `repita` e o texto do `mostrar` passam a se distinguir de longe.

O mesmo leitor de código (o **tokenizador**) passa a ser usado pelo **verificador de conteúdo**. Com isso, o verificador deixa de recusar código válido com comentário `/* */` ou texto de várias linhas (M4-B4 e M4-R4).

## 2. Onde aparece a cor
Nos quatro lugares em que hoje aparece código:

| Lugar | Hoje | Depois |
|---|---|---|
| Painel de código da tela de desafio | `Label` com uma cor só | `RichTextLabel` com cores |
| Completar lacunas (linhas em volta das lacunas) | `Label` por pedaço | Pedaços coloridos; a lacuna continua igual |
| Ordenar linhas | `Label` por linha | Linha colorida |
| Achar o bug (cada linha é um botão) | Texto do botão | Texto colorido dentro do botão; o estado do botão (certo, errado, escolhido) continua na borda e no ícone |

As **opções** de "prever a saída" não ganham cor: são o que o programa mostra na tela, não código.

## 3. Linguagens
O tokenizador é **genérico**, guiado por uma tabela por linguagem: palavras-chave, comandos, marcador de comentário e tipos de aspas.

| Linguagem | No jogo | Testes |
|---|---|---|
| **Pseudocódigo pt-BR** (`logica`) | **Sim**: é a linguagem da jornada | Fixtures |
| **Python** | **Sim (recomendado)**: o tutorial atual ainda tem 2 desafios de Python até o currículo do Módulo 11 | Fixtures |
| C# e Kotlin | Não (FUT) | Só fixtures, como manda o ROADMAP |

**Decisão para você:** recomendo ligar a cor do Python já agora. Não custa nada além das fixtures, que o ROADMAP já pede, e os 2 desafios de Python do tutorial ficam coerentes com os de lógica. Se preferir seguir a Revisão 3 à risca (só pseudocódigo na 1.0), basta não ligar; o código fica igual.

### Pseudocódigo pt-BR
O conjunto de palavras fica num lugar só, `scripts/logic/pseudo_lang.gd`. Os Módulos 8a a 8c vão usar a mesma lista para montar e rodar os programas. Assim, a cor e o simulador nunca divergem.

- **Palavras-chave (primeira lista; os Módulos 8a–8c completam):** `se`, `senão`, `então`, `repita`, `vezes`, `enquanto`, `faça`, `fim`, `e`, `ou`, `não`, `verdadeiro`, `falso`, `procedimento`, `retorne`, `para`, `cada`, `em`.
- **Comandos:** qualquer nome seguido de `(`, como `pegar(chave)`, e os comandos do herói sem parênteses: `andar`, `virar`, `pegar`, `abrir`, `falar`, `mostrar`.
- **Comentário: `#`.** É o mesmo marcador do Python, que vem depois da 1.0, então o aluno não precisa reaprender. A alternativa seria `//`, usado no Portugol/VisuAlg.
- **Texto:** entre aspas duplas `"..."`.
- **Nomes com acento** (`senão`, `posição`) são aceitos.

## 4. Cores
Fundo escuro, como o painel atual. A cor é um **reforço**: nada no desafio depende só dela. Pessoas com daltonismo e quem prefere ler sem cor continuam com tudo de que precisam.

| Tipo | Cor proposta | Exemplo |
|---|---|---|
| Palavra-chave | laranja `#F2A65A` | `repita`, `se`, `def` |
| Comando / função | azul claro `#7AC7FF` | `andar`, `print` |
| Texto entre aspas | verde `#A8D977` | `"Olá"` |
| Número | lilás `#D7A6FF` | `3` |
| Comentário | cinza `#9A93A8` | `# volta` |
| Resto (nomes, operadores) | creme atual `#E6E1D6` | `vidas`, `+` |

- **Contraste AA (≥ 4,5:1)** de cada cor contra **cada fundo** em que o código aparece: o painel, o botão nos estados normal, escolhido, certo e errado, e as fichas. Um teste lê os fundos do próprio jogo e mede o contraste; se alguma cor não passar, ela é ajustada.
- **Sem negrito:** a fonte JetBrains Mono tem só o peso regular no jogo, e um segundo arquivo de fonte aumentaria o download.

## 5. Verificador de conteúdo (M4-B4 e M4-R4)
A conferência de parênteses e aspas (`_balanced`) passa a usar o tokenizador, que já entende:
- comentário de bloco `/* ... */` (C# e Kotlin);
- texto de várias linhas: `"""`/`'''` do Python (docstring), `"""` do Kotlin, `@"..."` do C#.

Parênteses dentro de texto ou comentário deixam de contar. Continuam sendo **erro**: texto sem fechar, comentário de bloco sem fechar e `(`, `[` ou `{` sem par.

## 6. Como fica no código

| Arquivo | Mudança |
|---|---|
| `scripts/logic/syntax_tokenizer.gd` (novo) | `tokenize(code, language) -> {tokens, error}`; lógica pura; a soma dos pedaços é sempre o código original |
| `scripts/logic/pseudo_lang.gd` (novo) | Palavras-chave e comandos do pseudocódigo |
| `scripts/logic/syntax_theme.gd` (novo) | Cor por tipo; `to_bbcode(tokens)`, que escapa `[` para o texto não virar marcação |
| `scenes/challenges/...` | Painel, lacunas, ordenar e achar o bug usam o texto colorido |
| `scripts/logic/content_linter.gd` | `_balanced` usa o tokenizador |
| `docs/CONTENT_GUIDE.md` | Sintaxe do pseudocódigo; aspas e comentários aceitos |
| `project.godot` | Versão 0.7.1 |

## 7. Testes
**Unitários:**
- `test_syntax_tokenizer`:
  - uma fixture por linguagem, com o código e os tipos esperados de cada pedaço (pseudocódigo, Python, C# e Kotlin);
  - a soma dos pedaços é igual ao código para **todo** o código do conteúdo real e das fixtures;
  - texto ou comentário sem fechar dá erro; parênteses dentro de texto e comentário não contam;
  - nomes com acento.
- `test_syntax_theme`: contraste ≥ 4,5:1 de cada cor contra cada fundo (lidos do jogo); `[` escapado (lista do Python, `[__]`).
- `test_content_linter`: os casos do M4-B4 e do M4-R4 passam; os erros antigos (aspas e parênteses sem par) continuam pegos.

**Integração:** o painel, as lacunas, o ordenar e o achar o bug mostram as cores. Os testes de layout existentes (960×540) continuam passando: o texto colorido não pode mudar tamanho nem quebra de linha.

**Mutações:**
- não escapar `[`;
- comentário tratado como código;
- o verificador contando parênteses dentro de texto;
- uma cor abaixo de AA.

**Aparelhos:** tablet e iPhone. As cores são legíveis, os botões do achar o bug respondem igual e o jogo roda a 60 FPS.

## 8. Critérios de aprovação
1. Testes verdes e mutações reprovando.
2. Fixtures das 4 linguagens passando (ROADMAP).
3. Contraste AA de toda cor contra todo fundo em que aparece (ROADMAP).
4. M4-B4 e M4-R4 resolvidos sem perder os erros que o verificador já pegava.
5. Layout dos desafios igual ao de antes: mesmos tamanhos e nada cortado.
6. 60 FPS no tablet e no iPhone.

## 9. Riscos
| Risco | Mitigação |
|---|---|
| `RichTextLabel` mede o texto diferente de `Label` e muda o layout | Testes de layout existentes + comparação de tamanho no teste novo |
| Código com `[` (listas do Python) vira marcação | Escape no `to_bbcode` + teste + mutação |
| Botão com texto colorido (achar o bug) perde o toque | O texto fica num filho que ignora o mouse; teste de clique de verdade (como no Módulo 7) |
| Palavras do pseudocódigo mudarem no 8a | Uma lista só (`pseudo_lang.gd`), usada pela cor e pelo simulador |

## 10. Fora deste módulo
- Temas de cor escolhidos pelo jogador e alto contraste: Módulo 15 (Opções).
- Cor nas opções de "prever a saída".
- Conteúdo novo em pseudocódigo: Módulos 8a e 11.
- Brechas M4-R3 e M4-R5 do `text_in_code`: continuam como limites conhecidos.
