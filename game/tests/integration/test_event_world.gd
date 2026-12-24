extends GutTest
## Módulo 10a: eventos de história e a Rota 1 no mundo real, com teclas de verdade:
## porta trancada até a Mestra Íris, cena de entrada que roda uma vez, ida e
## volta pelo mesmo ponto, NPC com condição, evento de tile e duelo numa cena.

const WORLD := preload("res://scenes/world/world.tscn")
const F := MovementMath.Facing
const ROUTE_EXIT := Vector2i(28, 10)   # vila, ao lado da passagem
const FROM_VILLAGE := Vector2i(1, 6)   # rota, ao lado da volta

var world
var _saved_events: Dictionary


func before_all() -> void:
	SaveSandbox.enter()


func before_each() -> void:
	GameState.reset()
	SaveManager.delete_save()
	_saved_events = ContentDB._events.duplicate(true)
	await _open()


func after_each() -> void:
	ContentDB._events = _saved_events
	for action in ["move_up", "move_down", "move_left", "move_right", "run"]:
		Input.action_release(action)


func _open(save := {}) -> void:
	GameState.pending_save = save
	world = WORLD.instantiate()
	add_child_autofree(world)
	world.duel_screen.start_index = 0  # ordem fixa nos testes (a revanche sorteia)
	world.challenge_screen.shuffle = false
	await wait_for_signal(EventBus.map_loaded, 3)


func _place(cell: Vector2i, facing: F) -> void:
	world.player.teleport(MapData.cell_center(cell), facing)
	await wait_process_frames(1)


func _hold(action: String, seconds: float) -> void:
	Input.action_press(action)
	await wait_seconds(seconds)
	Input.action_release(action)
	await wait_seconds(GridMover.STEP_TIME + 0.05)


func _talk_to_end() -> void:
	for i in 80:
		if not world.dialogue_box.is_open():
			return
		await wait_process_frames(1)
		world.dialogue_box.advance()


func _wait_until(cond: Callable, seconds := 5.0) -> bool:
	var t := 0.0
	while not cond.call() and t < seconds:
		await wait_process_frames(1)
		t += get_process_delta_time()
	return cond.call()


## Vai da vila para a rota pela passagem (já aberta), andando com a tecla.
func _go_to_route() -> void:
	await _place(ROUTE_EXIT, F.RIGHT)
	Input.action_press("move_right")
	await wait_for_signal(EventBus.map_loaded, 3)
	Input.action_release("move_right")
	assert_eq(world.current.id, "route_1")


## Deixa a cena de entrada (se houver) chegar ao fim, passando as falas.
func _finish_event() -> void:
	for i in 200:
		if not world.event_player.running:
			return
		if world.dialogue_box.is_open():
			world.dialogue_box.advance()
		await wait_process_frames(1)


func test_passagem_trancada_ate_a_mestra_iris() -> void:
	await _place(ROUTE_EXIT, F.RIGHT)
	await _hold("move_right", 0.3)
	assert_eq(world.player.cell(), ROUTE_EXIT, "trancada: não passa")
	assert_true(world.try_interact())
	assert_eq(world.dialogue_box.text_label.text, world.dialogues.dialogues["route_locked"][0]["lines"][0]["text"])
	await _talk_to_end()
	GameState.apply_actions([{"open_door": "route_1"}])  # o on_win da Íris
	await wait_process_frames(1)
	await _go_to_route()


func test_cena_de_entrada_roda_uma_vez_e_a_volta_preserva_o_ponto() -> void:
	GameState.apply_actions([{"open_door": "route_1"}])
	await _go_to_route()
	assert_eq(world.player.cell(), FROM_VILLAGE)
	assert_true(world.event_player.running, "a cena começa ao entrar")
	assert_false(world.player.controls_enabled, "sem andar na cena")
	assert_false(world.save_now(), "sem salvar na cena")
	assert_false(world.open_menu(), "sem menu na cena")
	assert_true(await _wait_until(func(): return world.dialogue_box.is_open()), "o Gabriel chega e fala")
	assert_eq(world.cell_of(world.npc("gabriel")), Vector2i(2, 6), "andou até o lado do herói")
	assert_eq(world.player.facing, F.RIGHT, "o herói virou para ele")
	# Fecha a fala: a cena segue (o Gabriel sai do caminho) com os controles presos.
	await _talk_to_end()
	await wait_process_frames(2)
	assert_true(world.event_player.running, "a cena continua depois da fala")
	assert_false(world.player.controls_enabled, "controles presos até o fim da cena")
	await _finish_event()
	assert_true(GameState.has_flag("event.gabriel_rota"))
	assert_true(GameState.has_flag("rota_1_conselho"))
	assert_eq(world.cell_of(world.npc("gabriel")), Vector2i(2, 4), "saiu do caminho")
	assert_true(world.player.controls_enabled)
	assert_true("event.gabriel_rota" in SaveManager.load_game()["flags"], "salvou no fim da cena")
	# Volta para a vila: chega ao lado da passagem, olhando para dentro da vila.
	Input.action_press("move_left")
	await wait_for_signal(EventBus.map_loaded, 3)
	Input.action_release("move_left")
	assert_eq(world.current.id, "village")
	assert_eq(world.player.cell(), ROUTE_EXIT, "volta pelo mesmo ponto")
	assert_eq(world.player.facing, F.LEFT, "olhando para a vila")
	# De novo para a rota: sem cena e sem o Gabriel (NPC com condição).
	await _go_to_route()
	assert_eq(world.player.cell(), FROM_VILLAGE)
	assert_eq(world.player.facing, F.RIGHT, "olhando para dentro da rota")
	await wait_process_frames(3)
	assert_false(world.event_player.running, "a cena não se repete")
	assert_null(world.npc("gabriel"), "o Gabriel voltou para a vila")
	assert_true(world.player.controls_enabled)


