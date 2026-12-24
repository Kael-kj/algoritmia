extends Node
## Capturas da Rota 1 para conferência visual (Módulo 10a; fora do jogo exportado).
## Uso (com janela): godot --path game res://tests/tools/shot_route.tscn -- <pasta> [largura altura]
## A passagem trancada, a chegada na rota, o Gabriel andando, a fala, o fim da
## cena, a placa do fim e a volta para a vila.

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
	world.player.teleport(MapData.cell_center(Vector2i(28, 10)), MovementMath.Facing.RIGHT)
	await _frames(2)
	world.try_interact()
	await get_tree().create_timer(1.2).timeout
	_shot("1_passagem_trancada")
	while world.dialogue_box.is_open():
		world.dialogue_box.advance()
		await _frames(2)
	GameState.apply_actions([{"open_door": "route_1"}])
	await _frames(2)
	Input.action_press("move_right")
	await EventBus.map_loaded
	Input.action_release("move_right")
	await get_tree().create_timer(0.5).timeout
	_shot("2_chegada_gabriel_andando")
	while not world.dialogue_box.is_open():
		await _frames(1)
	await get_tree().create_timer(1.5).timeout
	_shot("3_fala_do_gabriel")
	while world.event_player.running:
		if world.dialogue_box.is_open():
			world.dialogue_box.advance()
		await _frames(2)
	await get_tree().create_timer(0.3).timeout
	_shot("4_fim_da_cena")
	world.player.teleport(MapData.cell_center(Vector2i(21, 6)), MovementMath.Facing.RIGHT)
	await _frames(2)
	world.try_interact()
	await get_tree().create_timer(1.5).timeout
	_shot("5_placa_do_fim")
	while world.dialogue_box.is_open():
		world.dialogue_box.advance()
		await _frames(2)
	world.player.teleport(MapData.cell_center(Vector2i(1, 6)), MovementMath.Facing.LEFT)
	await _frames(2)
	Input.action_press("move_left")
	await EventBus.map_loaded
	Input.action_release("move_left")
	await get_tree().create_timer(0.6).timeout
	_shot("6_volta_na_vila")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png(out.path_join("route_%s.png" % name))
