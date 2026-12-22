# Estado do projeto

> Atualizado ao fim de cada sessão de trabalho.

## Sessão de 2026-12-22

### Concluído
- **Módulo 0 (ambiente):** APROVADO COM RESSALVAS (`docs/AUDIT_MODULE_0.md`). Critério 7 (Docker/Supabase local) adiado pelo ADR-013.
- **Módulo 1 (esqueleto + spike):** APROVADO COM RESSALVAS (`docs/AUDIT_MODULE_1.md`, `docs/RESULTS_MODULE_1.md`). FPS 59 no tablet e no iPhone; som e teclado OK nos dois. Tag `m-1` ainda bloqueada pela versão do iOS.
- **Módulo 2 (Mundo): APROVADO** na re-auditoria (`docs/AUDIT_MODULE_2.md`, `docs/RESULTS_MODULE_2.md`). Tag **`m-2`** em `74a8e11`; CI 51158437655 e deploy 51158575418 verdes; site publicado.
  - vila e casa em JSON, herói animado em 4 direções, porta com fade, paredes invisíveis na borda;
  - 36 testes (unitários + integração da cena do mundo);
  - FPS: tablet 59–60, iPhone 59.
- **Conselheiro Gabriel (RF-14, ADR-015):** autorização confirmada (inclusive repositório público e histórico permanente); sprite `mentor.png` gerado por `tools/art/make-character.ps1 -Preset mentor`, fora da CC BY/MIT.
- Licença: código MIT, conteúdo CC BY 4.0 (ADR-014). Áudio do iOS respeita o modo silencioso.

### Em andamento
Nada. Próximo: Módulo 3.

### Problemas conhecidos
- Docker/WSL2 adiado (ADR-013); rever antes do Módulo 8a.
- PWA no iPhone guarda a versão antiga até apagar os dados do site ou reinstalar o ícone → botão "Atualizar" no Módulo 13.
- adb: o servidor reinicia entre comandos e o tablet aparece `unauthorized` por instantes → usar `adb wait-for-device`.
- Pequenos pendentes do Auditor: `m-1` (versão do iOS), fixar actions por SHA e PRs do Dependabot (Módulo 13), package id antes do Módulo 14.

### Próxima tarefa
1. Planejar o **Módulo 3 (NPCs e diálogos)** com o Conselheiro Gabriel como primeiro NPC (caixa de diálogo, falas em JSON, tom do ADR-015) e pedir aprovação ao usuário.
2. Informar a versão do iOS para liberar a tag `m-1`.

### Testes executados nesta sessão
- GUT 36/36 local e no CI; falhas propositais (assert, push_error inesperado, erro de execução) reprovam o build (verificado pelo Auditor).
- APK no tablet: duas idas e voltas pela porta, log sem erros, 59–60 FPS.
- Navegador do PC: vila, casa, colisão e porta.
- iPhone (site publicado): 59 FPS, sem erros (relato do usuário).

### Último commit
Ver `git log -1` (esta página entra no commit "docs: estado da sessão").
