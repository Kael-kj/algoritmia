# Auditoria do Módulo 5c — Realce de sintaxe

> Auditor: Agente 3 (QA) · Data: 2026-12-23
>
> Escopo:
> - `git diff 7102129..cbb69d3` (commit `cbb69d3`; o plano entrou em `8c9cb07`);
> - `PLAN_MODULE_5C.md` (aprovado, com cor no Python e `#` no pseudocódigo);
> - `RESULTS_MODULE_5C.md`, com os desvios declarados.
>
> Método:
> - leitura integral de `syntax_tokenizer.gd`, `pseudo_lang.gd`, `syntax_theme.gd`, do realce em `challenge_widget.gd` e dos 3 widgets;
> - leitura de `_color_code` na tela, do novo `_balanced` do verificador, do `CONTENT_GUIDE` e dos testes;
> - GUT na cópia: **241/241**;
> - numa **cópia** no scratchpad (já apagada):
>   - fuzz de **16.000 códigos** (4.000 por linguagem) com um alfabeto hostil: aspas, `\`, `"""`, `'''`, `/*`, `*/`, `//`, `#`, `@`, `$`, prefixos, `\n`, `\t`, acentos e palavras-chave;
>   - **comparação com o `_balanced` antigo** (o de `7102129`) nos mesmos códigos;
>   - 18 casos difíceis escritos à mão;
>   - medida de desempenho com o código máximo;
>   - capturas com `shot_challenge` em 960×540: os 5 desafios do tutorial e os 3 limites;
>   - **12 mutações** contra o GUT inteiro.
>
> Somente leitura; só este arquivo foi criado. `git status` limpo, exceto por este relatório.

## Veredito

**APROVADO (com ressalvas).**

**O tokenizador está sólido:**
- a soma dos pedaços é o código em **16.000/16.000** casos hostis;
- todos os casos difíceis saem certos:
  - `"a\\"` fecha certo;
  - `@"a""b"` e `@"a"""` saem como um texto só;
  - `"""abc` dá erro na linha certa;
  - `f"…"`, `rb'…'` e `u"…"` são reconhecidos;
  - `1.5` é um número, `1..2` não;
  - `senãovalor` é nome; `se(x)` é palavra-chave; `print (x)` é comando;
  - `ação` é nome;
  - `'it''s'` sai como dois textos, como no Python.
- Desempenho com 12×60 caracteres: tokenizar + BBCode leva **0,3 ms (lógica) e 1 ms (Python)**; o `RichTextLabel` leva ~0,2 ms.

**A sobreposição funciona:**
- nas capturas, painel, lacunas, ordenar e achar o bug (com ✗/✓) ficam alinhados, sem "fantasma" do texto de baixo;
- o toque e o arrasto não mudaram (`MOUSE_FILTER_IGNORE`; os testes dos Módulos 5a e 5b passam sem mudança).

**Contraste AA:** o teste lê **27 fundos** do próprio jogo e reprova a volta do fundo marcado antigo (mutação K8). A cobertura de fundos está completa (ver a tabela de verificações).

**O verificador:** M4-B4 e M4-R4 estão resolvidos e os erros antigos continuam pegos, **com uma exceção** (M5C-01).

Não há CRÍTICO nem ALTO. Os achados:
- **M5C-01 (MÉDIO):** o verificador ficou permissivo com `\` + quebra de linha dentro de um texto de uma linha só. Isso contradiz o `CONTENT_GUIDE` e o critério "sem perder erro que antes era pego".
- **M5C-02 (BAIXO):** duas mutações de alinhamento e estado sobrevivem.
- Mais alguns BAIXOS.

**Publicar: liberado** depois do CI verde. O conteúdo atual não tem o caso do M5C-01.

**Tag `m-5c`: bloqueada** por:
1. M5C-01 (correção de 2 linhas + teste);
2. teste no iPhone (pendente e declarado);
3. CI verde.

## Critérios e pontos pedidos

| # | Ponto | Avaliação | Evidência / comentário |
|---|---|---|---|
| 1 | Tokenizador: soma, casos difíceis, desempenho | ✅ | Fuzz 16.000/16.000. Casos difíceis acima. ≤ 1 ms no código máximo. Mutações K1–K6 (escape, `""` do C#, prefixos, número com ponto, acento, palavra-chave dentro de nome) **reprovam** |
| 2 | Verificador: M4-B4/M4-R4 sem perder erro; permissividade | ⚠️ | Comparação com o `_balanced` antigo, casos em que ele dava erro e o novo aceita: lógica 351, Python 19, C# 39, Kotlin 19. Todos se explicam por mudanças **pedidas ou aprovadas**: `#` agora é comentário no pseudocódigo; `'` deixou de ser aspa no pseudocódigo; `"""`/`'''` no Python; `/* */` e `"""` no C# e no Kotlin; `@"…"` de várias linhas. **Exceção:** M5C-01. Texto de várias linhas em linguagem que não aceita: recusado (`"a\nb"` no Python dá `bad_code`). Comentário de bloco sem fechar: recusado. Linha solta do ordenar e do achar o bug: o comportamento não mudou (o ordenar confere o programa montado; o achar o bug não confere o equilíbrio, de propósito) |
| 3 | Sobreposição: alinhamento, toque, acessibilidade | ✅ visual · ⚠️ teste | Capturas em 960×540 sem desalinhamento. Teste do painel: mesmo tamanho, mesmo número de linhas, mesmo passo. Botão: deslocamento horizontal pelo ícone testado; alinhamento vertical e estado desativado sem teste (M5C-02). Acessibilidade: M5C-04 |
| 4 | Contraste AA em todos os fundos | ✅ | 27 fundos: painel; botão normal, hover, pressed e disabled; escolhido, certo e errado em normal, hover e pressed (o disabled marcado usa a mesma caixa); ordenar normal, escolhido e certo. A linha arrastada do ordenar é uma prévia **sem cor** (Label simples a 85%), então não entra no AA do realce (M5C-05) |
| 5 | Botões marcados mais escuros (0,55 → 0,7) | ✅ | Aumenta o contraste também do texto branco das opções de múltipla escolha (verde e vermelho a 30%). A mutação K8 (voltar a 0,55) reprova o teste de contraste. Coerente com as linhas certas do ordenar, que já usavam 0,7 |
| 6 | Testes que testam de fato | ✅ quase todo | 10 de 12 mutações minhas reprovam, mais as 7 do RESULTS. Sobrevivem K7 e K10 (M5C-02) |
| extra | Versão / cores no conteúdo | ✅ | `0.7.1`; C# e Kotlin sem cor (FUT); opções de "prever a saída" sem cor |

## Achados

### CRÍTICO
Nenhum.

### ALTO
Nenhum.

### MÉDIO

#### M5C-01 — Uma `\` no fim da linha deixa o texto de uma linha só continuar na linha seguinte
- **Onde:** `syntax_tokenizer.gd`, `_string_end`. Com `escapes`, a `\` pula o próximo caractere, **mesmo que seja `\n`**. Só depois vem a checagem `ch == "\n" and not multiline`.
- **Efeito:**
  - `mostrar("abc\` + quebra + `xyz")` em **lógica** e `Console.Write("a\` + quebra + `b")` em **C#** passam pelo verificador;
  - o `_balanced` antigo dava "aspas sem fechar" nos dois casos;
  - em Kotlin acontece o mesmo.
- **Por que importa:**
  - O `CONTENT_GUIDE` diz "aspas abertas e fechadas na mesma linha", fora os textos de várias linhas listados.
  - O critério do pedido é "sem perder nenhum erro que antes era pego".
  - No pseudocódigo, o simulador dos Módulos 8a–8c vai usar a mesma regra. Se a regra aceitar isso, a cor e o simulador vão concordar num formato que o guia proíbe.
  - No Python a continuação com `\` é válida. Mesmo assim, para o aluno iniciante, vale manter a regra do guia.
- **Correção:** em `_string_end`, `if escapes and ch == "\\":` só pula se o próximo caractere não for `\n` ou se a regra for de várias linhas. Por exemplo:
  ```gdscript
  if escapes and ch == "\\":
      if i + 1 < n and code[i + 1] == "\n" and not multiline:
          return -1
      i += 2
      continue
  ```
- **Teste:** acrescentar em `test_erros_antigos_continuam_pegos` o caso `mostrar("a\` + `\n` + `b")` em lógica, que deve dar `bad_code`.

### BAIXO

- **M5C-02 — Alinhamento do botão: duas mutações sobrevivem.**
  - (K7) Tirar `font_disabled_color` de `_hide_text`: o achar o bug desativa as linhas, e o texto de baixo reapareceria cinza sob a cor. Passa com 241/241.
  - (K10) Tirar `vertical_alignment = CENTER` do texto colorido do botão: a cor subiria para o topo do botão. Passa com 241/241.
  - O código está certo hoje; falta o teste. Sugestão:
    - no `test_marcar_botao_mantem_a_cor_por_cima`, conferir `font_disabled_color.a == 0` com o botão desativado;
    - conferir que o centro vertical do conteúdo do `RichTextLabel` coincide com o centro do botão (±1 px).
- **M5C-03 — O pseudocódigo aceita `'` solto.**
  - Como `'` deixou de ser aspa na lógica (o guia diz "texto entre aspas duplas"), `mostrar('oi')` passa no verificador. `oi` aparece como nome, e as aspas simples como pontuação.
  - Antes, `'(' ` era tratado como texto. Agora conta como parêntese, o que é mais rígido e está certo.
  - Sugestão: o verificador recusar `'` fora de texto e de comentário no pseudocódigo, para o simulador do 8a não ter de decidir isso.
- **M5C-04 — Acessibilidade do texto transparente.**
  - O texto de baixo continua sendo o nome acessível do controle, e o `RichTextLabel` por cima repete o mesmo texto.
  - Com leitor de tela (o Godot 4.8 já expõe a árvore ao AccessKit), o código pode ser lido duas vezes.
  - O tamanho da fonte do texto colorido é copiado uma vez, na criação. Quando o "texto grande" do Módulo 15 chegar, ele precisa ser recolorido junto.
  - Nada disso é visível hoje. Fica registrado para o Módulo 15.
- **M5C-05 (informativo) — A prévia do arrasto do ordenar fica sem cor.**
  - O `begin_drag` cria um `Label` simples, com a cor do tema, a 85% de opacidade.
  - Durante o arrasto a linha perde a cor. Não é problema de contraste do realce, mas é uma pequena incoerência visual.
  - Poderia usar `code_label(..., syntax_tokens(...))`.

## Verificações específicas pedidas

| Tema | Resultado |
|---|---|
| Soma dos pedaços = código | ✅ 16.000 casos hostis, 0 diferenças (o teste do RESULTS faz 300×4 com outro alfabeto) |
| Escapes | ✅ `"a\\"`, `"a\" b"`. Ressalva: M5C-01 |
| `@""` com `""` dentro | ✅ `@"a""b"` e `@"a"""` saem como um texto |
| `"""` sem fechar | ✅ `unclosed_string`, com a linha de início |
| Prefixos f/r/b | ✅ `f"{x}"`, `rb'y'`, `u"z"`; prefixo só no começo de palavra |
| Número com ponto | ✅ `1.5` sim; `1..2`, `x.5` não |
| Palavra-chave dentro de nome | ✅ `senãovalor` é nome (K6 reprova) |
| Nomes com acento | ✅ `ação`, `posição` (K5 reprova) |
| Desempenho | ✅ ≤ 1 ms + 0,2 ms com o código máximo |
| Verificador sem perder erro | ⚠️ M5C-01. O resto das diferenças é intencional (tabela de critérios) |
| Cor alinhada: painel, lacunas, ordenar, botão com e sem ícone | ✅ capturas; testes do painel e do deslocamento horizontal. Vertical e desativado: M5C-02 |
| Toque e arrasto | ✅ `IGNORE` em todo texto colorido (mutação 5 do RESULTS reprova 2 testes); os testes de gesto do 5b passam |
| Contraste AA em todos os fundos | ✅ 27 fundos, inclusive hover, pressed e os estados do mark |
| Fundo marcado 0,7 | ✅ K8 reprova |
| `[` não vira marcação | ✅ `[lb]`; teste com `[b]` e `[i]` no texto e no comentário |

## Mutações (auditoria)

| # | Mutação | Resultado |
|---|---|---|
| K1 | Sem escape com `\` | reprova (`test_python_escape_e_numero`) |
| K2 | `@"…"` sem `""` | reprova (`test_csharp`) |
| K3 | Python sem prefixos | reprova (`test_python`) |
| K4 | Número sem ponto | reprova |
| K5 | Nome só com ASCII | reprova (3 testes) |
| K6 | Palavra-chave cortando nome | reprova (3 testes) |
| K7 | Texto de baixo aparece no botão desativado | **sobrevive** (M5C-02) |
| K8 | Fundo marcado antigo (0,55) | reprova (contraste) |
| K9 | Sem `line_separation` | reprova (`test_painel_cabe_no_mesmo_lugar`) |
| K10 | Cor do botão sem centralizar na vertical | **sobrevive** (M5C-02) |
| K11 | Comentário de bloco sem fechar aceito | reprova (2 testes) |
| K12 | Quebra de linha em texto de uma linha aceita | reprova (2 testes) |

## O que bloqueia o quê

| Pendência | Bloqueia publicar? | Bloqueia a tag `m-5c`? |
|---|---|---|
| M5C-01 `\` + quebra em texto de uma linha | Não (o conteúdo atual não tem) | **Sim** (2 linhas + 1 teste) |
| Teste no iPhone | Não (é feito no site publicado) | **Sim** (usuário) |
| CI verde depois do push | **Sim** | **Sim** |
| M5C-02 a M5C-05 | Não | Não (M5C-02/03 recomendados junto com o M5C-01) |

## Re-auditoria (2026-12-23)

> Escopo: `git diff cbb69d3..21f4e36`.
>
> Método:
> - leitura das correções e dos testes novos;
> - GUT numa cópia no scratchpad (já apagada): **242/242**;
> - 5 mutações: desfazer cada correção, aplicar o M5C-01 também às regras de várias linhas, e repetir as minhas K7 e K10;
> - 1 experimento com o verificador.
>
> Somente leitura; só esta seção foi acrescentada.

| Achado | Situação | Evidência |
|---|---|---|
| M5C-01 | ✅ | Ver o detalhamento abaixo da tabela |
| M5C-02 | ✅ | `test_botao_desativado_e_cor_centralizada`: as 6 cores de fonte ficam com alpha 0 nos 4 estados do mark com o botão desativado, e a cor fica centralizada. **K7 e K10 reprovam** |
| M5C-03 | ✅ (com ressalva) | Ver o detalhamento abaixo da tabela |
| M5C-04 | Adiado para o Módulo 15 (declarado) | — |
| M5C-05 | Aceito (declarado) | — |

**Detalhamento do M5C-01:**
- Uma `\` seguida de `\n` numa regra de uma linha agora devolve -1.
- O teste cobre as 4 linguagens.
- O `"""` com `\` no fim da linha continua aceito.
- As duas mutações reprovam:
  - desfazer a correção;
  - aplicar a regra também aos textos de várias linhas.

**Detalhamento do M5C-03:**
- Desfazer a correção reprova `test_erros_antigos_continuam_pegos`.
- `mostrar("d'água")` continua aceito.
- **Ressalva:** a checagem mora em `_balanced`, que só roda no código das escolhas, das lacunas e do programa do ordenar.
  - Experimento: uma linha `mostrar('oi')` num **achar o bug** de lógica passa sem erro (`errors = []`).
  - O mesmo vale para os consertos.

### Observação (BAIXO, sem bloquear)
- **M5C-R1 — O `'` solto do pseudocódigo escapa no achar o bug.**
  - O `find_bug` não confere o equilíbrio, de propósito: o erro pode ser um parêntese faltando. Mas a regra das aspas é outra coisa.
  - Sugestão: separar a checagem do `'` (e da `\` no fim da linha) em uma função chamada por `_code` para toda linha de lógica, inclusive as do achar o bug e os consertos.
  - Nenhum conteúdo atual tem esse caso.

### Veredito final
**APROVADO.**
- Os achados que bloqueavam estão corrigidos, com testes que reprovam as mutações.
- **Publicar: liberado.** A autorização do usuário foi repassada pelo coordenador; o CI precisa ficar verde depois do push.

### Status

| Pendência | Bloqueia a tag `m-5c`? |
|---|---|
| Teste no iPhone | **Sim** (usuário, depois de publicar) |
| CI verde depois do push | **Sim** |
| M5C-01 a M5C-03 | Não (resolvidos) |
| M5C-R1, M5C-04, M5C-05 | Não |
