extends GutTest
## Módulo 9: duelos no mundo real (vila), com teclas de verdade: a Lia vê o herói,
## anda até ele e desafia; vitória, derrota (descanso), fuga, guardião com Selo e
## o rival que não luta de novo (nem depois de salvar e carregar).

const WORLD := preload("res://scenes/world/world.tscn")
const F := MovementMath.Facing
const LIA_HOME := Vector2i(20, 8)   # olha para baixo, vê 4 tiles
const IRIS_HOME := Vector2i(22, 15)  # guardiã, olha para a esquerda

var world


func before_all() -> void:
	SaveSandbox.enter()


func before_each() -> void:
	GameState.reset()
	SaveManager.delete_save()
	await _open()


func after_each() -> void:
	for action in ["move_up", "move_down", "move_left", "move_right", "run"]:
		Input.action_release(action)


func _open(save := {}) -> void:
	GameState.pending_save = save
	world = WORLD.instantiate()
	add_child_autofree(world)
	world.duel_screen.start_index = 0  # ordem fixa nos testes (a revanche sorteia)
	world.challenge_screen.shuffle = false
	await wait_for_signal(EventBus.map_loaded, 3)


func _npc(id: String) -> Npc:
	return world.get_node("Map_village/Npc_" + id)


func _place(cell: Vector2i, facing: F) -> void:
	world.player.teleport(MapData.cell_center(cell), facing)
	await wait_process_frames(1)


func _hold(action: String, seconds: float) -> void:
	Input.action_press(action)
	await wait_seconds(seconds)
	Input.action_release(action)
	await wait_seconds(GridMover.STEP_TIME + 0.05)


func _talk_to_end() -> void:
	for i in 60:
		if not world.dialogue_box.is_open():
			return
		await wait_process_frames(1)
		world.dialogue_box.advance()


func _wait_until(cond: Callable, seconds := 4.0) -> bool:
	var t := 0.0
	while not cond.call() and t < seconds:
		await wait_process_frames(1)
		t += get_process_delta_time()
	return cond.call()


## A de frente para a Lia (ao lado dela): desafio → duelo aberto.
func _duel_lia() -> DuelScreen:
	await _place(LIA_HOME + Vector2i.RIGHT, F.LEFT)
	assert_true(world.try_interact(), "A na Lia")
	await _talk_to_end()
	await wait_process_frames(2)
	assert_true(world.duel_screen.visible, "duelo aberto")
	return world.duel_screen


## Programar e responder o desafio da vez (certo ou errado), até a barra parar.
func _strike(right: bool) -> void:
	var ds: DuelScreen = world.duel_screen
	var id := ds.rules.current_challenge()
	var c := ContentDB.get_challenge(id)
	ds.program()
	await wait_process_frames(2)
	assert_true(world.challenge_screen.is_open(), "golpe abre o desafio")
	assert_true(world.challenge_screen.duel_mode)
	var answer: Dictionary = {"program": c["solution"].duplicate(true)} if c.has("solution") \
		else c["answer"].duplicate(true)
	answer.erase("alternatives")
	if not right and answer.has("program"):
		answer["program"] = [{"do": "andar"}]
	elif not right:
		if answer.has("option"):
			answer["option"] = "d" if answer["option"] != "d" else "c"
		else:
			answer["order"].reverse()
	world.challenge_screen.choose(answer)
	assert_eq(world.challenge_screen.duel_outcome, "right" if right else "wrong")
	world.challenge_screen.close()
	await _settle()


## Espera o golpe terminar (a barra descer).
func _settle() -> void:
	await wait_process_frames(2)
	assert_true(await _wait_until(func(): return not world.duel_screen._busy), "golpe terminou")


func _finish_duel() -> void:
	world.duel_screen.close()
	await wait_process_frames(2)
	await _talk_to_end()
	await wait_seconds(Npc.STEP_TIME * 5 + 0.3)


