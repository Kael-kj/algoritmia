extends GutTest
## Mundo real: transição entre mapas (M2-02), conversa e porta trancada
## (Módulo 3) e movimento em grade com A no tile da frente (Módulo 6).

const WORLD := preload("res://scenes/world/world.tscn")
const F := MovementMath.Facing

var world


func before_all() -> void:
	SaveSandbox.enter()  # o mundo salva sozinho (M7-05)


func before_each() -> void:
	GameState.reset()
	world = WORLD.instantiate()
	add_child_autofree(world)
	await wait_for_signal(EventBus.map_loaded, 3)


func after_each() -> void:
	for action in ["move_up", "move_down", "move_left", "move_right", "run"]:
		Input.action_release(action)


func _enter(map_id: String, spawn: String) -> void:
	EventBus.door_entered.emit(map_id, spawn)
	await wait_for_signal(EventBus.map_loaded, 3)


func _place(cell: Vector2i, facing: F) -> void:
	world.player.teleport(MapData.cell_center(cell), facing)
	await wait_process_frames(1)


## Segura uma direção no teclado por [param seconds] segundos e solta.
func _hold(action: String, seconds: float) -> void:
	Input.action_press(action)
	await wait_seconds(seconds)
	Input.action_release(action)
	await wait_seconds(GridMover.STEP_TIME + 0.05)  # termina o passo


func test_comeca_na_vila_com_controles() -> void:
	assert_eq(world.current.id, "village")
	assert_true(world.player.controls_enabled)


func test_ida_e_volta_pela_porta() -> void:
	await _enter("house", "entry")
	assert_eq(world.current.id, "house")
	assert_eq(world.player.position, MapData.cell_center(world.current.spawns["entry"]))
	assert_true(world.player.controls_enabled)
	await _enter("village", "house_door")
	assert_eq(world.current.id, "village")
	assert_eq(world.player.position, MapData.cell_center(Vector2i(14, 5)), "volta para a frente da porta")
	assert_eq(world.player.facing, F.DOWN)


func test_porta_ignorada_durante_a_transicao() -> void:
	EventBus.door_entered.emit("house", "entry")
	EventBus.door_entered.emit("village", "start")  # chega com _busy = true
	await wait_for_signal(EventBus.map_loaded, 3)
	await wait_seconds(0.7)
	assert_eq(world.current.id, "house")


func test_destino_invalido_mantem_o_mapa() -> void:
	EventBus.door_entered.emit("../nao_existe", "x")
	await wait_seconds(0.8)
	assert_eq(world.current.id, "village")
	assert_true(world.player.controls_enabled, "controles voltam")
	assert_false(world._busy)
	assert_push_error("id de mapa inválido")


func test_borda_arvores_e_npc_nao_sao_pisaveis() -> void:
	assert_false(world.is_free(Vector2i(-1, 5)), "fora do mapa")
	assert_false(world.is_free(Vector2i(0, 5)), "árvore da borda")
	assert_false(world.is_free(Vector2i(17, 6)), "Gabriel ocupa o tile")
	assert_true(world.is_free(Vector2i(14, 12)), "chão")
	await _enter("house", "entry")
	assert_false(world.is_free(Vector2i(5, 9)), "abaixo da porta da casa é fora do mapa")


func test_andar_ate_a_parede_para_no_ultimo_tile() -> void:
	await _place(Vector2i(5, 11), F.LEFT)  # linha 11: livre até a árvore da borda
	await _hold("move_left", 1.5)
	assert_eq(world.player.cell(), Vector2i(1, 11), "parou antes da árvore da borda")
	assert_eq(world.player.position, MapData.cell_center(Vector2i(1, 11)), "no centro do tile")
	# Linha 12 tem uma árvore em x = 3: para ao lado dela.
	await _place(Vector2i(5, 12), F.LEFT)
	await _hold("move_left", 1.0)
	assert_eq(world.player.cell(), Vector2i(4, 12), "parou ao lado da árvore")


func test_toque_rapido_so_vira() -> void:
	await _place(Vector2i(14, 12), F.DOWN)
	Input.action_press("move_right")
	await wait_process_frames(2)  # bem menos que TURN_TIME
	Input.action_release("move_right")
	await wait_seconds(0.4)
	assert_eq(world.player.facing, F.RIGHT)
	assert_eq(world.player.cell(), Vector2i(14, 12))


