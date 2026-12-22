# Resultados do Módulo 2 — Mundo

Data: 2026-12-22. Versão 0.2.0. Commits `ab80077` e seguintes.

## Critérios (ROADMAP, Módulo 2)

| # | Critério | Resultado | Evidência |
|---|---|---|---|
| 1 | Percorrer todo o perímetro sem atravessar parede | ✅ | Teste `test_perimetro_fechado_exceto_portas` (toda célula de borda é sólida, exceto as portas) nos mapas reais; no navegador, o herói empurrado contra as árvores para na colisão |
| 2 | Ida e volta pela porta preserva o ponto de entrada | ✅ | Teste `test_portas_levam_a_spawns_existentes`; tablet (log): `porta → house:entry` → `mapa house carregado, spawn entry em (88,120)` → `porta → village:house_door` → `spawn house_door em (232,88)`, ao lado da porta (14,4); também no navegador do PC |
| 3 | ≥ 30 FPS no Android e no iPhone | Android ✅ · iPhone ⏳ | Tablet Galaxy Tab A9+ (APK): 59–60 FPS na vila e na casa. iPhone: aguardando o usuário (o Safari ainda mostrava a versão em cache) |

## Testes automáticos
26/26: joystick (7), movimento/direção/câmera (8), mapas (11, incluindo validação, perímetro, portas e alcance a pé por BFS).

## Observações
- O ponto de chegada dentro da casa fica a 4 px da área da porta: um leve movimento para baixo sai de novo. É o padrão de RPG, mas fica anotado.
- adb: o servidor reinicia a cada comando da sessão e o aparelho aparece `unauthorized` por instantes → usar `adb wait-for-device` antes dos comandos.
- PWA: a versão nova só aparece depois de recarregar (service worker). O botão "Atualizar" está previsto no Módulo 13.
