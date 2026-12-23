class_name TouchControls
extends Control
## Controles de toque do mundo (Módulo 6): D-pad à esquerda, A e B à direita.
## Um controle só, que acompanha cada dedo pelo índice do toque: Button comum só
## responde ao primeiro dedo (o toque emulado como mouse), e aqui é preciso andar
## e apertar A ao mesmo tempo.
## - D-pad: o dedo pode deslizar entre os braços sem levantar.
## - A: manda a ação "interact" (igual a Z/Enter no teclado).
## - B: segurado = correr.

## Braço da cruz (px lógicos). No pior caso medido no Safari do iPhone (M5A-04),
## 1 px lógico ≈ 1,30 pt: 42 px ≈ 55 pt e o botão de 48 px ≈ 62 pt (mínimo 48 pt).
const PT_PER_PX_WORST := 1.30
const ARM := 42.0
const BUTTON_RADIUS := 24.0
const MARGIN := 10.0
const COLOR_BASE := Color(1, 1, 1, 0.22)
const COLOR_PRESSED := Color(1, 1, 1, 0.5)
const COLOR_EDGE := Color(0.1, 0.08, 0.15, 0.55)

## Direção apertada no D-pad (ZERO se nenhuma).
var direction := Vector2i.ZERO
var b_held := false

## índice do toque → "dpad" | "a" | "b"
var _touches: Dictionary = {}
var _a_down := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func dpad_center() -> Vector2:
	return Vector2(MARGIN + ARM * 1.5, size.y - MARGIN - ARM * 1.5)


func a_center() -> Vector2:
	return Vector2(size.x - MARGIN - BUTTON_RADIUS, size.y - MARGIN - BUTTON_RADIUS * 2.6)


func b_center() -> Vector2:
	return Vector2(size.x - MARGIN - BUTTON_RADIUS * 3.4, size.y - MARGIN - BUTTON_RADIUS)


## Solta tudo (ao esconder os controles, por exemplo ao abrir um diálogo).
func release_all() -> void:
	_touches.clear()
	direction = Vector2i.ZERO
	b_held = false
	_a_down = false
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		release_all()
	# App em segundo plano ou janela sem foco: o toque pode nunca terminar (M6-05).
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT,
			NOTIFICATION_APPLICATION_PAUSED]:
		release_all()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var pos := _local(event.position)
		if event.pressed:
			if DpadMath.starts_on_dpad(pos - dpad_center(), ARM):
				_touches[event.index] = "dpad"
			elif DpadMath.on_button(pos - a_center(), BUTTON_RADIUS):
				_touches[event.index] = "a"
				_press_a()
			elif DpadMath.on_button(pos - b_center(), BUTTON_RADIUS):
				_touches[event.index] = "b"
			else:
				return
			get_viewport().set_input_as_handled()
		elif _touches.has(event.index):
			_touches.erase(event.index)
			get_viewport().set_input_as_handled()
		_refresh(event.index, pos)
	elif event is InputEventScreenDrag and _touches.get(event.index) == "dpad":
		_refresh(event.index, _local(event.position))
		get_viewport().set_input_as_handled()


func _local(screen_pos: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_pos


func _refresh(index: int, pos: Vector2) -> void:
	var dpad_index := -1
	for i in _touches:
		if _touches[i] == "dpad":
			dpad_index = i
	if dpad_index == -1:
		direction = Vector2i.ZERO
	elif dpad_index == index:
		direction = DpadMath.direction(pos - dpad_center(), ARM)
	b_held = _touches.values().has("b")
	_a_down = _touches.values().has("a")
	queue_redraw()


## A: a mesma ação do teclado, para o mundo e o diálogo tratarem igual.
func _press_a() -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = pressed
		Input.parse_input_event(ev)


func _draw() -> void:
	var c := dpad_center()
	var dirs := {Vector2i.UP: Vector2(0, -1), Vector2i.DOWN: Vector2(0, 1),
		Vector2i.LEFT: Vector2(-1, 0), Vector2i.RIGHT: Vector2(1, 0)}
	draw_rect(Rect2(c - Vector2.ONE * ARM / 2.0, Vector2.ONE * ARM), COLOR_BASE)
	for d in dirs:
		var r := Rect2(c + dirs[d] * ARM - Vector2.ONE * ARM / 2.0, Vector2.ONE * ARM)
		draw_rect(r, COLOR_PRESSED if direction == d else COLOR_BASE)
		draw_rect(r, COLOR_EDGE, false, 1.0)
		# seta
		var tip: Vector2 = c + dirs[d] * ARM * 1.25
		var back: Vector2 = c + dirs[d] * ARM * 0.8
		var side := Vector2(dirs[d].y, dirs[d].x) * ARM * 0.22
		draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), COLOR_EDGE)
	_draw_button(a_center(), "A", _a_down)
	_draw_button(b_center(), "B", b_held)


func _draw_button(center: Vector2, label: String, down: bool) -> void:
	draw_circle(center, BUTTON_RADIUS, COLOR_PRESSED if down else COLOR_BASE)
	draw_arc(center, BUTTON_RADIUS, 0, TAU, 32, COLOR_EDGE, 1.5)
	var font := get_theme_default_font()
	var fs := 16
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
	draw_string(font, center + Vector2(-w / 2.0, fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, COLOR_EDGE)
