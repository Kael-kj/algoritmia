extends GutTest
## Módulo 7: o mundo salvando e carregando, o menu de pausa e a tela de título.

const WORLD := preload("res://scenes/world/world.tscn")
const TITLE := preload("res://scenes/title/title.tscn")
const F := MovementMath.Facing
const FIXTURE_MAPS := "res://tests/fixtures/maps/%s/%s.json"

var world: World


func before_all() -> void:
	SaveSandbox.enter()  # o mundo salva sozinho (M7-05)


func before_each() -> void:
	GameState.reset()
	SaveManager.delete_save()
	SaveManager.warning = SaveManager.Warning.NONE


func after_each() -> void:
	# Nenhum teste pode trocar a cena de verdade (sobraria um mundo solto na raiz,
	# que salva e responde ao Voltar no lugar do mundo do teste).
	assert_null(get_tree().root.get_node_or_null("World"), "nenhum mundo solto na raiz")
	assert_null(get_tree().root.get_node_or_null("Title"), "nenhum título solto na raiz")
	SaveManager.read_only = false
	for action in ["move_up", "move_down", "move_left", "move_right"]:
		Input.action_release(action)
	SaveManager.delete_save()


func _open_world(save := {}, maps := "") -> void:
	GameState.pending_save = save
	world = WORLD.instantiate()
	if not maps.is_empty():
		world.map_pattern = maps
		world.start_map = "campo"
	add_child_autofree(world)
	await wait_for_signal(EventBus.map_loaded, 3)


func _place(cell: Vector2i, facing: F) -> void:
	world.player.teleport(MapData.cell_center(cell), facing)
	await wait_process_frames(1)


func test_novo_jogo_salva_ao_carregar_o_mapa() -> void:
	await _open_world()
	assert_true(SaveManager.has_save(), "salvamento automático ao entrar no mapa")
	assert_eq(SaveManager.load_game()["map"], "village")


func test_salvar_e_recarregar_volta_ao_mesmo_ponto() -> void:
	await _open_world()
	GameState.apply_actions([{"open_door": "house"}, {"set_flag": "house_key"}])
	GameState.mark_done("lg.tutorial.sequencia.001")
	await _place(Vector2i(5, 11), F.LEFT)
	GameState.play_seconds = 125.0
	assert_true(world.save_now())
	world.free()
	GameState.reset()
	var d := SaveManager.load_game()
	await _open_world(d)
	assert_eq(world.current.id, "village")
	assert_eq(world.player.cell(), Vector2i(5, 11))
	assert_eq(world.player.facing, F.LEFT)
	assert_true(GameState.is_door_open("house"), "porta continua aberta")
	assert_true(GameState.has_flag("house_key"))
	assert_true(GameState.is_done("lg.tutorial.sequencia.001"), "desafio continua concluído")
	assert_false(world.is_door_locked("house"))
	assert_gte(GameState.play_seconds, 125.0, "tempo de jogo volta")


func test_tile_ocupado_no_save_vai_para_o_spawn() -> void:
	var d := SaveData.build("village", Vector2i(17, 6), "down", [], 0)  # o tile do Gabriel
	await _open_world(d)
	assert_eq(world.player.cell(), Vector2i(14, 12), "spawn inicial")


func test_mapa_sumido_no_save_comeca_do_inicio() -> void:
	var d := SaveData.build("sumiu", Vector2i(1, 1), "down", [], 0)
	await _open_world(d)
	assert_eq(world.current.id, "village")
	assert_push_error("Mapa inválido")


func test_nao_salva_no_meio_do_passo() -> void:
	await _open_world()
	await _place(Vector2i(5, 11), F.LEFT)
	world.player.mover.update(0.01, Vector2i.LEFT)
	assert_true(world.player.is_moving())
	assert_false(world.save_now(), "no meio do passo não grava")


