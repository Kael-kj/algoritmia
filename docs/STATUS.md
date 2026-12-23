# Estado do projeto

> Atualizado ao fim de cada sessão de trabalho.

## Sessão de 2026-12-22

### Concluído
- **Módulo 0 (ambiente):** APROVADO COM RESSALVAS (`docs/AUDIT_MODULE_0.md`). Critério 7 (Docker/Supabase local) adiado pelo ADR-013.
- **Módulo 1 (esqueleto + spike):** APROVADO COM RESSALVAS (`docs/AUDIT_MODULE_1.md`, `docs/RESULTS_MODULE_1.md`). FPS 59 no tablet e no iPhone; som e teclado OK nos dois. Tag `m-1` ainda bloqueada pela versão do iOS.
- **Módulo 2 (Mundo): APROVADO** na re-auditoria (`docs/AUDIT_MODULE_2.md`, `docs/RESULTS_MODULE_2.md`). Tag **`m-2`** em `74a8e11`.
- **Módulo 3 (NPCs, diálogo e flags): APROVADO COM RESSALVAS** (`docs/AUDIT_MODULE_3.md`, `docs/RESULTS_MODULE_3.md`). Tag **`m-3`**; CI 51162846140 e deploy 51163006626 verdes; site v0.3.0 publicado.
  - Conselheiro Gabriel na vila, botão "Falar", caixa de diálogo com retrato e texto progressivo;
  - falas em `content/pt_BR/dialogues/*.json` com variantes por flag; `GameState` com flags; porta da casa trancada até a conversa;
  - correções da auditoria: um toque = um avanço (M3-01), `MAX_TEXT` 180 (M3-03);
  - FPS: tablet 60, iPhone ~59 (mesma média do Módulo 2).
- **Conselheiro Gabriel (RF-14, ADR-015):** autorização confirmada (inclusive repositório público e histórico permanente); sprite `mentor.png`, fora da CC BY/MIT.

### Em andamento
Nada. Próximo: planejar o Módulo 4.

### Problemas conhecidos
- Docker/WSL2 adiado (ADR-013); rever antes do Módulo 8a. O usuário rodou DISM e `sfc /scannow` no Windows (arquivos corrompidos reparados).
- PWA no iPhone guarda a versão antiga até apagar os dados do site ou reinstalar o ícone → botão "Atualizar" no Módulo 13.
- adb: o servidor reinicia entre comandos → usar `adb wait-for-device`.
- Flags só em memória (save no módulo do SaveManager).
- Pendentes do Auditor: M3-02 (regra no linter do Módulo 4), `m-1` (versão do iOS), fixar actions por SHA e PRs do Dependabot (Módulo 13), package id antes do Módulo 14, fonte 11 px (Módulo 13).

### Próxima tarefa
1. Planejar o **Módulo 4 (ContentDB, esquema e linter de conteúdo)**, incluindo a regra M3-02, e pedir aprovação ao usuário.
2. Informar a versão do iOS para liberar a tag `m-1`.

### Testes executados nesta sessão
- GUT 61/61 local e no CI.
- APK no tablet: conversa com o Gabriel, porta destrancada, entrada na casa, um toque = um avanço, 60 FPS.
- Navegador do PC: Gabriel, botão Falar, caixa de diálogo, 2ª fala.
- iPhone (site v0.3.0): roteiro completo sem erros, FPS mantido (relato do usuário).

### Último commit
Ver `git log -1` (esta página entra no commit "docs: fecha o Módulo 3").
