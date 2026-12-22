# Resultados do Módulo 1 — Esqueleto + spike de plataformas

Datas: 2026-12-22. Build: `game/` (Godot 4.8.stable), site https://kael-kj.github.io/algoritmia/.

## Critérios (ROADMAP, Módulo 1)

| # | Critério | Resultado | Evidência |
|---|---|---|---|
| 1 | ≥ 30 FPS em Android e iPhone | ✅ Android · ✅ iPhone (relato) | Tablet Galaxy Tab A9+ (APK): 58–59 FPS, mínimo de 10 s = 58 (capturas via adb). iPhone: o usuário relatou que "funcionou certinho"; **valor numérico não registrado** |
| 2 | Áudio toca no iOS após o toque | ✅ (após correção) | 1º teste: sem som. Correção `fac822f` (`navigator.audioSession='playback'` + desbloqueio dentro do toque). 2º teste: "Tocar som" (Godot) e "Bip (navegador)" funcionando |
| 3 | Teclado virtual no iOS ou fallback | ✅ | Relato do usuário no iPhone ("o restante funcionou certinho") |
| 4 | Tamanho do download e versão do iOS | Parcial | Web: 32,7 MB sem compressão / ~9,7 MB transferidos com gzip pelo Pages. **Versão do iOS não registrada** (aparece na linha de user agent do spike) |
| 5 | 1 teste GUT trivial passa no CI | ✅ | GUT 9.7.1 no Godot 4.8: 7/7 local e no GitHub Actions (`ci.yml`); falha proposital → exit 1 |

## Android (tablet)
- APK debug instala via `adb install -r` e abre (critério M0 reconfirmado).
- Joystick, colisão com árvores e pedras, e limites da câmera: OK.
- Som e teclado virtual no APK: **não confirmados** (o adb perdeu a autorização antes do teste automatizado; falta o relato do usuário).

## Achados durante o módulo
- O Godot 4.8 tem classe nativa `VirtualJoystick` → a nossa virou `TouchJoystick`.
- O Godot exporta com exit 0 mesmo com script quebrado → `build-game.ps1` e `ci-godot.sh` checam a saída e a sintaxe de todo `.gd`.
- O tile (4,0) do Tiny Town tem o miolo da cor da grama → usamos (4,2) e (3,2).
- O service worker do PWA serve a versão antiga até a página ser recarregada → tratar no Módulo 13 (botão Atualizar / `version.json`).
- O iOS bloqueia o áudio da Web se o desbloqueio não acontecer dentro do evento de toque, e, por padrão, respeita a chave de silencioso. Correção em `html/head_include` (`export_presets.cfg`): desbloqueio dentro do toque + `audioSession=playback`. **Não se sabe qual das duas resolveu** (a 1ª falha pode ter sido só a chave de silencioso); por decisão do usuário (ADR-014) o modo passou a `ambient`: respeita a chave de silencioso.

## ADR-001 (critério de reversão)
O spike **não falhou** no Safari iOS (sem tela preta, sem travamento, áudio resolvido). Godot 4.8 mantido.