func test_rival_ve_anda_e_desafia() -> void:
	await _place(Vector2i(22, 10), F.LEFT)
	await _hold("move_left", 0.6)
	assert_eq(world.player.cell(), Vector2i(20, 10), "parou no tile em que a Lia o vê")
	assert_true(await _wait_until(func(): return world.dialogue_box.is_open()), "a Lia desafia")
	assert_eq(_npc("lia").position, MapData.cell_center(Vector2i(20, 9)), "andou até o lado do herói")
	assert_eq(world.player.facing, F.UP, "o herói olha para ela")
	assert_false(world.player.controls_enabled)
	await _talk_to_end()
	await wait_process_frames(2)
	assert_true(world.duel_screen.visible)
	assert_true(world.duel_screen.flee_button.visible and not world.duel_screen.flee_button.disabled, "rival: dá para fugir")


func test_arvore_bloqueia_a_visao_e_de_lado_nao_ve() -> void:
	await _place(Vector2i(23, 9), F.LEFT)
	await _hold("move_left", 0.4)  # (22,9) e (21,9): ao lado da linha
	assert_false(world.dialogue_box.is_open())
	assert_eq(_npc("lia").position, MapData.cell_center(LIA_HOME))


func test_vitoria_da_experiencia_e_o_rival_nao_luta_de_novo() -> void:
	var ds := await _duel_lia()
	for i in 3:
		await _strike(true)  # 3 × 4 = 12
	assert_eq(ds.rules.state, DuelRules.State.WON)
	assert_true(ds.continue_button.visible)
	assert_false(ds.program_button.visible)
	await _finish_duel()
	assert_true(GameState.has_flag("duel.won.lia_vila"))
	assert_eq(GameState.xp, 30, "experiência do rival")
	assert_false(GameState.is_done("lg.tutorial.sequencia.001"), "acertar no duelo não conclui o desafio")
	assert_true(world.player.controls_enabled)
	assert_eq(_npc("lia").position, MapData.cell_center(LIA_HOME), "voltou para o lugar")
	# Passa pela frente dela: não desafia de novo.
	await _place(Vector2i(22, 10), F.LEFT)
	await _hold("move_left", 0.6)
	assert_ne(world.player.cell(), Vector2i(20, 10), "não para mais na linha de visão")
	assert_false(world.dialogue_box.is_open())
	# Conversa: só a fala depois da vitória.
	await _place(LIA_HOME + Vector2i.RIGHT, F.LEFT)
	assert_true(world.try_interact())
	await _talk_to_end()
	await wait_process_frames(2)
	assert_false(world.duel_screen.visible, "conversa sem duelo")
	# Salvar e carregar: continua vencida.
	assert_true(world.save_now())
	var data := SaveManager.load_game()
	assert_eq(int(data["xp"]), 30)
	world.queue_free()
	GameState.reset()
	await _open(data)
	assert_eq(GameState.xp, 30)
	await _place(Vector2i(22, 10), F.LEFT)
	await _hold("move_left", 0.6)
	assert_false(world.dialogue_box.is_open(), "depois de carregar, também não")



func test_vitoria_fica_salva_ja_na_fala_final() -> void:
	# M9-03: fechar o app na fala "você me venceu" não perde a vitória.
	var ds := await _duel_lia()
	for i in 3:
		await _strike(true)
	ds.close()
	await wait_process_frames(2)
	assert_true(world.dialogue_box.is_open(), "a fala final na tela")
	var data := SaveManager.load_game()
	assert_false(data.is_empty(), "já salvou")
	assert_true("duel.won.lia_vila" in data["flags"])
	assert_eq(int(data["xp"]), 30)
	await _talk_to_end()

