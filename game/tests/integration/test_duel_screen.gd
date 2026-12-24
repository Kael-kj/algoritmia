extends GutTest
## Módulo 9: a tela do duelo em 480×270 (janela 960×540, escala 2), com cliques de
## verdade: o pior caso cabe, os botões ficam à vista e com ≥ 48 pt, e o Voltar.

const WORLD := preload("res://scenes/world/world.tscn")
const SCALE := 2.0

var world
var ds: DuelScreen
var _old_size := Vector2i.ZERO
var _gut_layer: CanvasLayer


func before_all() -> void:
	SaveSandbox.enter()


func before_each() -> void:
	GameState.reset()
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer:
		_gut_layer.visible = false
	var root := get_tree().root
	_old_size = root.size
	root.size = Vector2i(960, 540)
	world = WORLD.instantiate()
	add_child_autofree(world)
	await wait_for_signal(EventBus.map_loaded, 3)
	world.challenge_screen.shuffle = false
	ds = world.duel_screen
	ds.start_index = 0


func after_each() -> void:
	if _gut_layer:
		_gut_layer.visible = true
	get_tree().root.size = _old_size


## Pior caso: nome de 16 letras, energia 30, nível 10.
func _worst() -> Dictionary:
	var d := ContentDB.get_duel("iris_vila")
	d["name"] = "Mestra Guardiana"
	d["energy"] = DuelRules.MAX_ENERGY
	return d


func _mouse(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos * SCALE
	ev.global_position = ev.position
	get_viewport().push_input(ev)


func _click(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	_mouse(at, true)
	await wait_process_frames(1)
	_mouse(at, false)
	await wait_process_frames(1)


func _view() -> Rect2:
	return Rect2(Vector2.ZERO, world.get_viewport().get_visible_rect().size)


func _fits(l: Control) -> bool:
	return l.get_combined_minimum_size().x <= l.size.x + 0.5 and l.get_combined_minimum_size().y <= l.size.y + 0.5


func test_pior_caso_cabe_em_480x270() -> void:
	ds.start(_worst(), Progression.max_level())
	await wait_process_frames(3)
	var view := _view()
	assert_almost_eq(view.size.y, 270.0, 1.0)
	for b: Button in [ds.program_button, ds.hint_button, ds.flee_button]:
		assert_true(view.encloses(b.get_global_rect()), b.name + " dentro da tela")
		assert_gte(b.size.y, float(ChallengeWidget.BUTTON_HEIGHT), b.name + " ≥ 48 pt")
		assert_true(_fits(b), b.name + ": o texto cabe")
	for l: Label in [ds.hero_name, ds.rival_name, ds.hero_value, ds.rival_value]:
		assert_true(view.encloses(l.get_global_rect()), l.name + " à vista")
	assert_false(ds.rival_name.get_theme_font("font").get_string_size(ds.rival_name.text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, ds.rival_name.get_theme_font_size("font_size")).x > ds.rival_name.size.x,
		"o nome de 16 letras cabe")
	assert_eq(ds.rival_value.text, "30/30")
	assert_eq(ds.hero_value.text, "%d/%d" % [Progression.max_energy(10), Progression.max_energy(10)])
	# A mensagem mais longa (vitória + nível + Selo) cabe sem cortar.
	GameState.xp = Progression.LEVELS[1] - 1
	ds.start(_worst(), 1)
	ds.rules.rival = 0
	ds.rules.state = DuelRules.State.WON
	ds._show_end()
	ds._update_buttons()
	await wait_process_frames(3)
	assert_true(ds.message_label.text.contains(ContentDB.text("duel_level_up") % [2]))
	assert_true(ds.message_label.get_parent().get_global_rect().grow(0.5).encloses(ds.message_label.get_global_rect()))
	assert_true(view.encloses(ds.message_label.get_parent().get_global_rect()), "mensagem à vista")
	assert_true(view.encloses(ds.continue_button.get_global_rect()), "Continuar à vista")
	assert_gte(ds.continue_button.size.y, float(ChallengeWidget.BUTTON_HEIGHT))


func test_cliques_de_verdade() -> void:
	ds.start(ContentDB.get_duel("lia_vila"), 1)
	await wait_process_frames(3)
	await _click(ds.program_button)
	await wait_process_frames(2)
	assert_true(world.challenge_screen.is_open(), "Programar abre o desafio")
	assert_true(world.challenge_screen.duel_mode)
	assert_false(ds.is_open(), "com o desafio por cima, o Voltar é dele")
	await _click(world.challenge_screen.exit_button)
	await wait_process_frames(3)
	assert_false(world.challenge_screen.is_open())
	assert_true(ds.visible, "saiu do desafio: volta ao duelo")
	await _click(ds.flee_button)
	await wait_process_frames(2)
	assert_false(ds.visible, "Fugir fecha o duelo")


func test_voltar_do_android() -> void:
	ds.start(ContentDB.get_duel("lia_vila"), 1)
	await wait_process_frames(2)
	ds.program()
	await wait_process_frames(2)
	assert_true(GameInput.handle_back(), "o Voltar fecha o desafio")
	assert_false(world.challenge_screen.is_open())
	assert_true(GameInput.handle_back(), "o mesmo Voltar chegando de novo")
	assert_true(ds.visible, "não foge junto")
	# O mesmo Voltar como tecla (ui_cancel), logo depois: também não foge.
	ds.program()
	await wait_process_frames(2)
	await wait_seconds(GameInput.BACK_DEBOUNCE_MSEC / 1000.0 + 0.1)
	assert_true(GameInput.handle_back())
	var key := InputEventAction.new()
	key.action = "ui_cancel"
	key.pressed = true
	Input.parse_input_event(key)
	await wait_process_frames(2)
	assert_true(ds.visible, "a tecla repetida não foge")
	await wait_seconds(GameInput.BACK_DEBOUNCE_MSEC / 1000.0 + 0.1)
	assert_true(GameInput.handle_back())
	assert_false(ds.visible, "outro Voltar: foge do rival")


func test_revanche_comeca_em_ponto_sorteado() -> void:
	# Módulo 10c: sem índice fixo, cada luta começa num desafio sorteado.
	ds.start_index = -1
	var d := ContentDB.get_duel("lia_vila")
	var firsts := {}
	for i in 40:
		ds.start(d, 1)
		firsts[ds.rules.current_challenge()] = true
		assert_true(ds.rules.current_challenge() in d["challenges"])
	assert_gt(firsts.size(), 1, "a ordem muda entre as lutas: %s" % [firsts.keys()])
	ds.start_index = 2
	ds.start(d, 1)
	assert_eq(ds.rules.current_challenge(), d["challenges"][2], "índice fixo para testes")
	ds.visible = false
