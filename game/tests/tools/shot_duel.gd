extends Node
## Capturas do duelo para conferência visual (Módulo 9; fora do jogo exportado).
## Uso (com janela): godot --path game res://tests/tools/shot_duel.tscn -- <pasta> [largura altura]
## A Lia vê o herói (alerta), o desafio, a tela do duelo, um golpe certo, um erro
## com a explicação, a dica, a vitória; a guardiã sem fuga.

const WORLD := preload("res://scenes/world/world.tscn")

var world
var out := ""


func _ready() -> void:
	SaveSandbox.enter()
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else OS.get_user_data_dir()
	if args.size() >= 3:
		DisplayServer.window_set_size(Vector2i(int(args[1]), int(args[2])))
	world = WORLD.instantiate()
	add_child(world)
	await EventBus.map_loaded
	world.challenge_screen.shuffle = false
	world.player.teleport(MapData.cell_center(Vector2i(22, 10)), MovementMath.Facing.LEFT)
	await _frames(2)
	Input.action_press("move_left")
	await get_tree().create_timer(0.5).timeout
	Input.action_release("move_left")
	await get_tree().create_timer(0.15).timeout
	_shot("1_alerta")
	while not world.dialogue_box.is_open():
		await _frames(1)
	await get_tree().create_timer(1.5).timeout
	_shot("2_desafio")
	while world.dialogue_box.is_open():
		world.dialogue_box.advance()
		await _frames(2)
	await _frames(4)
	var ds: DuelScreen = world.duel_screen
	_shot("3_duelo")
	await _strike(ds, true)
	_shot("4_golpe_certo")
	ds.program()
	await _frames(3)
	world.challenge_screen.choose({"option": "d"})
	await _frames(3)
	_shot("5_erro_explicacao")
	world.challenge_screen.close()
	await get_tree().create_timer(0.6).timeout
	ds.hint()
	await get_tree().create_timer(0.6).timeout
	_shot("6_dica")
	ds.rules.rival = 4
	await _strike(ds, true)
	_shot("7_vitoria")
	ds.close()
	await _frames(3)
	await get_tree().create_timer(1.5).timeout
	_shot("8_fala_final")
	get_tree().quit()


func _strike(ds: DuelScreen, right: bool) -> void:
	var c := ContentDB.get_challenge(ds.rules.current_challenge())
	ds.program()
	await _frames(3)
	world.challenge_screen.choose(c["answer"] if right else {"option": "d"})
	await _frames(3)
	world.challenge_screen.close()
	await get_tree().create_timer(0.6).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(step: String) -> void:
	var path := out.path_join("duel_%s.png" % [step])
	get_viewport().get_texture().get_image().save_png(path)
	print("captura: ", path)