func test_derrota_leva_ao_descanso_sem_perder_nada() -> void:
	# Passa pela casa (o descanso) e volta.
	EventBus.door_entered.emit("house", "entry")
	await wait_for_signal(EventBus.map_loaded, 3)
	assert_eq([GameState.rest_map, GameState.rest_spawn], ["house", "entry"])
	EventBus.door_entered.emit("village", "house_door")
	await wait_for_signal(EventBus.map_loaded, 3)
	GameState.set_flag("house_key")
	GameState.xp = 15
	var ds := await _duel_lia()
	await _strike(false)  # 10 → 7
	await _strike(false)  # 7 → 4
	await _strike(false)  # ordem: 4 → 1
	assert_eq(ds.rules.hero, 1)
	await _strike(false)  # 1 → 0
	assert_eq(ds.rules.state, DuelRules.State.LOST)
	world.duel_screen.close()
	await wait_process_frames(2)
	await _talk_to_end()
	await wait_for_signal(EventBus.map_loaded, 3)
	assert_eq(world.current.id, "house", "acordou no descanso")
	assert_eq(world.player.cell(), world.current.spawns["entry"])
	assert_true(GameState.has_flag("house_key"), "nenhuma flag perdida")
	assert_eq(GameState.xp, 15, "nem experiência")
	assert_false(GameState.has_flag("duel.won.lia_vila"))
	assert_true(world.player.controls_enabled)



func test_descanso_invalido_volta_ao_inicio() -> void:
	# Save editado: descanso num mapa que não existe.
	GameState.rest_map = "nao_existe"
	GameState.rest_spawn = "entry"
	var ds := await _duel_lia()
	for i in 4:
		await _strike(false)
	assert_eq(ds.rules.state, DuelRules.State.LOST)
	world.duel_screen.close()
	await wait_process_frames(2)
	await _talk_to_end()
	await wait_for_signal(EventBus.map_loaded, 3)
	assert_eq(world.current.id, world.start_map, "acordou no início")
	assert_eq(world.player.cell(), world.current.spawns[world.start_spawn])
	assert_true(world.player.controls_enabled)

func test_erro_sem_a_explicacao_e_dica_custa_a_vez() -> void:
	# M10C-01: o mesmo desafio volta depois do erro, então a explicação só sai no acerto.
	var ds := await _duel_lia()
	var c := ContentDB.get_challenge(ds.rules.current_challenge())
	ds.program()
	await wait_process_frames(2)
	assert_false(world.challenge_screen.hint_button.visible, "no duelo, a dica é a ação do duelo")
	var wrong := "a" if c["answer"]["option"] != "a" else "b"
	world.challenge_screen.choose({"option": wrong})
	assert_false(world.challenge_screen.message_label.text.contains(c["explanation"]), "sem a explicação no erro")
	assert_true(world.challenge_screen.message_label.text.contains(ContentDB.text("duel_wrong") % [ContentDB.get_duel("lia_vila")["name"]]), "mostra o golpe")
	assert_true(world.challenge_screen.continue_button.visible)
	world.challenge_screen.choose(c["answer"])
	assert_eq(world.challenge_screen.duel_outcome, "wrong", "uma tentativa só")
	world.challenge_screen.close()
	await _settle()
	assert_eq(ds.rules.hero, 7)
	var hints: Array = ContentDB.get_challenge(ds.rules.current_challenge())["hints"]
	ds.hint()
	await _settle()
	assert_true(ds.message_label.text.contains(hints[0]), "mostra a dica")
	assert_eq(ds.rules.hero, 4, "e o rival acerta")
	assert_true(ds.hint_button.disabled, "sem mais dicas deste desafio")
	# De novo o mesmo desafio; agora certo, e a explicação aparece.
	assert_eq(ds.rules.current_challenge(), c["id"])
	ds.program()
	await wait_process_frames(2)
	world.challenge_screen.choose(c["answer"])
	assert_eq(world.challenge_screen.duel_outcome, "right")
	assert_true(world.challenge_screen.message_label.text.contains(c["explanation"]), "a explicação vem no acerto")
	world.challenge_screen.close()
	await _settle()


