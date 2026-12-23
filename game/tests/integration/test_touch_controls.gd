extends GutTest
## Módulo 6: D-pad, A e B de toque com vários dedos (eventos de toque sintéticos).

var tc: TouchControls
var _a_count := 0


func before_each() -> void:
	var layer := CanvasLayer.new()
	add_child_autofree(layer)
	tc = TouchControls.new()
	layer.add_child(tc)
	tc.size = Vector2(480, 270)
	tc.visible = true
	_a_count = 0
	await wait_process_frames(1)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_a_count += 1


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = pressed
	tc._input(ev)


func _drag(index: int, pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = pos
	tc._input(ev)


func test_braco_da_cruz_da_direcao_e_soltar_zera() -> void:
	var c := tc.dpad_center()
	_touch(0, c + Vector2(0, -TouchControls.ARM), true)
	assert_eq(tc.direction, Vector2i.UP)
	_touch(0, c + Vector2(0, -TouchControls.ARM), false)
	assert_eq(tc.direction, Vector2i.ZERO)


func test_deslizar_troca_a_direcao_sem_levantar() -> void:
	var c := tc.dpad_center()
	_touch(0, c + Vector2(-TouchControls.ARM, 0), true)
	assert_eq(tc.direction, Vector2i.LEFT)
	_drag(0, c + Vector2(0, TouchControls.ARM))
	assert_eq(tc.direction, Vector2i.DOWN)
	_drag(0, c + Vector2(TouchControls.ARM * 3, 4))  # passou da cruz: continua valendo
	assert_eq(tc.direction, Vector2i.RIGHT)


func test_dois_dedos_cruz_e_a_ao_mesmo_tempo() -> void:
	var c := tc.dpad_center()
	# Cruz para a esquerda: o A fica à direita, então uma conta errada com o
	# dedo do A daria RIGHT e o teste pega.
	_touch(0, c + Vector2(-TouchControls.ARM, 0), true)
	_touch(1, tc.a_center(), true)
	await wait_process_frames(1)
	assert_eq(_a_count, 1, "A mandou a ação interact")
	assert_eq(tc.direction, Vector2i.LEFT, "a cruz continua apertada")
	_drag(1, tc.a_center() + Vector2(0, -60))  # arrastar o dedo do A não mexe na cruz
	assert_eq(tc.direction, Vector2i.LEFT)
	_touch(1, tc.a_center(), false)
	assert_eq(tc.direction, Vector2i.LEFT, "soltar o A não solta a cruz")


func test_b_segurado_corre() -> void:
	GameInput.touch_controls = tc
	_touch(2, tc.b_center(), true)
	assert_true(tc.b_held)
	assert_true(GameInput.is_running(), "B segurado = correr")
	_touch(2, tc.b_center(), false)
	assert_false(GameInput.is_running())
	GameInput.touch_controls = null  # o mundo registra os dele de novo ao abrir


func test_toque_fora_dos_controles_nao_e_capturado() -> void:
	_touch(0, Vector2(240, 60), true)
	assert_eq(tc.direction, Vector2i.ZERO)
	assert_false(tc.b_held)
	assert_true(tc._touches.is_empty())


func test_esconder_solta_tudo() -> void:
	_touch(0, tc.dpad_center() + Vector2(0, TouchControls.ARM), true)
	_touch(1, tc.b_center(), true)
	tc.visible = false
	assert_eq(tc.direction, Vector2i.ZERO)
	assert_false(tc.b_held)


func test_botoes_tem_pelo_menos_48_pt() -> void:
	# M6-02: na escala do pior caso medido no Safari (M5A-04), em pontos.
	assert_gte(TouchControls.ARM * TouchControls.PT_PER_PX_WORST, 48.0, "braço da cruz")
	assert_gte(TouchControls.BUTTON_RADIUS * 2.0 * TouchControls.PT_PER_PX_WORST, 48.0, "A e B")


func test_perder_o_foco_solta_a_cruz() -> void:
	_touch(0, tc.dpad_center() + Vector2(0, TouchControls.ARM), true)
	assert_eq(tc.direction, Vector2i.DOWN)
	tc.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_eq(tc.direction, Vector2i.ZERO, "app em segundo plano solta o dedo")


## M6-04: pelo caminho real (janela 960×540 → 480×270 lógicos, stretch
## canvas_items), não chamando _input direto.
func test_toque_pela_janela_de_verdade() -> void:
	var root := get_tree().root
	var old_size := root.size
	root.size = Vector2i(960, 540)
	await wait_process_frames(2)
	tc.size = Vector2(480, 270)
	var scale := 2.0
	var start := tc.dpad_center() + Vector2(-TouchControls.ARM, 0)
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.pressed = true
	down.position = start * scale
	Input.parse_input_event(down)
	await wait_process_frames(1)
	assert_eq(tc.direction, Vector2i.LEFT, "coordenadas da janela chegam certas")
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = (tc.dpad_center() + Vector2(0, -TouchControls.ARM)) * scale
	Input.parse_input_event(drag)
	await wait_process_frames(1)
	assert_eq(tc.direction, Vector2i.UP, "deslizar")
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = drag.position
	Input.parse_input_event(up)
	await wait_process_frames(1)
	assert_eq(tc.direction, Vector2i.ZERO, "soltar")
	root.size = old_size