func test_concluir_desafio_salva() -> void:
	await _open_world()
	SaveManager.delete_save()
	GameState.mark_done("lg.tutorial.sequencia.001")
	world._on_challenge_closed("lg.tutorial.sequencia.001", true)
	await wait_process_frames(2)
	assert_true(SaveManager.has_save())
	assert_has(SaveManager.load_game()["flags"], "done.lg.tutorial.sequencia.001")


func test_conversa_que_muda_flag_salva() -> void:
	await _open_world()
	SaveManager.delete_save()
	world._on_dialogue_finished([{"set_flag": "house_key"}])
	assert_true(SaveManager.has_save())
	SaveManager.delete_save()
	world._on_dialogue_finished([])
	await wait_process_frames(2)
	assert_false(SaveManager.has_save(), "conversa sem mudança não grava")


# --- menu de pausa -----------------------------------------------------------

func test_menu_abre_e_fecha_e_para_o_mundo() -> void:
	await _open_world()
	assert_true(world.open_menu())
	assert_true(world.pause_menu.is_open())
	assert_false(world.player.controls_enabled)
	assert_false(world.hud.menu_button.visible, "o botão Menu some com o menu aberto")
	Input.action_press("move_left")
	await wait_seconds(0.5)
	Input.action_release("move_left")
	assert_eq(world.player.cell(), Vector2i(14, 12), "não anda com o menu aberto")
	world.pause_menu.resume_button.pressed.emit()
	assert_false(world.pause_menu.is_open())
	assert_true(world.player.controls_enabled)


func test_esc_abre_o_menu() -> void:
	await _open_world()
	var ev := InputEventAction.new()
	ev.action = "menu"
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait_process_frames(2)
	assert_true(world.pause_menu.is_open())


func test_menu_nao_abre_no_dialogo() -> void:
	await _open_world()
	await _place(Vector2i(16, 6), F.RIGHT)
	assert_true(world.try_interact())
	assert_false(world.open_menu())


func test_salvar_pelo_menu() -> void:
	await _open_world()
	SaveManager.delete_save()
	world.open_menu()
	world.pause_menu.save_button.pressed.emit()
	assert_true(SaveManager.has_save())
	assert_eq(world.pause_menu.notice.text, ContentDB.text("saved"))


# --- M6-R1: porta em campo aberto --------------------------------------------

func test_andar_ate_porta_em_campo_aberto_para_nela() -> void:
	await _open_world({}, FIXTURE_MAPS)
	assert_eq(world.current.id, "campo")
	assert_true(world.is_free(Vector2i(4, 2)), "o tile atrás da porta é livre")
	await _place(Vector2i(4, 5), F.UP)
	Input.action_press("move_up")
	await wait_for_signal(EventBus.door_entered, 2)
	assert_eq(world.player.cell(), Vector2i(4, 3), "parou em cima da porta")
	assert_false(world.player.is_moving(), "não começou o passo seguinte")
	await wait_for_signal(EventBus.map_loaded, 3)
	Input.action_release("move_up")
	assert_eq(world.current.id, "sala")


# --- tela de título ---------------------------------------------------------

func test_titulo_sem_save_so_tem_novo_jogo() -> void:
	var t: TitleScreen = TITLE.instantiate()
	var went := []
	t.change_scene = func(path: String) -> void: went.append(path)
	add_child_autofree(t)
	await wait_process_frames(1)
	assert_false(t.continue_button.visible)
	assert_true(t.new_button.visible)
	t._on_new_pressed()
	assert_false(t.confirm_panel.visible, "sem progresso, não pede confirmação")
	assert_eq(went, [TitleScreen.WORLD_SCENE], "vai direto para o mundo")


func test_titulo_com_save_mostra_continuar_e_confirma_novo_jogo() -> void:
	SaveManager.save_game(SaveData.build("house", Vector2i(5, 7), "up", ["house_key"], 600))
	var t: TitleScreen = TITLE.instantiate()
	add_child_autofree(t)
	await wait_process_frames(1)
	assert_true(t.continue_button.visible)
	assert_string_contains(t.summary_label.text, "Casa do Aprendiz")
	assert_string_contains(t.summary_label.text, "10")
	t._on_new_pressed()
	assert_true(t.confirm_panel.visible, "pede confirmação")
	t.confirm_no.pressed.emit()
	assert_false(t.confirm_panel.visible)
	assert_true(SaveManager.has_save(), "Não mantém o save")


