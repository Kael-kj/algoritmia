extends GutTest
## Módulo 5a: na casa, examinar a Pedra do Selo abre o desafio; erro mostra ✗ e a
## Dica do mentor; acerto mostra ✓ e a explicação; a pedra passa ao próximo.

const WORLD := preload("res://scenes/world/world.tscn")
const FIRST := "lg.tutorial.sequencia.001"
const SECOND := "py.tutorial.print.001"

var world
var screen: ChallengeScreen
var quits := 0
var _old_quit: Callable


func before_all() -> void:
	SaveSandbox.enter()  # o mundo salva sozinho (M7-05)


func before_each() -> void:
	quits = 0
	_old_quit = GameInput.quit_game
	GameInput.quit_game = func() -> void: quits += 1
	GameState.reset()
	world = WORLD.instantiate()
	add_child_autofree(world)
	await wait_for_signal(EventBus.map_loaded, 3)
	EventBus.door_entered.emit("house", "entry")
	await wait_for_signal(EventBus.map_loaded, 3)
	screen = world.challenge_screen
	screen.shuffle = false


func after_each() -> void:
	GameInput.quit_game = _old_quit


func _stone() -> Prop:
	return world.get_node("Map_house/Prop_seal")


## Coloca o jogador logo abaixo da pedra, olhando para ela (Módulo 6: o A age
## sobre o tile da frente).
func _walk_to_stone() -> void:
	var stone_cell := Vector2i((_stone().position / TileCatalog.TILE_SIZE).floor())
	world.player.teleport(MapData.cell_center(stone_cell + Vector2i.DOWN), MovementMath.Facing.UP)
	await wait_process_frames(2)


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


func test_a_de_costas_para_a_pedra_nao_examina() -> void:
	await _walk_to_stone()
	var cell: Vector2i = world.player.cell()
	world.player.teleport(MapData.cell_center(cell), MovementMath.Facing.DOWN)
	assert_false(world.try_interact(), "de costas não examina")
	assert_false(world.dialogue_box.is_open())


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
	# Módulo 5b: depois dos 2 de escolha vêm lacunas, ordenar e achar o bug;
	# Módulo 8a: depois, os 2 de montar o programa.
	# Módulo 8b: e os 3 com se, enquanto e variável.
	GameState.mark_done(SECOND)
	for id in ["py.tutorial.variavel.001", "lg.tutorial.ordem.001", "py.tutorial.bug.001",
			"lg.tutorial.caminho.001", "lg.tutorial.chaves.001", "lg.tutorial.desvio.001",
			"lg.tutorial.ate_chegar.001", "lg.tutorial.moedas.001",
			"lg.tutorial.contornar.001", "lg.tutorial.fila.001", "lg.tutorial.fila_arvores.001"]:
		await _examine()
		assert_eq(screen.challenge_id, id, "a pedra segue para " + id)
		screen.exit_button.pressed.emit()
		await wait_process_frames(2)
		GameState.mark_done(id)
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
	assert_false(world.open_challenge("py.tutorial.nada.001"))
	assert_push_error("sem tela ainda")
	assert_false(screen.is_open())


## Auditoria M5A-01: com todo texto no limite do linter, os botões da barra
## ficam dentro da tela e o conteúdo rola.
func test_conteudo_no_limite_cabe_na_tela() -> void:
	# Janela no formato do jogo (480×270 lógicos): em headless ela é 64×64 (M5A-R2).
	var root := get_tree().root
	var old_size := root.size
	root.size = Vector2i(960, 540)
	await wait_process_frames(2)
	assert_almost_eq(screen.get_viewport().get_visible_rect().size.y, 270.0, 1.0, "área visível de 270 px")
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
	root.size = old_size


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


## M5A-R1: a dica real do 2º desafio (2 linhas na largura de 480) aparece inteira.
func test_mensagem_de_duas_linhas_nao_corta() -> void:
	var root := get_tree().root
	var old_size := root.size
	root.size = Vector2i(960, 540)
	screen.show_challenge(SECOND, ContentDB.get_challenge(SECOND))
	await wait_process_frames(1)
	screen.choose({"option": _wrong_option()})  # como no jogo: erro → Dica e Sair visíveis
	screen.show_hint()
	await wait_process_frames(3)
	assert_gt(screen.message_label.get_line_count(), 1, "a dica real quebra em 2 linhas")
	var need := screen.message_panel.get_combined_minimum_size().y
	assert_gte(screen.message_scroll.size.y + 0.5, need, "a barra cresce até caber a mensagem")
	screen._show_message(null, "", "E ".repeat(ContentLinter.MAX_EXPLANATION / 2))
	await wait_process_frames(3)
	assert_lte(screen.message_scroll.size.y, ChallengeScreen.BAR_MAX_HEIGHT + 0.5, "com teto")
	screen.close()
	root.size = old_size


## M5A-R4: o Voltar fecha o desafio aberto (sem sair do jogo).
func test_voltar_fecha_o_desafio() -> void:
	await _examine()
	assert_true(GameInput.handle_back(), "fechou um overlay")
	assert_false(screen.is_open())


## M5A-R4: Voltar como tecla fecha o desafio; o aviso do sistema logo depois não sai do jogo.
func test_voltar_duplicado_nao_sai_do_jogo() -> void:
	await _examine()
	screen.close()  # como o ui_cancel da tecla Voltar
	assert_true(GameInput.handle_back(), "o aviso logo depois é ignorado")
	assert_eq(quits, 0, "não sai do jogo")


## Módulo 7 (M5A-S3): sem overlay, o Voltar no mundo abre o menu de pausa em
## vez de sair do jogo; com o menu aberto, o Voltar fecha o menu.
func test_voltar_sem_overlay_abre_o_menu() -> void:
	assert_false(screen.is_open())
	assert_true(GameInput.handle_back(), "abriu o menu")
	assert_true(world.pause_menu.is_open())
	assert_eq(quits, 0, "não sai do jogo")
	assert_false(world.player.controls_enabled, "mundo parado com o menu")
	# o Android manda o Voltar duas vezes: a segunda (tecla) não fecha o menu recém-aberto
	var key := InputEventAction.new()
	key.action = "ui_cancel"
	key.pressed = true
	Input.parse_input_event(key)
	await wait_process_frames(2)
	assert_true(world.pause_menu.is_open(), "o Voltar duplicado não fecha o menu")
	await wait_seconds(GameInput.BACK_DEBOUNCE_MSEC / 1000.0 + 0.05)
	assert_true(GameInput.handle_back(), "fechou o menu")
	assert_false(world.pause_menu.is_open())
	assert_true(world.player.controls_enabled)
	assert_eq(quits, 0)


## M5A-S2: depois de uma mensagem longa, o próximo desafio abre com a barra mínima.
func test_barra_volta_ao_minimo_ao_abrir_outro() -> void:
	screen.show_challenge(SECOND, ContentDB.get_challenge(SECOND))
	screen._show_message(null, "", "E ".repeat(ContentLinter.MAX_EXPLANATION / 2))
	await wait_process_frames(3)
	assert_gt(screen.message_scroll.custom_minimum_size.y, float(ChallengeScreen.BAR_HEIGHT))
	screen.show_challenge(FIRST, ContentDB.get_challenge(FIRST))
	assert_eq(screen.message_scroll.custom_minimum_size.y, float(ChallengeScreen.BAR_HEIGHT))
	screen.close()
