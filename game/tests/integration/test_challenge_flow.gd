extends GutTest
## Módulo 5a: na casa, examinar a Pedra do Selo abre o desafio; erro mostra ✗ e a
## Dica do mentor; acerto mostra ✓ e a explicação; a pedra passa ao próximo.

const WORLD := preload("res://scenes/world/world.tscn")
const FIRST := "lg.tutorial.sequencia.001"
const SECOND := "py.tutorial.print.001"

var world
var screen: ChallengeScreen


func before_each() -> void:
	GameState.reset()
	world = WORLD.instantiate()
	add_child_autofree(world)
	await wait_for_signal(EventBus.map_loaded, 3)
	EventBus.door_entered.emit("house", "entry")
	await wait_for_signal(EventBus.map_loaded, 3)
	screen = world.challenge_screen
	screen.shuffle = false


func _stone() -> Prop:
	return world.get_node("Map_house/Prop_seal")


func _walk_to_stone() -> void:
	world.player.global_position = _stone().global_position + Vector2(0, 16)
	await wait_physics_frames(3)


## Examina a pedra e passa pelas falas até a tela do desafio abrir.
func _examine() -> void:
	await _walk_to_stone()
	assert_true(world.try_interact(), "examinar abre o diálogo")
	for i in 40:
		if not world.dialogue_box.is_open():
			break
		await wait_process_frames(1)
		world.dialogue_box.advance()
	await wait_process_frames(2)


func _wrong_option() -> String:
	for id in ChoiceValidator.option_ids(screen.challenge):
		if id != screen.challenge["answer"]["option"]:
			return id
	return ""


func test_botao_examinar_perto_da_pedra() -> void:
	await _walk_to_stone()
	assert_true(world.hud.interact_button.visible)
	assert_eq(world.hud.interact_button.text, ContentDB.text("examine"))


func test_erro_dica_e_acerto() -> void:
	await _examine()
	assert_true(screen.is_open(), "desafio aberto")
	assert_eq(screen.challenge_id, FIRST)
	assert_false(world.player.controls_enabled, "mundo parado")
	assert_false(screen.hint_button.visible, "Dica só depois do erro (RF-27)")

	var wrong := _wrong_option()
	screen.widget.buttons[wrong].pressed.emit()
	assert_eq(screen.widget.buttons[wrong].get_meta("state"), "wrong")
	assert_eq(screen.widget.buttons[wrong].icon, ChoiceWidget.ICON_WRONG, "ícone, não só cor")
	assert_true(screen.widget.buttons[wrong].disabled)
	assert_false(GameState.is_done(FIRST))
	assert_true(screen.hint_button.visible)

	screen.hint_button.pressed.emit()
	assert_eq(screen.message_label.text, screen.challenge["hints"][0])
	assert_eq(screen.speaker_label.text, ContentDB.mentor()["name"])
	assert_true(screen.portrait.visible, "retrato do mentor")

	watch_signals(ChallengeService)
	var right: String = screen.challenge["answer"]["option"]
	screen.widget.buttons[right].pressed.emit()
	assert_eq(screen.widget.buttons[right].icon, ChoiceWidget.ICON_RIGHT)
	assert_true(GameState.is_done(FIRST))
	assert_signal_emitted_with_parameters(ChallengeService, "challenge_completed", [FIRST, {"option": right}])
	assert_string_contains(screen.message_label.text, screen.challenge["explanation"])
	assert_true(screen.continue_button.visible)
	assert_false(screen.hint_button.visible)

	screen.continue_button.pressed.emit()
	assert_false(screen.is_open())
	await wait_process_frames(2)
	assert_true(world.player.controls_enabled, "controles de volta")


func test_pedra_segue_a_sequencia() -> void:
	GameState.mark_done(FIRST)
	await _examine()
	assert_eq(screen.challenge_id, SECOND, "segundo desafio")
	assert_true(screen.code_panel.visible, "prever a saída mostra o código")
	screen.exit_button.pressed.emit()
	assert_false(screen.is_open())
	assert_false(GameState.is_done(SECOND), "sair não conclui")
	await wait_process_frames(2)
	GameState.mark_done(SECOND)
	await _examine()
	assert_false(screen.is_open(), "sem desafios: só a fala de silêncio")
	assert_true(world.player.controls_enabled)


func test_dicas_acabam() -> void:
	await _examine()
	screen.widget.buttons[_wrong_option()].pressed.emit()
	var n: int = screen.challenge["hints"].size()
	for i in n:
		screen.hint_button.pressed.emit()
	assert_false(screen.hint_button.disabled)
	screen.hint_button.pressed.emit()
	assert_eq(screen.message_label.text, ContentDB.text("no_more_hints"))
	assert_true(screen.hint_button.disabled)


func test_desafio_sem_tela_nao_abre() -> void:
	assert_false(world.open_challenge("py.tutorial.variavel.001"))
	assert_push_error("sem tela ainda")
	assert_false(screen.is_open())


## Auditoria M5A-01: com todo texto no limite do linter, os botões da barra
## ficam dentro da tela e o conteúdo rola.
func test_conteudo_no_limite_cabe_na_tela() -> void:
	var c := {
		"type": "predict_output", "prompt": "P".repeat(ContentLinter.MAX_PROMPT),
		"code": "\n".join(PackedStringArray(Array(range(ContentLinter.MAX_CODE_LINES)).map(
			func(_i): return "x".repeat(ContentLinter.MAX_CODE_LINE)))),
		"options": [], "explanation": "E ".repeat(ContentLinter.MAX_EXPLANATION / 2),
		"hints": ["H ".repeat(DialogueRunner.MAX_TEXT / 2)], "answer": {"option": "a"},
	}
	for id in ["a", "b", "c", "d"]:
		c["options"].append({"id": id, "text": (id + " ").repeat(ContentLinter.MAX_OPTION / 2)})
	screen.show_challenge("fx.limite", c)
	await wait_process_frames(3)
	var view := Rect2(Vector2.ZERO, screen.get_viewport().get_visible_rect().size)
	assert_true(view.encloses(screen.exit_button.get_global_rect()), "Sair dentro da tela")
	screen.hint_button.visible = true
	screen._show_message(ChoiceWidget.ICON_RIGHT, "", c["explanation"])
	screen.exit_button.visible = false
	screen.continue_button.visible = true
	await wait_process_frames(3)
	assert_true(view.encloses(screen.continue_button.get_global_rect()), "Continuar dentro da tela")
	assert_true(view.encloses(screen.hint_button.get_global_rect()), "Dica dentro da tela")
	assert_true(view.encloses(screen.message_scroll.get_global_rect()), "mensagem (rolável) dentro da tela")
	assert_gt(screen.body.get_v_scroll_bar().max_value, screen.body.size.y, "o corpo rola")
	screen.close()


func test_esc_fecha_o_desafio() -> void:
	await _examine()
	assert_true(screen.is_open())
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait_process_frames(3)
	assert_false(screen.is_open(), "Esc/Voltar fecha")
	assert_false(GameState.is_done(FIRST), "fechar não conclui")


func test_marcar_opcao_desconhecida_nao_quebra() -> void:
	await _examine()
	screen.widget.mark_wrong("zz")
	screen.widget.mark_right("zz")
	assert_true(screen.is_open())
