# Estado do projeto

> Atualizado ao fim de cada sessão de trabalho.

## Sessão de 2026-12-22

### Concluído
- **Módulo 0 (ambiente):** APROVADO COM RESSALVAS pelo Auditor (`docs/AUDIT_MODULE_0.md`). Critério 7 (Docker/Supabase local) adiado pelo ADR-013.
- **Módulo 1 (esqueleto + spike), parte técnica:**
  - projeto `game/` (Godot 4.8), cena de boot e spike (tilemap Kenney, joystick de toque, campo de texto + fallback `JavaScriptBridge`, som, FPS);
  - GUT 9.7.1 funciona no Godot 4.8 (7/7 local e no CI);
  - `tools/build-game.ps1` (importa, checa sintaxe, testa, exporta; reprova se houver erro);
  - CI (`ci.yml`) e deploy (`deploy-web.yml`) verdes no GitHub;
  - repositório público https://github.com/Kael-kj/algoritmia e jogo em https://kael-kj.github.io/algoritmia/.
- Nome **Algoritmia**; contato público `suportealgoritmia@gmail.com`; commits com e-mail noreply.

### Em andamento: Módulo 1, testes nos aparelhos
| Critério | Situação |
|---|---|
| 1. ≥ 30 FPS em Android e iPhone | Android (APK, Galaxy Tab A9+): **59 FPS** (mín. 58). iPhone: **pendente** |
| 2. Áudio no iOS após o toque | **pendente** (iPhone). Android: pendente confirmação do usuário |
| 3. Teclado virtual no iOS ou fallback | **pendente** (iPhone). Android: pendente confirmação do usuário |
| 4. Tamanho do download e versão do iOS | Web: 32,7 MB sem compressão / **~9,7 MB gzip** (debug local e release no Pages). iOS: **pendente** |
| 5. GUT no CI | ✅ |

Roteiro do teste no iPhone: TESTING §4.2 (Safari em aba e instalado na tela de início, incluindo modo avião).

### Problemas conhecidos
- Docker/WSL2: o Windows adia a instalação dos recursos de virtualização (ADR-013); 5.074 corrupções no armazenamento de componentes (DISM RestoreHealth recomendado).
- Painel do navegador embutido não registra o service worker do PWA; confirmar no iPhone/Chrome Android.
- adb perde a autorização do tablet de vez em quando (aceitar "Permitir depuração USB" de novo).

### Próxima tarefa
1. Usuário testa no iPhone e no tablet (som e teclado) e envia os resultados.
2. Registrar os resultados e rodar a auditoria do Módulo 1.
3. Começar o Módulo 2 (Mundo).

### Testes executados nesta sessão
- GUT 7/7 (local e CI); teste de falha proposital (exit 1); checagem de sintaxe pega script quebrado.
- APK instalado e jogado no tablet (FPS, movimento, colisão, câmera).
- Export Web local (console limpo) e publicado no Pages (abre, WebGL 2, single-threaded).
- `serve-web.ps1`: path traversal, caracteres inválidos e acesso pela rede bloqueados.

### Último commit
Ver `git log -1` (esta página entra no commit "docs: estado da sessão").
