# Resultados do Módulo 2 — Mundo

Data: 2026-12-22. Versão 0.2.0. Commits `ab80077` e seguintes.

## Critérios (ROADMAP, Módulo 2)

| # | Critério | Resultado | Evidência |
|---|---|---|---|
| 1 | Percorrer todo o perímetro sem atravessar parede | ✅ | Teste `test_perimetro_fechado_exceto_portas` (toda célula de borda é sólida, exceto as portas) nos mapas reais; no navegador, o herói empurrado contra as árvores para na colisão |
| 2 | Ida e volta pela porta preserva o ponto de entrada | ✅ | Teste `test_portas_levam_a_spawns_existentes`; tablet (log): `porta → house:entry` → `mapa house carregado, spawn entry em (88,120)` → `porta → village:house_door` → `spawn house_door em (232,88)`, ao lado da porta (14,4); também no navegador do PC |
| 3 | ≥ 30 FPS no Android e no iPhone | ✅ | Tablet Galaxy Tab A9+ (APK): 59–60 FPS na vila e na casa. iPhone (site publicado, v0.2.0, depois de limpar o cache do Safari): 59 FPS, sem erros, relato do usuário em 2026-12-22 |

## Testes automáticos
36/36 depois das correções da auditoria: joystick (7), movimento (8), mapas (16) e integração do mundo (5: ida e volta, porta ignorada na transição, destino inválido, parede na borda, início).

## Observações
- O ponto de chegada dentro da casa fica a 3 px da área da porta: um leve movimento para baixo sai de novo (padrão de RPG). A janela de tempo das portas foi removida e há paredes invisíveis em volta do mapa (M2-01).
- Depois das correções: duas idas e voltas seguidas no tablet, sem erros no log.
- adb: o servidor reinicia a cada comando da sessão e o aparelho aparece `unauthorized` por instantes → usar `adb wait-for-device` antes dos comandos.
- PWA: a versão nova só aparece depois de recarregar (service worker). O botão "Atualizar" está previsto no Módulo 13.
