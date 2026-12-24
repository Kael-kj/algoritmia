extends GutTest
## Módulo 10b: o menu de pausa com Selos, Conquistas e Diário em 480×270 (janela
## 960×540, escala 2), com cliques de verdade e o Voltar; as conquistas e o
## diário ganhos uma vez só, também depois de carregar.

const WORLD := preload("res://scenes/world/world.tscn")
const SCALE := 2.0

var world: World
var menu: PauseMenu
var _old_size := Vector2i.ZERO
var _gut_layer: CanvasLayer
var _saved_journey: Dictionary


func before_all() -> void:
	SaveSandbox.enter()


func before_each() -> void:
	GameState.reset()
	SaveManager.delete_save()
	_saved_journey = ContentDB._journey.duplicate(true)
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer:
		_gut_layer.visible = false
	_old_size = get_tree().root.size
	get_tree().root.size = Vector2i(960, 540)


func after_each() -> void:
	ContentDB._journey = _saved_journey
	if _gut_layer:
		_gut_layer.visible = true
	get_tree().root.size = _old_size
	SaveManager.delete_save()


func _open(save := {}) -> void:
	GameState.pending_save = save
	world = WORLD.instantiate()
	add_child_autofree(world)
	await wait_for_signal(EventBus.map_loaded, 3)
	menu = world.pause_menu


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
	await wait_process_frames(2)


## Espera o HUD mostrar [param text] (o nome do mapa sai antes), até 6 s.
func _until_shown(text: String) -> void:
	var t := 0.0
	while world.hud.map_title.text != text and t < 6.0:
		await wait_seconds(0.1)
		t += 0.1


## Espera o intervalo do Voltar duplo do Android passar.
func _settle() -> void:
	await wait_seconds(GameInput.BACK_DEBOUNCE_MSEC / 1000.0 + 0.05)


func _view() -> Rect2:
	return Rect2(Vector2.ZERO, world.get_viewport().get_visible_rect().size)


func _inside(c: Control) -> bool:
	return _view().grow(0.5).encloses(c.get_global_rect())


func _open_menu() -> void:
	assert_true(world.open_menu(), "o menu abriu")
	await wait_process_frames(2)
	await _settle()


# --- menu ---------------------------------------------------------------------

func test_menu_tem_seis_botoes_a_vista() -> void:
	await _open()
	await _open_menu()
	var buttons := [menu.resume_button, menu.seals_button, menu.achievements_button,
		menu.journal_button, menu.save_button, menu.title_button]
	for b: Button in buttons:
		assert_true(b.is_visible_in_tree(), b.text)
		assert_true(_inside(b), b.text + " dentro da tela")
		assert_gte(b.size.y, float(ChallengeWidget.BUTTON_HEIGHT), b.text + " ≥ 48 pt")
	assert_eq(menu.seals_button.get_parent(), menu.resume_button.get_parent(), "grade de 2 colunas")
	assert_eq((menu.resume_button.get_parent() as GridContainer).columns, 2)


# --- Selos --------------------------------------------------------------------

func test_selos_refletem_o_save_com_cliques() -> void:
	await _open(SaveData.build("village", Vector2i(14, 12), "down", ["seal.1"], 0, 0))
	await _open_menu()
	await _click(menu.seals_button)
	var s := menu.seals_screen
	assert_true(s.is_visible_in_tree(), "a tela abriu")
	assert_false(menu._panel.visible, "o menu some por baixo")
	assert_true(_inside(s), "cabe em 480×270")
	var seals := ContentDB.seals()
	assert_eq(s.grid.get_child_count(), 8)
	var one := s.grid.get_child(0)
	assert_eq(one.get_node("Name").text, seals[0]["name"], "Selo 1 ganho: nome")
	assert_eq(one.get_node("Concept").text, seals[0]["concept"])
	var two := s.grid.get_child(1)
	assert_eq(two.get_node("Concept").text, ContentDB.text("journey_locked"), "Selo 2 falta: ?")
	assert_false(seals[1]["name"] in two.get_node("Name").text, "o nome do que falta não aparece")
	assert_gte(s.back_button.size.y, float(ChallengeWidget.BUTTON_HEIGHT))
	await _click(s.back_button)
	assert_false(s.visible, "Voltar fecha a tela")
	assert_true(menu.is_open(), "e volta ao menu")
	assert_true(menu._panel.visible)