func test_cena_nao_se_repete_depois_de_carregar() -> void:
	GameState.apply_actions([{"open_door": "route_1"}])
	await _go_to_route()
	await _finish_event()
	var data := SaveManager.load_game()
	world.queue_free()
	GameState.reset()
	await _open(data)
	assert_eq(world.current.id, "route_1")
	await wait_process_frames(3)
	assert_false(world.event_player.running)
	assert_null(world.npc("gabriel"))


func test_fechar_no_meio_da_cena_faz_ela_recomecar() -> void:
	GameState.apply_actions([{"open_door": "route_1"}])
	await _go_to_route()
	assert_true(await _wait_until(func(): return world.dialogue_box.is_open()))
	# O app fecha aqui: o último save é o de antes da cena (ao entrar no mapa).
	var data := SaveManager.load_game()
	assert_false("event.gabriel_rota" in data["flags"])
	world.queue_free()
	GameState.reset()
	await _open(data)
	assert_true(world.event_player.running, "a cena recomeça")
	await _finish_event()
	assert_true(GameState.has_flag("event.gabriel_rota"))


func test_evento_de_tile() -> void:
	GameState.apply_actions([{"open_door": "route_1"}])
	await _go_to_route()
	await _finish_event()
	await _place(Vector2i(8, 6), F.RIGHT)
	Input.action_press("move_right")
	assert_true(await _wait_until(func(): return world.event_player.running), "pisou no tile da cena")
	Input.action_release("move_right")
	assert_eq(world.player.cell(), Vector2i(10, 6), "parou no tile")
	assert_true(await _wait_until(func(): return world.dialogue_box.is_open()))
	await _finish_event()
	assert_true(GameState.has_flag("event.rota_aviso"))
	# Passar de novo: nada.
	await _place(Vector2i(9, 6), F.RIGHT)
	await _hold("move_right", 0.2)
	assert_false(world.event_player.running)


func test_npc_parado_pelo_heroi_no_caminho() -> void:
	GameState.apply_actions([{"open_door": "route_1"}])
	await _go_to_route()
	await _finish_event()
	ContentDB._events["route_1"] = [EventData._normalize({"id": "teste_bloqueio", "map": "route_1",
		"trigger": {"step": [3, 4]}, "steps": [{"move": "gabriel", "path": ["right", "right", "right"]}]})]
	# O Gabriel está em (2, 4); o herói pisa em (3, 4), na frente dele.
	await _place(Vector2i(3, 5), F.UP)
	await _hold("move_up", 0.15)
	await _finish_event()
	assert_eq(world.cell_of(world.npc("gabriel")), Vector2i(2, 4), "não atravessa o herói")
	assert_true(GameState.has_flag("event.teste_bloqueio"), "a cena termina mesmo assim")
	assert_true(world.player.controls_enabled)


func test_duelo_numa_cena() -> void:
	GameState.apply_actions([{"open_door": "route_1"}])
	await _go_to_route()
	await _finish_event()
	ContentDB._events["route_1"] = [EventData._normalize({"id": "teste_duelo", "map": "route_1",
		"trigger": {"step": [5, 6]}, "steps": [{"duel": "caio"}, {"set_flag": "depois_do_duelo"}]})]
	await _place(Vector2i(4, 6), F.RIGHT)
	await _hold("move_right", 0.15)
	assert_true(await _wait_until(func(): return world.dialogue_box.is_open()), "o Caio desafia")
	await _talk_to_end()
	assert_true(await _wait_until(func(): return world.duel_screen.visible))
	var ds: DuelScreen = world.duel_screen
	ds.rules.rival = 1  # um acerto fecha o duelo
	var c := ContentDB.get_challenge(ds.rules.current_challenge())
	ds.program()
	await wait_process_frames(2)
	var answer: Dictionary = {"program": c["solution"]} if c.has("solution") else c["answer"].duplicate(true)
	answer.erase("alternatives")
	world.challenge_screen.choose(answer)
	world.challenge_screen.close()
	assert_true(await _wait_until(func(): return ds.continue_button.visible))
	ds.close()
	await wait_process_frames(2)
	await _talk_to_end()
	assert_true(await _wait_until(func(): return not world.event_player.running), "a cena segue depois do duelo")
	assert_true(GameState.has_flag("duel.won.caio_rota_1"))
	assert_true(GameState.has_flag("depois_do_duelo"))
	assert_true(GameState.has_flag("event.teste_duelo"))
	assert_true(world.player.controls_enabled)