func test_titulo_avisa_save_danificado() -> void:
	SaveManager.save_game(SaveData.build("village", Vector2i(14, 12), "down", [], 60))
	SaveManager.save_game(SaveData.build("house", Vector2i(5, 7), "up", [], 120))
	var f := FileAccess.open(SaveManager.path(SaveManager.MAIN), FileAccess.WRITE)
	f.store_string("{quebrado")
	f.close()
	var t: TitleScreen = TITLE.instantiate()
	add_child_autofree(t)
	await wait_process_frames(1)
	assert_true(t.warning_label.visible)
	assert_eq(t.warning_label.text, ContentDB.text("warn_save_restored"))
	assert_true(t.continue_button.visible, "continua pelo backup")


## Controles visíveis que pegam o toque (STOP ou PASS: só IGNORE deixa passar para
## os irmãos de baixo), desenhados depois do botão (por cima dele) e cobrindo o
## centro dele. O toque nunca chegaria ao botão.
## Achado no tablet: a camada do painel de confirmação engolia os toques do título.
func _blockers(root: Node, button: Control) -> Array:
	var order: Array[Control] = []
	_collect(root, order)
	var center := button.get_global_rect().get_center()
	var after := false
	var found := []
	for c in order:
		if c == button:
			after = true
			continue
		if not after or c.is_ancestor_of(button) or button.is_ancestor_of(c):
			continue
		if c.is_visible_in_tree() and c.mouse_filter != Control.MOUSE_FILTER_IGNORE \
				and c.get_global_rect().has_point(center):
			found.append(c)
	return found


func _collect(n: Node, out: Array[Control]) -> void:
	if n is Control:
		out.append(n)
	for child in n.get_children():
		_collect(child, out)


func test_nada_cobre_os_botoes_do_titulo() -> void:
	SaveManager.save_game(SaveData.build("house", Vector2i(5, 7), "up", [], 60))
	var t: TitleScreen = TITLE.instantiate()
	add_child_autofree(t)
	await wait_process_frames(2)
	for b in [t.continue_button, t.new_button]:
		assert_eq(_blockers(t, b), [], "nada por cima de %s" % b.text)
	assert_true(t.continue_button.is_visible_in_tree(), "Continuar aparece")
	t._on_new_pressed()
	await wait_process_frames(1)
	assert_true(t.confirm_panel.visible)
	for b in [t.confirm_yes, t.confirm_no]:
		assert_eq(_blockers(t, b), [], "nada por cima de %s" % b.text)


func test_nada_cobre_os_botoes_do_menu() -> void:
	await _open_world()
	await wait_until(func() -> bool: return not world._busy, 3)
	assert_true(world.open_menu(), "o menu abriu")
	await wait_process_frames(2)
	assert_true(world.pause_menu.resume_button.is_visible_in_tree())
	for b in [world.pause_menu.resume_button, world.pause_menu.save_button, world.pause_menu.title_button]:
		assert_eq(_blockers(world.pause_menu, b), [], "nada por cima de %s" % b.text)


# --- troca de cena (registrada, sem sair da cena do GUT) -------------------

func test_voltar_ao_titulo_salva_antes() -> void:
	await _open_world()
	await wait_until(func() -> bool: return not world._busy, 3)
	SaveManager.delete_save()
	var went := []
	world.change_scene = func(path: String) -> void: went.append(path)
	assert_true(world.open_menu())
	world.pause_menu.title_button.pressed.emit()
	assert_true(SaveManager.has_save(), "salvou antes de sair")
	assert_eq(went, [World.TITLE_SCENE])