func test_pior_caso_dos_selos_cabe() -> void:
	for s in ContentDB._journey["seals"]:
		s["name"] = "W".repeat(JourneyData.MAX_SEAL_NAME)
		s["concept"] = "W".repeat(JourneyData.MAX_CONCEPT)
	var flags := []
	for n in range(1, 9):
		flags.append("seal.%d" % n)
	await _open(SaveData.build("village", Vector2i(14, 12), "down", flags, 0, 0))
	await _open_menu()
	menu.open_screen(menu.seals_screen)
	await wait_process_frames(3)
	var s := menu.seals_screen
	assert_true(_inside(s), "a tela inteira cabe")
	assert_true(_inside(s.back_button), "Voltar à vista")
	for slot: Control in s.grid.get_children():
		assert_true(_inside(slot), slot.name)
		for l in [slot.get_node("Name"), slot.get_node("Concept")]:
			assert_lte(l.get_combined_minimum_size().x, s.SLOT.x + 0.5, "%s %s não estoura" % [slot.name, l.name])


# --- Conquistas ---------------------------------------------------------------

func test_conquistas_mostram_so_o_nome_das_que_faltam() -> void:
	await _open(SaveData.build("village", Vector2i(14, 12), "down", ["ach.primeiro_desafio"], 0, 0))
	await _open_menu()
	await _click(menu.achievements_button)
	var list := menu.achievements_screen.list
	var got := list.get_node("Ach_primeiro_desafio")
	var miss := list.get_node("Ach_primeiro_duelo")
	var data := {}
	for a in ContentDB.achievements():
		data[a["id"]] = a
	assert_eq(got.get_node("Description").text, data["primeiro_desafio"]["description"])
	assert_eq(miss.get_node("Name").text, data["primeiro_duelo"]["name"], "o nome aparece")
	assert_eq(miss.get_node("Description").text, ContentDB.text("journey_locked"), "a forma de conseguir, não")
	assert_true(_inside(menu.achievements_screen))
	assert_true(_inside(menu.achievements_screen.back_button))


func test_conquista_ganha_uma_vez_e_o_aviso_nao_volta_depois_de_carregar() -> void:
	await _open()
	GameState.mark_done("lg.tutorial.sequencia.001")
	await wait_process_frames(2)
	assert_true(GameState.has_flag("ach.primeiro_desafio"), "ganhou")
	var notice := ContentDB.text("ach_notice") % ["Primeiro passo"]
	assert_true(notice in world.journey_watcher.pending or world.hud.map_title.text == notice, "aviso na fila")
	await _until_shown(notice)
	assert_eq(world.hud.map_title.text, notice, "o aviso aparece com o herói livre (depois do nome do mapa)")
	GameState.mark_done("lg.tutorial.ordem.001")
	await wait_process_frames(2)
	assert_false(notice in world.journey_watcher.pending, "não repete com outro desafio")
	assert_true(world.save_now())
	world.free()
	GameState.reset()
	await _open(SaveManager.load_game())
	await wait_process_frames(3)
	assert_true(GameState.has_flag("ach.primeiro_desafio"), "continua ganha")
	assert_eq(world.journey_watcher.pending, [], "nenhum aviso depois de carregar")


func test_progresso_antigo_ganha_sem_aviso_ao_carregar() -> void:
	var old := ["seal.1", "duel.won.iris_vila", "done.lg.tutorial.caminho.001"]
	await _open(SaveData.build("village", Vector2i(14, 12), "down", old, 0, 0))
	await wait_process_frames(2)
	for f in ["ach.primeiro_selo", "ach.primeiro_duelo", "ach.primeiro_desafio", "journal.sequencia"]:
		assert_true(GameState.has_flag(f), f)
	assert_eq(world.journey_watcher.pending, [], "sem enxurrada de avisos de algo antigo")


func test_aviso_espera_o_menu_fechar() -> void:
	await _open()
	await _open_menu()
	GameState.mark_done("lg.tutorial.sequencia.001")
	await wait_seconds(0.3)
	assert_gt(world.journey_watcher.pending.size(), 0, "com o menu aberto, o aviso espera")
	menu.close()
	await wait_seconds(0.3)
	assert_eq(world.journey_watcher.pending.size(), 1, "saiu um aviso (o outro espera o letreiro)")


func test_conquista_ganha_entra_no_save_da_hora() -> void:
	await _open()
	GameState.mark_done("lg.tutorial.sequencia.001")
	assert_true(world.save_now(), "salva no mesmo quadro, antes do observador rodar")
	assert_true("ach.primeiro_desafio" in SaveManager.load_game()["flags"])


# --- Diário -------------------------------------------------------------------

