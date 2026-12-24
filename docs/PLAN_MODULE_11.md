# Plano do Módulo 11: currículo e verificador

O roteiro pede uma matriz de conceitos na ordem da jornada, quatro regras novas no verificador (ADR-019) e um guia pedagógico. É a base para os Capítulos (Módulos 12–14): escrever ~25 desafios por capítulo sem pular etapas.

## 1. Diagnóstico (AGENTE 1)

- Hoje cada desafio declara `concepts` à mão. Nada confere se o desafio usa só o que já foi ensinado nem a ordem em que o aluno encontra os desafios.
- **O conteúdo atual não segue a ordem do ADR-019** (Sequência, Repetição, Condição, Variáveis, Repetir enquanto, Lógica combinada, Procedimentos, Listas):
  - a casa tem terminais com `enquanto`, `atribuir`, procedimentos e listas;
  - a guardiã do Selo 1 (Sequência) usa `repita` e `se`.

  Isso é de propósito: os terminais foram a vitrine dos Módulos 8a–8c, para testar as telas. O Capítulo 1 (Módulo 12) refaz a Vila com os Selos 1 e 2.
- Os `concepts` declarados podem mentir. Um desafio com bloco `se` que declara só `sequencia` passa hoje.

## 2. Proposta

1. **Arquivo `content/pt_BR/curriculum.json`** com a matriz:
   - para cada um dos 8 Selos: os conceitos que ele apresenta, os blocos que libera e o tamanho máximo de código;
   - a **ordem da jornada**: a lista, em ordem, dos desafios que o aluno encontra (terminais e duelos), cada um com o seu Selo.
2. **Conceitos tirados do próprio desafio**, além dos declarados. No montar o programa, cada bloco e sensor vira um conceito:
   - `repita` → repetição;
   - `se` → condição;
   - `atribuir` → variáveis;
   - `enquanto` → repetir enquanto;
   - `e`/`ou`/`não` na condição → lógica combinada;
   - `definir`/`chamar` → procedimentos;
   - `para_cada` → listas.

   Assim o conceito não pode ser escondido.
3. **Quatro regras novas no verificador** (código novo `bad_curriculum`), para todo desafio da ordem da jornada:
   - **Pré-requisito:** nenhum conceito (declarado ou tirado dos blocos) de um Selo depois do Selo do desafio.
   - **Uma ideia nova por desafio:** no máximo 1 conceito que nenhum desafio anterior da ordem usou.
   - **Tamanho por Selo:** a solução (blocos, ou linhas nos tipos de código) não passa do limite do Selo.
   - **Queda de dificuldade:** entre dois desafios seguidos, a dificuldade não cai mais de 1 (3 → 1 reprova).
   - Também: duelo de guardião do Selo n só com desafios até o Selo n, e todo desafio da ordem existe e aparece uma vez só.
4. **O conteúdo atual fica fora da ordem da jornada** (minha recomendação). Os terminais e duelos de hoje continuam funcionando, mas o verificador só aplica as regras novas ao que estiver em `journey_order`, que começa vazia ou com um exemplo. O Módulo 12 escreve o Capítulo 1 já dentro da ordem e substitui a vitrine.
   - Alternativa: reorganizar já o conteúdo atual. Não recomendo, porque o Módulo 12 refaz tudo isso e o trabalho seria jogado fora.
5. **Guia pedagógico** no CONTENT_GUIDE: ver → praticar → criar em cada Selo, uma ideia nova por vez, do concreto ao abstrato, como escrever explicação e dica, e tabela de limites por Selo.

### Limites iniciais por Selo (ajustáveis no JSON)

| Selo | Apresenta | Blocos liberados | Solução até |
|---|---|---|---|
| 1 Sequência | sequência, algoritmo | andar, virar, pegar | 8 blocos |
| 2 Repetição | repetição | + repita | 8 |
| 3 Condição | condição | + se | 10 |
| 4 Variáveis | variáveis, operador | + atribuir | 10 |
| 5 Repetir enquanto | repetir enquanto | + enquanto | 12 |
| 6 Lógica combinada | e, ou, não | condições compostas | 12 |
| 7 Procedimentos | procedimento | + definir, chamar | 14 |
| 8 Listas | lista | + para_cada, entregar | 16 |

## 3. Arquivos

- **Novo:**
  - `scripts/logic/curriculum_data.gd` (puro: lê e confere o curriculum.json e tira os conceitos dos blocos);
  - `content/pt_BR/curriculum.json`.
- `content_linter.gd`: `_check_curriculum` com as 4 regras, o código `bad_curriculum` e a leitura em `load_project`.
- Testes:
  - `tests/unit/test_curriculum_data.gd`: um exemplo inválido por regra, mais o caso bom;
  - `tests/fixtures/content/invalid/bad_curriculum.json`.
- Docs: CONTENT_GUIDE (guia pedagógico e formato), ARCHITECTURE, TESTING, ADR-019 (a regra virou verificador) e STATUS.

## 4. Verificação

- Testes:
  - um exemplo inválido por regra nova (critério do roteiro);
  - conceitos tirados dos blocos, inclusive aninhados;
  - a ordem de exemplo passa;
  - o conteúdo atual continua com 0 erros.
- Mutações em cada regra, com o vigia de memória e um Godot por vez.
- Auditor → correções → re-auditoria.
- Este módulo não muda nada na tela do jogo, então o tablet só confirma que abre e roda como antes. Publicação (0.11.0) só com o seu "pode publicar"; tag `m-11` depois do iPhone.

## 5. Fora deste módulo

- Escrever os desafios do Capítulo 1 e substituir a vitrine da casa (Módulo 12).
- O aviso de layout no pior caso (M8B-05), que fica para os Módulos 12–13, quando houver texto novo em quantidade.
