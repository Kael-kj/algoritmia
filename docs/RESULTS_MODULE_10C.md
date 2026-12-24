# Resultados do Módulo 10c: desafios próprios por duelo

Pedido do usuário: "estão se repetindo os desafios, precisamos de um conjunto diferente de desafios para cada batalha". Plano: `docs/PLAN_MODULE_10C.md`, aprovado.

## 1. O que mudou

- **Errar repete o mesmo desafio.** O erro custa energia e mantém as dicas já vistas; só o acerto passa para o próximo. A explicação aparece só no acerto (M10C-01).
- **Cada duelo tem os seus desafios.** São 14 novos, `lg.tutorial.duelo_{lia,caio,iris}.NNN` (4, 5 e 5).
  - Lia: sequência e ordem.
  - Caio: ordem e "enquanto".
  - Íris: sequência, repita e um se/senão.
- **A revanche começa num ponto sorteado** (`DuelScreen.start_index`; os testes fixam 0).
- **Verificador** (`bad_duel`): recusa desafio de duelo que também esteja num terminal ou em dois duelos, e conjunto menor que `DuelRules.min_challenges` (acertos para vencer + 1).
  - Desafio de duelo não liga `done.` nem conta nas Conquistas.
  - `MAX_CHALLENGES` passou de 6 para 8.
- Versão 0.10.2.

## 2. Verificação

- **GUT:** 444/444. **Verificador:** 0 erros. **Build:** BUILD_GAME_OK.
- **Mutações:**
  - E1–E10 (regra e verificador) e F1–F2 (correções da auditoria): todas pegas.
  - K1, K2 e K4, do Auditor: pegas.
- **Tablet** (APK 0.10.2, avisado antes de instalar), a 60 FPS:
  - Caio na Rota 1: o erro custou 3 de energia e reabriu o mesmo desafio.
  - Revanches depois de fugir começaram em caio.005, caio.004, caio.001 e caio.005, sempre com a energia cheia.

## 3. Auditoria

- **1ª rodada: REPROVADO.**
  - **M10C-01 (MÉDIO):** a explicação no erro entregava a resposta da segunda tentativa. Corrigido: no erro, o duelo mostra só o golpe e o motivo. Com teste e mutação F1.
  - **M10C-02 (BAIXO):**
    - caio.001 passa a aceitar entrar antes de desamarrar (`alternatives`), com teste e mutação F2;
    - lia.002 passa a ser pegar(pa) → cavar → colocar → cobrir;
    - em lia.003, a resposta passa a ser "Chega a outro lugar".
  - **M10C-03 (BAIXO, informativo):** energia 29–30 só com dificuldade 1 pede 9 desafios, mais que o limite de 8. Documentado no CONTENT_GUIDE §6a.
- **Re-auditoria: APROVADO.** M10C-04 (BAIXO): faltavam vetores de resposta dos 14 desafios de duelo. Adicionados em `tests/vectors/answers.json` (29 vetores, inclusive a alternativa do caio.001); a mutação L2 do Auditor agora é pega por `test_choice_validator`.