func test_diario_libera_e_abre_a_entrada_com_realce() -> void:
	await _open()
	GameState.mark_done("lg.tutorial.caminho.001")
	await wait_process_frames(2)
	assert_true(GameState.has_flag("journal.sequencia"))
	assert_true(ContentDB.text("journal_notice") % ["Sequência"] in world.journey_watcher.pending \
		or world.hud.map_title.text == ContentDB.text("journal_notice") % ["Sequência"])
	await wait_seconds(0.1)
	await _open_menu()
	await _click(menu.journal_button)
	var j := menu.journal_screen
	var seq: Button = j.list.get_node("Entry_sequencia")
	var rep: Button = j.list.get_node("Entry_repeticao")
	assert_false(seq.disabled)
	assert_true(rep.disabled, "a que falta fica fechada")
	assert_eq(rep.text, ContentDB.text("journey_locked"))
	await _click(seq)
	assert_true(j.is_detail_open(), "o toque abre a entrada")
	assert_true("[color=" in j.detail_code.text, "o exemplo tem o realce")
	assert_true(_inside(j) and _inside(j.back_button))
	await _click(j.back_button)
	assert_false(j.is_detail_open(), "Voltar volta para a lista")
	assert_true(j.visible)
	await _click(j.back_button)
	assert_false(j.visible, "Voltar de novo fecha a tela")
	assert_true(menu.is_open())


func test_pior_caso_do_diario_cabe() -> void:
	var e: Dictionary = ContentDB._journey["journal"][0]
	e["title"] = "W".repeat(JourneyData.MAX_TITLE)
	e["text"] = ("palavra ").repeat(JourneyData.MAX_JOURNAL_TEXT / 8).strip_edges()
	e["example"] = "\n".join(Array(range(JourneyData.MAX_EXAMPLE_LINES)).map(func(_i): return "W".repeat(60)))
	await _open(SaveData.build("village", Vector2i(14, 12), "down", ["journal." + e["id"]], 0, 0))
	await _open_menu()
	menu.open_screen(menu.journal_screen)
	menu.journal_screen.open_entry(e)
	await wait_process_frames(3)
	var j := menu.journal_screen
	assert_true(_inside(j), "a tela cabe")
	assert_true(_inside(j.back_button), "Voltar à vista")
	assert_lte(j.title_label.get_combined_minimum_size().x, j.size.x, "título cabe")
	assert_lte(j.detail_code.get_content_width(), j.size.x - 16, "linha de 60 caracteres cabe")


# --- Voltar do Android e Esc ----------------------------------------------------

func test_voltar_duplo_do_android_fecha_so_a_tela() -> void:
	await _open()
	await _open_menu()
	await _click(menu.seals_button)
	menu.back()
	menu.back()  # o mesmo Voltar chega duas vezes
	await wait_process_frames(1)
	assert_false(menu.seals_screen.visible, "a tela fechou")
	assert_true(menu.is_open(), "o menu continua")
	await _settle()
	menu.back()
	assert_false(menu.is_open(), "o próximo Voltar fecha o menu")


func test_esc_volta_da_tela_para_o_menu() -> void:
	await _open()
	await _open_menu()
	await _click(menu.achievements_button)
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait_process_frames(2)
	assert_false(menu.achievements_screen.visible)
	assert_true(menu.is_open())


func test_aviso_nao_visto_volta_depois_de_fechar_o_app() -> void:
	# M10B-01: o app fecha com o aviso na fila (tela de acerto aberta).
	await _open()
	GameState.mark_done("lg.tutorial.sequencia.001")
	assert_true(world.save_now(true), "o save da hora (M8B-02)")
	world.free()
	GameState.reset()
	await _open(SaveManager.load_game())
	var notice := ContentDB.text("ach_notice") % ["Primeiro passo"]
	assert_true(notice in world.journey_watcher.pending, "o aviso volta para a fila")
	await _until_shown(notice)
	assert_eq(world.hud.map_title.text, notice, "e aparece")
	assert_true(GameState.has_flag("ach_seen.primeiro_desafio"), "marcado como visto")
	assert_true("ach_seen.primeiro_desafio" in SaveManager.load_game()["flags"], "visto já vai no save")
	world.free()
	GameState.reset()
	await _open(SaveManager.load_game())
	assert_eq(world.journey_watcher.pending, [], "visto não volta")


func test_aviso_espera_o_heroi_parar() -> void:
	# M10B-03: com o herói andando o save recusa, e o "visto" não iria para o disco.
	await _open(SaveData.build("village", Vector2i(24, 10), "left", [], 0, 0))
	await _until_idle()
	Input.action_press("move_left")
	await wait_process_frames(4)
	GameState.mark_done("lg.tutorial.sequencia.001")
	await wait_process_frames(3)
	var moving := world.player.is_moving()
	var shown := GameState.has_flag("ach_seen.primeiro_desafio")
	Input.action_release("move_left")
	assert_true(moving, "o herói estava andando")
	assert_false(shown, "o aviso esperou")
	await _until_shown(ContentDB.text("ach_notice") % ["Primeiro passo"])
	assert_true("ach_seen.primeiro_desafio" in SaveManager.load_game()["flags"], "parado: visto vai no save")


## Espera o letreiro do nome do mapa sair.
func _until_idle() -> void:
	var t := 0.0
	while world.hud.title_busy() and t < 6.0:
		await wait_seconds(0.1)
		t += 0.1
