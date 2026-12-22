extends Node
## Progresso da partida em memória: flags ligadas por diálogos e desafios.
## O save em disco fica para o módulo do SaveManager; até lá, fechar o jogo
## zera tudo.

## Uma flag mudou ([param value] é o novo estado).
signal flag_changed(flag: String, value: bool)

const DOOR_PREFIX := "door_open."

var _flags: Dictionary = {}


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


## Executa as ações devolvidas pelo DialogueRunner (já validadas por ele).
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


## Volta ao estado inicial (nova partida e testes).
func reset() -> void:
	_flags.clear()