func test_novo_jogo_so_substitui_o_save_ao_gravar() -> void:
	SaveManager.save_game(SaveData.build("house", Vector2i(5, 7), "up", ["house_key"], 600))
	var t: TitleScreen = TITLE.instantiate()
	var went := []
	t.change_scene = func(path: String) -> void: went.append(path)
	add_child_autofree(t)
	await wait_process_frames(1)
	t._on_new_pressed()
	t.confirm_yes.pressed.emit()
	assert_eq(went, [TitleScreen.WORLD_SCENE])
	assert_eq(SaveManager.load_game()["map"], "house", "o save antigo continua até o jogo novo gravar")
	assert_false(GameState.has_flag("house_key"), "o jogo novo começa do zero")
	await _open_world()
	assert_eq(SaveManager.load_game()["map"], "village", "a 1ª gravação do jogo novo substitui")


func test_continuar_leva_o_save_para_o_mundo() -> void:
	SaveManager.save_game(SaveData.build("house", Vector2i(5, 7), "up", ["house_key"], 600))
	var t: TitleScreen = TITLE.instantiate()
	var went := []
	t.change_scene = func(path: String) -> void: went.append(path)
	add_child_autofree(t)
	await wait_process_frames(1)
	t.continue_button.pressed.emit()
	assert_eq(went, [TitleScreen.WORLD_SCENE])
	assert_eq(GameState.pending_save.get("map"), "house")


func test_voltar_do_android_fecha_a_confirmacao() -> void:
	SaveManager.save_game(SaveData.build("house", Vector2i(5, 7), "up", [], 60))
	var old_quit: Callable = GameInput.quit_game
	var quits := [0]
	GameInput.quit_game = func() -> void: quits[0] += 1
	var t: TitleScreen = TITLE.instantiate()
	add_child_autofree(t)
	await wait_process_frames(1)
	t._on_new_pressed()
	assert_true(GameInput.handle_back())
	assert_false(t.confirm_panel.visible, "o Voltar fechou a confirmação")
	assert_true(GameInput.handle_back(), "o Voltar duplicado é ignorado")
	assert_eq(quits[0], 0, "não sai do jogo")
	GameInput.quit_game = old_quit


# --- M7-01: guardas do salvamento e do Voltar ---------------------------------

func _ready_world() -> void:
	await _open_world()
	await wait_until(func() -> bool: return not world._busy, 3)


func test_nao_salva_com_dialogo_aberto() -> void:
	await _ready_world()
	await _place(Vector2i(16, 6), F.RIGHT)
	SaveManager.delete_save()
	assert_true(world.try_interact())
	assert_false(world.save_now())
	assert_false(SaveManager.has_save())


func test_nao_salva_com_desafio_aberto() -> void:
	await _ready_world()
	SaveManager.delete_save()
	assert_true(world.open_challenge("lg.tutorial.sequencia.001"))
	assert_false(world.save_now())
	assert_false(SaveManager.has_save())


func test_nao_salva_nem_sai_do_jogo_na_transicao() -> void:
	await _ready_world()
	SaveManager.delete_save()
	var old_quit: Callable = GameInput.quit_game
	var quits := [0]
	GameInput.quit_game = func() -> void: quits[0] += 1
	world._on_door_entered("village", "start")
	assert_true(world._busy, "em transição")
	assert_false(world.save_now(), "não salva na transição")
	assert_true(GameInput.handle_back(), "o Voltar na transição é consumido")
	assert_eq(quits[0], 0, "não sai do jogo")
	assert_false(world.pause_menu.is_open(), "nem abre o menu")
	GameInput.quit_game = old_quit
	await wait_for_signal(EventBus.map_loaded, 3)


func test_tempo_de_jogo_para_com_o_menu() -> void:
	await _ready_world()
	world.open_menu()
	var t := GameState.play_seconds
	await wait_seconds(0.3)
	assert_eq(GameState.play_seconds, t, "parado com o menu")
	world.pause_menu.resume_button.pressed.emit()
	await wait_seconds(0.3)
	assert_gt(GameState.play_seconds, t, "volta a contar")