func test_duas_teclas_vale_a_ultima() -> void:
	await _place(Vector2i(14, 12), F.DOWN)
	Input.action_press("move_down")
	await wait_process_frames(2)
	Input.action_press("move_right")  # a mais nova vence
	await wait_seconds(GridMover.TURN_TIME + GridMover.STEP_TIME * 2 + 0.05)
	Input.action_release("move_right")  # volta a valer a de baixo
	await wait_seconds(GridMover.TURN_TIME + GridMover.STEP_TIME + 0.05)
	Input.action_release("move_down")
	await wait_seconds(GridMover.STEP_TIME + 0.05)
	var c: Vector2i = world.player.cell()
	assert_gt(c.x, 14, "andou para a direita com as duas apertadas")
	assert_gt(c.y, 12, "soltar a nova voltou para baixo")


# --- Conselheiro Gabriel, diálogo e porta trancada -----------------------

func _gabriel() -> Npc:
	return world.get_node("Map_village/Npc_gabriel")


func _talk_to_end() -> void:
	# Cada advance(): completa o texto e depois passa para a próxima fala.
	for i in 40:
		if not world.dialogue_box.is_open():
			return
		await wait_process_frames(1)
		world.dialogue_box.advance()


func _face_gabriel() -> void:
	await _place(Vector2i(16, 6), F.RIGHT)


func test_porta_trancada_bloqueia_e_a_mostra_o_aviso() -> void:
	assert_true(world.is_door_locked("house"))
	assert_false(world.is_free(Vector2i(14, 4)), "porta trancada não se pisa")
	await _place(Vector2i(14, 5), F.UP)
	assert_true(world.try_interact(), "A na porta trancada")
	assert_true(world.dialogue_box.is_open(), "aviso de porta trancada")
	assert_false(world.player.controls_enabled, "não anda durante o diálogo")
	await _talk_to_end()
	assert_eq(world.current.id, "village", "não entrou na casa")
	assert_true(world.player.controls_enabled)


func test_a_so_age_no_tile_da_frente() -> void:
	await _place(Vector2i(16, 6), F.LEFT)  # ao lado do Gabriel, de costas
	assert_false(world.try_interact(), "de costas não conversa")
	await _place(Vector2i(15, 6), F.RIGHT)  # olhando para ele, mas a 2 tiles
	assert_false(world.try_interact(), "longe não conversa")
	await _face_gabriel()
	assert_true(world.try_interact(), "de frente conversa")
	await _talk_to_end()


func test_a_pelo_teclado_conversa() -> void:
	await _face_gabriel()
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait_process_frames(2)
	assert_true(world.dialogue_box.is_open())
	await _talk_to_end()


func test_conversa_entrega_a_chave_e_a_fala_muda() -> void:
	await _face_gabriel()
	assert_true(world.try_interact())
	assert_eq(_gabriel().facing, F.LEFT, "vira para o jogador")
	var first_line: String = world.dialogue_box.text_label.text
	await _talk_to_end()
	assert_true(GameState.has_flag("house_key"))
	assert_false(world.is_door_locked("house"), "porta abriu por ação do diálogo")
	await wait_process_frames(2)
	assert_true(world.try_interact())
	assert_ne(world.dialogue_box.text_label.text, first_line, "fala muda depois da flag")
	await _talk_to_end()


func test_casa_abre_depois_da_chave_e_entra_andando() -> void:
	GameState.apply_actions([{"open_door": "house"}])
	await wait_process_frames(2)
	await _place(Vector2i(14, 5), F.UP)
	Input.action_press("move_up")
	await wait_for_signal(EventBus.map_loaded, 3)
	Input.action_release("move_up")
	assert_eq(world.current.id, "house", "pisou na porta e entrou")


func test_andando_o_a_nao_age() -> void:
	# M6-03: no meio de um passo, o A não conversa (o tile da frente ainda vai mudar).
	await _place(Vector2i(15, 6), F.RIGHT)
	world.player.mover.update(0.01, Vector2i.RIGHT)  # começa o passo até (16, 6)
	assert_true(world.player.is_moving())
	world.player.mover.cell = Vector2i(16, 6)  # como se a frente já fosse o Gabriel
	assert_false(world.try_interact(), "andando não interage")
	world.player.mover.reset(Vector2i(16, 6), Vector2i.RIGHT)
	assert_true(world.try_interact(), "parado interage")
	await _talk_to_end()


func test_porta_para_o_passo() -> void:
	# M6-01: o mundo marca os tiles de porta como parada do GridMover.
	assert_true(world.player.mover.stops_at.call(Vector2i(14, 4)), "porta da casa")
	assert_false(world.player.mover.stops_at.call(Vector2i(14, 5)))
