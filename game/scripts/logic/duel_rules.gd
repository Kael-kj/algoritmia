class_name DuelRules
extends RefCounted
## Regra pura de um duelo de lógica (Módulo 9, ADR-020): energia do herói e do
## rival, a vez de cada ação e o fim. Não sabe de tela nem de desafio: quem usa
## informa se a resposta acertou e a dificuldade do desafio.
##
## Turno: Programar (answer), Dica (hint) ou Fugir (flee). Os desafios do duelo
## vêm em ordem a partir de um ponto inicial (sorteado pela tela; Módulo 10c).
## Errar custa energia e repete o mesmo desafio, com as dicas já vistas; só o
## acerto passa para o próximo. O verificador garante desafios suficientes para
## que uma luta não repita nenhum (min_challenges).

enum State { PLAYING, WON, LOST, FLED }

## Golpe do herói por dificuldade do desafio.
const HERO_HIT := {1: 4, 2: 6, 3: 8}
const MIN_ATTACK := 2
const MAX_ATTACK := 5
const MIN_ENERGY := 8
const MAX_ENERGY := 30
const MIN_CHALLENGES := 2
const MAX_CHALLENGES := 8
## Quantos erros seguidos o herói de nível 1 tem de aguentar (o verificador confere).
const ERRORS_SURVIVED := 2
const KINDS := ["rival", "guardian"]

var duel: Dictionary = {}
var state: State = State.PLAYING
var hero := 0
var hero_max := 0
var rival := 0
var rival_max := 0
## Posição do desafio da vez: começa no ponto inicial e sobe a cada acerto
## (o da vez é challenges[used % tamanho]).
var used := 0
## Dicas já vistas do desafio da vez (zera quando vem o próximo; errar não zera).
var hints_seen := 0


## Começa o duelo [param d] (de duels.json) com o herói no nível [param level],
## pelo desafio de índice [param first] (revanche sorteada pela tela).
static func start(d: Dictionary, level: int, first := 0) -> DuelRules:
	var r := DuelRules.new()
	r.duel = d
	r.used = maxi(0, first)
	r.hero_max = Progression.max_energy(level)
	r.hero = r.hero_max
	r.rival_max = int(d["energy"])
	r.rival = r.rival_max
	return r


func is_over() -> bool:
	return state != State.PLAYING


func is_guardian() -> bool:
	return duel.get("kind") == "guardian"


func can_flee() -> bool:
	return not is_over() and not is_guardian()


func attack() -> int:
	return int(duel["attack"])


## Id do desafio da vez.
func current_challenge() -> String:
	var list: Array = duel["challenges"]
	return str(list[used % list.size()])


## Programar: a resposta do desafio da vez [param correct], de dificuldade
## [param difficulty]. Devolve {"target": "rival"|"hero", "damage": n} ({} se o
## duelo já acabou).
func answer(correct: bool, difficulty: int) -> Dictionary:
	if is_over():
		return {}
	if correct:
		used += 1
		hints_seen = 0
		return _hit_rival(int(HERO_HIT.get(difficulty, HERO_HIT[1])))
	return _hit_hero()


## Dica: o herói vê a próxima dica e o rival ganha a vez (acerta o herói).
func hint() -> Dictionary:
	if is_over():
		return {}
	hints_seen += 1
	return _hit_hero()


## Fugir: só contra rival opcional. Devolve se fugiu.
func flee() -> bool:
	if not can_flee():
		return false
	state = State.FLED
	return true


func _hit_rival(damage: int) -> Dictionary:
	rival = maxi(0, rival - damage)
	if rival == 0:
		state = State.WON
	return {"target": "rival", "damage": damage}


func _hit_hero() -> Dictionary:
	var damage := attack()
	hero = maxi(0, hero - damage)
	if hero == 0:
		state = State.LOST
	return {"target": "hero", "damage": damage}


## Quantos desafios o duelo [param energy] precisa para uma luta não repetir
## nenhum, sendo [param min_difficulty] a menor dificuldade da lista: os
## acertos para vencer com o golpe mais fraco, mais um para a revanche começar
## em outro ponto.
static func min_challenges(energy: int, min_difficulty: int) -> int:
	var hit := int(HERO_HIT.get(min_difficulty, HERO_HIT[1]))
	return ceili(float(energy) / hit) + 1
