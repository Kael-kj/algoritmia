extends Node
## Ações de entrada do jogo. Registradas em código para não depender de
## objetos InputEventKey serializados no project.godot.
## Teclado: WASD ou setas para andar; E, Espaço ou Enter para interagir (Módulo 3).

const BINDINGS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"interact": [KEY_E, KEY_SPACE, KEY_ENTER],
}

## Grupo dos overlays que tratam o Voltar do Android (métodos is_open(), back() e just_closed()).
## Sem nenhum aberto, o Voltar sai do jogo, como antes (M5A-R4).
const BACK_HANDLERS := "back_handlers"
## O Android manda o Voltar como tecla (ui_cancel) e como aviso; o segundo, logo
## depois de um overlay fechar, não pode sair do jogo.
const BACK_DEBOUNCE_MSEC := 400
## Como o Voltar sai do jogo; os testes trocam por um contador (um quit() no meio
## do GUT encerra os testes sem resumo; auditoria M5A-S1).
var quit_game: Callable = func() -> void: get_tree().quit()

## Joystick de toque ativo (o HUD registra aqui); pode ser nulo.
var touch_joystick: TouchJoystick = null


func _ready() -> void:
	for action in BINDINGS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for key in BINDINGS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)


## Direção de movimento (comprimento 0..1) juntando joystick e teclado.
func move_vector() -> Vector2:
	var joy := touch_joystick.output if is_instance_valid(touch_joystick) else Vector2.ZERO
	var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return MovementMath.combine_input(joy, keys)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()


## Voltar: fecha o overlay aberto ou, sem nenhum, sai do jogo. Devolve true se fechou um.
func handle_back() -> bool:
	for node in get_tree().get_nodes_in_group(BACK_HANDLERS):
		if node.is_open():
			node.back()
			return true
		if node.just_closed():
			return true
	quit_game.call()
	return false
