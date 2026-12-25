# Resultados do Módulo 11: currículo e verificador

Plano: `docs/PLAN_MODULE_11.md`, aprovado pelo usuário, inclusive a decisão de deixar o conteúdo atual (a vitrine) fora da ordem da jornada até o Módulo 12.

## 1. O que mudou

- **`content/pt_BR/curriculum.json`:**
  - os 8 Selos do ADR-019, com conceitos, blocos, condições, palavras-chave e tamanho máximo;
  - uma ordem da jornada de exemplo, com 10 desafios reais nos Selos 1 e 2.
- **`CurriculumData` (puro):** lê o formato, tira os conceitos do que o desafio usa (blocos, condições, palavras-chave do código, fichas da resposta e opção certa que é código) e aplica as regras na ordem:
  - pré-requisito;
  - uma ideia nova por desafio;
  - tamanho por Selo;
  - queda de dificuldade dentro do Selo;
  - guardião;
  - só lógica.
- **Verificador:** código novo `bad_curriculum`, com a fixture `invalid/bad_curriculum.json`.
- **Guia pedagógico** no CONTENT_GUIDE §6d.
- A tela do jogo não mudou. Versão 0.11.0.

## 2. Verificação

- **GUT:** 459/459. **Verificador:** 0 erros. **Build:** BUILD_GAME_OK.
- **Mutações:**
  - C1–C12 (regras) e D1–D7 (correções da auditoria): todas pegas;
  - N1, N3 e N4, do Auditor: pegas;
  - N2: era o M11-02, agora pega pela D4.
- **Tablet** (APK 0.11.0, avisado antes de instalar): abre o save e roda a 60 FPS, como antes.

## 3. Auditoria

- **1ª rodada: REPROVADO.**
  - **M11-01 (MÉDIO):** a derivação de conceitos deixava passar três casos, todos corrigidos e testados:
    - as fichas do completar, que agora entram no código pela resposta;
    - a opção certa da escolha quando é código;
    - "não", "verdadeiro" e "falso", que agora são do Selo 3. Toda palavra-chave precisa de Selo, menos `fim`.
  - **M11-02 (BAIXO):** os consertos do achar o bug não tinham teste. Agora têm.
  - **M11-03 (BAIXO):** a queda de dificuldade agora conta só dentro do Selo, então um Selo novo pode recomeçar no 1.
  - **M11-04 (informativo, para o Módulo 12):**
    - `duelo_caio.003` fala de "enquanto", mas declara repetição e condição;
    - `duelo_iris.003` a `005` usam repita e se no guardião do Selo 1.

    Os dois ficam fora da ordem; o Capítulo 1 precisa trocá-los.
- **Re-auditoria: APROVADO**, sem achados novos.
