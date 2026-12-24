extends Node
## Capturas do menu da jornada para conferência visual (Módulo 10b; fora do jogo
## exportado). Uso (com janela): godot --path game res://tests/tools/shot_journey.tscn -- <pasta> [largura altura]
## O menu, os Selos (1 ganho), as Conquistas, a lista do Diário, uma entrada e o
## aviso de conquista no HUD.

const WORLD := preload("res://scenes/world/world.tscn")

var world
var out := ""


func _ready() -> void:
	SaveSandbox.enter()
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else OS.get_user_data_dir()
	if args.size() >= 3:
		DisplayServer.window_set_size(Vector2i(int(args[1]), int(args[2])))
	GameState.pending_save = SaveData.build("village", Vector2i(14, 12), "down",
		["seal.1", "duel.won.iris_vila", "done.lg.tutorial.caminho.001", "done.lg.tutorial.chaves.001",
		"done.lg.tutorial.desvio.001"], 0, 300)
	world = WORLD.instantiate()
	add_child(world)
	await EventBus.map_loaded
	await get_tree().create_timer(3.0).timeout
	world.open_menu()
	await get_tree().create_timer(0.4).timeout
	_shot("1_menu")
	var m: PauseMenu = world.pause_menu
	m.open_screen(m.seals_screen)
	await _frames(3)
	_shot("2_selos")
	m.seals_screen.back()
	m.open_screen(m.achievements_screen)
	await _frames(3)
	_shot("3_conquistas")
	m.achievements_screen.back()
	m.open_screen(m.journal_screen)
	await _frames(3)
	_shot("4_diario_lista")
	m.journal_screen.open_entry(ContentDB.journal_entries()[2])
	await _frames(3)
	_shot("5_diario_entrada")
	m.journal_screen.back()
	m.journal_screen.back()
	m.close()
	GameState.mark_done("lg.tutorial.ordem.001")
	GameState.mark_done("lg.tutorial.ate_chegar.001")
	await get_tree().create_timer(0.8).timeout
	_shot("6_aviso")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
