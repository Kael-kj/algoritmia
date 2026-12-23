extends Node
## Capturas da tela de desafio para conferência visual (fora do jogo exportado).
## Uso (com janela, não headless):
##   godot --path game res://tests/tools/shot_challenge.tscn -- <pasta> [largura altura]
## Gera <pasta>/<id>_1_aberto.png, _2_erro_dica.png e _3_acerto.png.

const WORLD := preload("res://scenes/world/world.tscn")
const IDS := ["lg.tutorial.sequencia.001", "py.tutorial.print.001"]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else OS.get_user_data_dir()
	if args.size() >= 3:
		DisplayServer.window_set_size(Vector2i(int(args[1]), int(args[2])))
	var world = WORLD.instantiate()
	add_child(world)
	await EventBus.map_loaded
	EventBus.door_entered.emit("house", "entry")
	await EventBus.map_loaded
	var screen: ChallengeScreen = world.challenge_screen
	screen.shuffle = false
	for id in IDS:
		world.open_challenge(id)
		await _frames(3)
		_shot(out, id, "1_aberto")
		var right: String = screen.challenge["answer"]["option"]
		for o in ChoiceValidator.option_ids(screen.challenge):
			if o != right:
				screen.choose({"option": o})
				break
		screen.show_hint()
		await _frames(3)
		_shot(out, id, "2_erro_dica")
		screen.choose({"option": right})
		await _frames(3)
		_shot(out, id, "3_acerto")
		screen.close()
		await _frames(3)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(out: String, id: String, step: String) -> void:
	var path := out.path_join("%s_%s.png" % [id, step])
	get_viewport().get_texture().get_image().save_png(path)
	print("captura: ", path)