func test_derrota_no_duelo_da_cena_interrompe() -> void:
	GameState.apply_actions([{"open_door": "route_1"}])
	await _go_to_route()
	await _finish_event()
	ContentDB._events["route_1"] = [EventData._normalize({"id": "teste_derrota", "map": "route_1",
		"trigger": {"step": [5, 6]}, "steps": [{"duel": "caio"}, {"set_flag": "depois_do_duelo"}]})]
	await _place(Vector2i(4, 6), F.RIGHT)
	await _hold("move_right", 0.15)
	assert_true(await _wait_until(func(): return world.dialogue_box.is_open()))
	await _talk_to_end()
	assert_true(await _wait_until(func(): return world.duel_screen.visible))
	var ds: DuelScreen = world.duel_screen
	ds.rules.hero = 1  # um golpe do Caio encerra
	ds.hint()
	assert_true(await _wait_until(func(): return ds.continue_button.visible))
	ds.close()
	await wait_process_frames(2)
	await _talk_to_end()
	await wait_for_signal(EventBus.map_loaded, 4)
	assert_false(world.event_player.running)
	assert_false(GameState.has_flag("event.teste_derrota"), "interrompida: roda de novo depois")
	assert_false(GameState.has_flag("depois_do_duelo"))
	assert_true(world.player.controls_enabled)


func test_chegar_por_porta_lateral_olha_para_dentro() -> void:
	# Sem tecla apertada: a direção vem só da porta ao lado do ponto de chegada.
	GameState.apply_actions([{"open_door": "route_1"}])
	GameState.set_flag("event.gabriel_rota")
	EventBus.door_entered.emit("route_1", "from_village")
	await wait_for_signal(EventBus.map_loaded, 3)
	assert_eq(world.player.facing, F.RIGHT, "porta à esquerda: olha para a direita")
	EventBus.door_entered.emit("village", "route_exit")
	await wait_for_signal(EventBus.map_loaded, 3)
	assert_eq(world.player.facing, F.LEFT, "porta à direita: olha para a esquerda")


func test_save_da_090_que_venceu_a_iris_passa_pela_rota() -> void:
	# M10A-01: a 0.9.0 ligava "route_1_open" na vitória; a 0.10.0 abre a porta.
	var old := SaveData.build("village", ROUTE_EXIT, "right",
		["duel.won.iris_vila", "seal.1", "route_1_open", "event.gabriel_rota", "rota_1_conselho"], 100, 60)
	world.queue_free()
	GameState.reset()
	await _open(old)
	assert_false(world.is_door_locked("route_1"), "a passagem abre ao carregar")
	Input.action_press("move_right")
	await wait_for_signal(EventBus.map_loaded, 3)
	Input.action_release("move_right")
	assert_eq(world.current.id, "route_1", "passou pela passagem")


func test_save_sem_a_vitoria_continua_trancado() -> void:
	# M10A-06: só a vitória reabre a passagem ao carregar.
	var save := SaveData.build("village", ROUTE_EXIT, "right", ["route_1_open"], 0, 0)
	world.queue_free()
	GameState.reset()
	await _open(save)
	assert_true(world.is_door_locked("route_1"), "sem vencer a Íris: trancada")
	Input.action_press("move_right")
	await wait_seconds(0.8)
	Input.action_release("move_right")
	assert_eq(world.current.id, "village", "continua na vila")


func test_reabre_so_as_portas_do_on_win() -> void:
	# M10A-07: flags do on_win não voltam a ligar ao carregar.
	var saved_duels: Dictionary = ContentDB._duels.duplicate(true)
	ContentDB._duels["teste_porta"] = {"on_win": [{"open_door": "porta_teste"}, {"set_flag": "flag_teste"}]}
	var save := SaveData.build("village", ROUTE_EXIT, "right", ["duel.won.teste_porta"], 0, 0)
	world.queue_free()
	GameState.reset()
	await _open(save)
	assert_true(GameState.is_door_open("porta_teste"), "a porta abre")
	assert_false(GameState.has_flag("flag_teste"), "a flag desligada continua desligada")
	ContentDB._duels = saved_duels