func test_sair_do_desafio_sem_responder_nao_conta() -> void:
	var ds := await _duel_lia()
	var id := ds.rules.current_challenge()
	ds.program()
	await wait_process_frames(2)
	world.challenge_screen.close()
	await wait_process_frames(2)
	assert_eq([ds.rules.hero, ds.rules.rival, ds.rules.current_challenge()], [10, 12, id])
	assert_true(world.duel_screen.visible)
	assert_false(world.player.controls_enabled, "o duelo continua")



func test_voltar_na_animacao_do_programa_conta_a_tentativa() -> void:
	# M9-01: Rodar já apertado; o Voltar no meio da animação não apaga o golpe.
	await _place(IRIS_HOME + Vector2i.LEFT, F.RIGHT)
	assert_true(world.try_interact())
	await _talk_to_end()
	await wait_process_frames(2)
	var ds: DuelScreen = world.duel_screen
	ds.rules.used = 2  # o desafio da vez é lg.tutorial.caminho.001 (montar o programa)
	var id := ds.rules.current_challenge()
	assert_eq(ContentDB.get_challenge(id)["type"], "build_program")
	ds.program()
	await wait_process_frames(2)
	var cs: ChallengeScreen = world.challenge_screen
	var w: ProgramWidget = cs.widget
	w.program = [{"do": "andar"}, {"do": "andar"}]
	w.run()
	await wait_process_frames(2)
	assert_true(w.grid.is_playing(), "animação rodando")
	assert_eq(cs.duel_outcome, "", "a resposta ainda não chegou")
	var key := InputEventAction.new()
	key.action = "ui_cancel"
	key.pressed = true
	Input.parse_input_event(key)
	await wait_process_frames(2)
	assert_eq(cs.duel_outcome, "wrong", "o Voltar pulou a animação e a resposta contou")
	assert_false(w.grid.is_playing(), "a animação foi até o fim (M9-09)")
	cs.back()  # o mesmo Voltar chega de novo como aviso do sistema
	await wait_process_frames(1)
	assert_true(cs.is_open(), "fica aberto com a explicação")
	assert_true(cs.continue_button.visible)
	cs.close()
	await _settle()
	assert_lt(ds.rules.hero, ds.rules.hero_max, "levou o golpe")
	assert_eq(ds.rules.current_challenge(), id, "errar repete o mesmo desafio (Módulo 10c)")

func test_fuga_e_o_rival_desafia_de_novo_depois() -> void:
	await _place(Vector2i(22, 10), F.LEFT)
	await _hold("move_left", 0.6)
	assert_true(await _wait_until(func(): return world.dialogue_box.is_open()))
	await _talk_to_end()
	await wait_process_frames(2)
	world.duel_screen.flee()
	await wait_seconds(Npc.STEP_TIME * 3 + 0.3)
	assert_false(world.duel_screen.visible)
	assert_true(world.player.controls_enabled)
	assert_eq(_npc("lia").position, MapData.cell_center(LIA_HOME), "voltou para o lugar")
	assert_eq(GameState.xp, 0, "fugir não dá nada")
	# Ainda na linha de visão: não desafia na hora.
	await _place(Vector2i(20, 10), F.DOWN)
	await _hold("move_down", 0.3)
	assert_true(world.player.cell() in [Vector2i(20, 11), Vector2i(20, 12)], "andou, ainda na vista")
	await wait_seconds(0.3)
	assert_false(world.dialogue_box.is_open(), "ainda na vista: espera ele sair")
	# Sai da vista e volta: desafia de novo.
	await _place(Vector2i(20, 11), F.RIGHT)
	await _hold("move_right", 0.3)
	assert_gt(world.player.cell().x, 20, "saiu da vista")
	await _hold("move_left", 0.6)
	assert_true(await _wait_until(func(): return world.dialogue_box.is_open()), "desafia de novo")
	await _talk_to_end()



