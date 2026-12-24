extends Node
## Progresso da partida: flags ligadas por diálogos e desafios e o tempo de
## jogo. O SaveManager grava e lê (Módulo 7); [member pending_save] leva o save
## escolhido na tela de título até o mundo.

## Uma flag mudou ([param value] é o novo estado).
signal flag_changed(flag: String, value: bool)

const DOOR_PREFIX := "door_open."
## Desafio concluído (o mesmo prefixo que as condições done/not_done do diálogo usam).
const DONE_PREFIX := DialogueRunner.DONE_PREFIX

var _flags: Dictionary = {}
## Segundos de jogo (contam só com o mundo rodando: [member counting]).
var play_seconds := 0.0
var counting := false
## Save a carregar quando o mundo abrir ({} = novo jogo).
var pending_save: Dictionary = {}
## Experiência (Módulo 9; o nível sai dela: Progression).
var xp := 0
## Ponto de descanso: mapa e spawn ("" = o início do jogo novo).
var rest_map := ""
var rest_spawn := ""

## O herói subiu para o nível [param level].
signal level_up(level: int)


func _process(delta: float) -> void:
	if counting:
		play_seconds += delta


## Flags ligadas, para o save.
func flags() -> Array:
	return _flags.keys()


## Troca todas as flags pelas do save (sem avisar cada uma: o mundo é montado
## depois, já com elas).
func load_flags(list: Array) -> void:
	_flags.clear()
	for f in list:
		if SaveData.is_valid_flag(f):
			_flags[f] = true


func has_flag(flag: String) -> bool:
	return _flags.get(flag, false)


func set_flag(flag: String, value: bool = true) -> void:
	if has_flag(flag) == value:
		return
	if value:
		_flags[flag] = true
	else:
		_flags.erase(flag)
	flag_changed.emit(flag, value)


func clear_flag(flag: String) -> void:
	set_flag(flag, false)


func is_door_open(door_id: String) -> bool:
	return has_flag(DOOR_PREFIX + door_id)


## Marca o desafio [param challenge_id] como concluído.
func mark_done(challenge_id: String) -> void:
	set_flag(DONE_PREFIX + challenge_id)


func is_done(challenge_id: String) -> bool:
	return has_flag(DONE_PREFIX + challenge_id)


## Executa as ações devolvidas pelo DialogueRunner (já validadas por ele).
## start_challenge não é estado: quem abre o desafio é o World (filtre antes).
func apply_actions(actions: Array) -> void:
	for action: Dictionary in actions:
		if action.has("set_flag"):
			set_flag(action["set_flag"])
		elif action.has("clear_flag"):
			clear_flag(action["clear_flag"])
		elif action.has("open_door"):
			set_flag(DOOR_PREFIX + action["open_door"])
		else:
			push_error("Ação desconhecida: %s" % action)


func level() -> int:
	return Progression.level_of(xp)


## Soma [param amount] de experiência; avisa se o nível subiu. Devolve o nível.
func add_xp(amount: int) -> int:
	var before := level()
	xp = Progression.clamp_xp(xp + maxi(0, amount))
	var now := level()
	if now > before:
		level_up.emit(now)
	return now


## Volta ao estado inicial (nova partida e testes).
func reset() -> void:
	_flags.clear()
	play_seconds = 0.0
	counting = false
	pending_save = {}
	xp = 0
	rest_map = ""
	rest_spawn = ""