## M7-04: a conversa que muda flag e abre desafio salva a flag antes do desafio.
func test_conversa_com_flag_e_desafio_salva_a_flag() -> void:
	await _ready_world()
	SaveManager.delete_save()
	world._on_dialogue_finished([{"set_flag": "house_key"}, {"start_challenge": "lg.tutorial.sequencia.001"}])
	assert_true(SaveManager.has_save())
	assert_has(SaveManager.load_game()["flags"], "house_key")
	await wait_process_frames(2)
	assert_true(world.challenge_screen.is_open(), "o desafio abre depois")


## M7-03: com um save de versão mais nova, Salvar explica que nada é gravado.
func test_salvar_com_save_de_versao_mais_nova() -> void:
	await _ready_world()
	SaveManager.read_only = true
	world.open_menu()
	world.pause_menu.save_button.pressed.emit()
	assert_eq(world.pause_menu.notice.text, ContentDB.text("save_read_only"))
	SaveManager.read_only = false


## M7-06: Z aciona o botão com foco (título e menu), como Enter.
func test_z_aciona_botao() -> void:
	var z := InputEventKey.new()
	z.physical_keycode = KEY_Z
	z.pressed = true
	assert_true(z.is_action("ui_accept"))


# --- M8B-02: a conclusão não depende do Continuar ---------------------------------------------

func test_acertar_salva_antes_de_fechar_o_desafio() -> void:
	await _ready_world()
	SaveManager.delete_save()
	var id := "lg.tutorial.sequencia.001"
	assert_true(world.open_challenge(id))
	await wait_process_frames(2)
	var c := ContentDB.get_challenge(id)
	var answer: Dictionary = c["answer"].duplicate()
	answer.erase("alternatives")
	world.challenge_screen.choose(answer)
	await wait_process_frames(1)
	assert_true(world.challenge_screen.is_open(), "a tela de acerto continua aberta")
	assert_true(SaveManager.has_save(), "já salvou, sem o Continuar")
	assert_has(SaveManager.load_game()["flags"], "done." + id, "com a conclusão")
	world.challenge_screen.close()


func test_resposta_errada_nao_salva() -> void:
	await _ready_world()
	SaveManager.delete_save()
	assert_true(world.open_challenge("lg.tutorial.sequencia.001"))
	await wait_process_frames(2)
	world.challenge_screen.choose({"option": "zzz"})
	await wait_process_frames(1)
	assert_false(SaveManager.has_save(), "errar não grava")
	world.challenge_screen.close()


func test_segundo_plano_salva() -> void:
	await _ready_world()
	await _place(Vector2i(5, 11), F.LEFT)
	for what in [Node.NOTIFICATION_APPLICATION_PAUSED, Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_WM_CLOSE_REQUEST]:
		SaveManager.delete_save()
		GameState.set_flag("teste.m8b02.%d" % [what])
		world.notification(what)
		assert_true(SaveManager.has_save(), "app em segundo plano salva (%d)" % [what])
		var data := SaveManager.load_game()
		assert_eq(data["cell"], [5.0, 11.0], "no lugar do herói (o JSON lê como float)")
		assert_has(data["flags"], "teste.m8b02.%d" % [what], "com o progresso do momento")


func test_segundo_plano_nao_salva_no_passo_nem_no_dialogo() -> void:
	await _ready_world()
	await _place(Vector2i(5, 11), F.LEFT)
	SaveManager.delete_save()
	world.player.mover.update(0.01, Vector2i.LEFT)
	assert_true(world.player.is_moving())
	world.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_false(SaveManager.has_save(), "no meio do passo não grava")
	await wait_until(func() -> bool: return not world.player.is_moving(), 2)
	await _place(Vector2i(16, 6), F.RIGHT)
	SaveManager.delete_save()
	assert_true(world.try_interact())
	world.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_false(SaveManager.has_save(), "com diálogo aberto não grava")


func test_segundo_plano_somente_leitura_nao_grava() -> void:
	await _ready_world()
	SaveManager.delete_save()
	SaveManager.read_only = true
	world.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_false(SaveManager.has_save(), "save danificado (somente leitura): nada é gravado")
