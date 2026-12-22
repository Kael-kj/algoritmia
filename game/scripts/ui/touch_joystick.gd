class_name TouchJoystick
extends Control
## Joystick de toque desenhado em código. Fica no canto inferior esquerdo e
## responde a um dedo por vez (o primeiro que tocar dentro da área).

@export var radius: float = 34.0
@export var dead_zone: float = 0.2

## Direção atual (comprimento 0..1). Lida pelo jogador a cada quadro.
var output: Vector2 = Vector2.ZERO

var _touch_index: int = -1
var _offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _center() -> Vector2:
	return size / 2.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1:
			_touch_index = touch.index
			_update(touch.position)
			accept_event()
		elif not touch.pressed and touch.index == _touch_index:
			_release()
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_update(drag.position)
			accept_event()


func _notification(what: int) -> void:
	# Se o app perder o foco com o dedo na tela, o personagem não pode ficar andando.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED:
		_release()


func _update(local_pos: Vector2) -> void:
	_offset = local_pos - _center()
	output = JoystickMath.direction(_offset, radius, dead_zone)
	queue_redraw()


func _release() -> void:
	_touch_index = -1
	_offset = Vector2.ZERO
	output = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	var c := _center()
	draw_circle(c, radius, Color(1, 1, 1, 0.18))
	draw_arc(c, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.5), 2.0)
	draw_circle(c + JoystickMath.knob_position(_offset, radius), radius * 0.42, Color(1, 1, 1, 0.55))