func test_trocar_de_mapa_esquece_a_fuga() -> void:
	# M9-05: depois de fugir, sair do mapa e voltar: o rival desafia de novo na vista.
	await _place(Vector2i(22, 10), F.LEFT)
	await _hold("move_left", 0.6)
	assert_true(await _wait_until(func(): return world.dialogue_box.is_open()))
	await _talk_to_end()
	await wait_process_frames(2)
	world.duel_screen.flee()
	await wait_seconds(Npc.STEP_TIME * 3 + 0.3)
	assert_true(world.player.controls_enabled)
	EventBus.door_entered.emit("house", "entry")
	await wait_for_signal(EventBus.map_loaded, 3)
	EventBus.door_entered.emit("village", "house_door")
	await wait_for_signal(EventBus.map_loaded, 3)
	await wait_seconds(0.6)
	await _place(Vector2i(20, 10), F.DOWN)
	await _hold("move_down", 0.3)
	assert_true(await _wait_until(func(): return world.dialogue_box.is_open()), "desafia de novo")
	await _talk_to_end()

func test_guardia_da_o_selo_e_nao_deixa_fugir() -> void:
	await _place(IRIS_HOME + Vector2i.LEFT, F.RIGHT)
	assert_true(world.try_interact())
	await _talk_to_end()
	await wait_process_frames(2)
	var ds: DuelScreen = world.duel_screen
	assert_true(ds.visible)
	assert_true(ds.flee_button.disabled, "guardiã: sem fuga")
	ds.flee()
	assert_true(ds.visible)
	ds.back()
	assert_true(ds.visible, "o Voltar também não foge")
	assert_eq(ds.message_label.text, ContentDB.text("duel_no_flee"))
	ds.rules.rival = 4  # o golpe certo do próximo desafio fecha o duelo
	await _strike(true)
	assert_eq(ds.rules.state, DuelRules.State.WON)
	assert_true(ds.message_label.text.contains(ContentDB.text("duel_seal") % [1]))
	await _finish_duel()
	assert_true(GameState.has_flag("seal.1"))
	assert_true(GameState.is_door_open("route_1"), "on_win abre a passagem da Rota 1")
	assert_eq(GameState.xp, 60)
	assert_eq(GameState.level(), 2, "60 de experiência: nível 2")


func test_nao_salva_durante_o_duelo() -> void:
	await _duel_lia()
	assert_false(world.save_now(), "duelo aberto")
	assert_false(world.save_now(true), "nem pelo segundo plano")
	assert_false(world.open_menu(), "nem menu")


func test_subir_de_nivel_fora_do_duelo_mostra_o_aviso() -> void:
	# M9-06: o nível sobe ao resolver um desafio no mundo, e o aviso aparece.
	GameState.xp = 35
	var id := "lg.tutorial.sequencia.001"
	assert_true(world.challenge_screen.open(id))
	await wait_process_frames(2)
	world.challenge_screen.choose(ContentDB.get_challenge(id)["answer"])
	assert_eq(GameState.level(), 2)
	world.challenge_screen.close()
	await wait_process_frames(3)
	assert_eq(world.hud.map_title.text, ContentDB.text("duel_level_up") % [2])
	assert_gt(world.hud.map_title.modulate.a, 0.0, "aparecendo")


func test_nivel_ganho_no_duelo_nao_avisa_de_novo_depois() -> void:
	# M9-08: o duelo já mostra o nível novo; o próximo desafio no mundo não repete o aviso.
	GameState.xp = 35
	var ds := await _duel_lia()
	for i in 3:
		await _strike(true)
	await _finish_duel()
	assert_eq(GameState.level(), 2, "65: nível 2 pela vitória")
	var id := "lg.tutorial.ordem.001"
	assert_true(world.challenge_screen.open(id))
	await wait_process_frames(2)
	world.challenge_screen.choose(ContentDB.get_challenge(id)["answer"])
	assert_eq(GameState.level(), 2, "sem nível novo agora")
	world.challenge_screen.close()
	await wait_process_frames(3)
	assert_ne(world.hud.map_title.text, ContentDB.text("duel_level_up") % [2], "sem aviso repetido")
