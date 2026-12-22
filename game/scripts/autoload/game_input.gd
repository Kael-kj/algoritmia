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
