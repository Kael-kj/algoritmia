extends Node
## Sinais globais do jogo. Quem emite não precisa conhecer quem escuta.

## O jogador entrou numa porta que leva a [param map_id], no ponto [param spawn].
signal door_entered(map_id: String, spawn: String)
## Um mapa terminou de carregar (depois do fade).
signal map_loaded(map_id: String)
