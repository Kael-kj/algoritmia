extends GutTest
## Módulo 2 (achado M2-02): transição entre mapas e paredes da borda, com a cena
## real do mundo.

const WORLD := preload("res://scenes/world/world.tscn")

var world


func before_each() -> void:
	GameState.reset()
	world = WORLD.instantiate()
	add_child_autofree(world)
	await wait_for_signal(EventBus.map_loaded, 3)


func _enter(map_id: String, spawn: String) -> void:
	EventBus.door_entered.emit(map_id, spawn)
	await wait_for_signal(EventBus.map_loaded, 3)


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
	assert_eq(world.player.facing, MovementMath.Facing.DOWN)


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


func test_borda_bloqueia_saida_pela_porta() -> void:
	await _enter("house", "entry")
	world._busy = true  # não dispara a porta ao colocar o jogador em cima dela
	var door: Vector2 = MapData.cell_center(Vector2i(5, 8))
	world.player.global_position = door
	await wait_physics_frames(2)
	var motion := Vector2(0, TileCatalog.TILE_SIZE * 2)
	assert_true(world.player.test_move(world.player.global_transform, motion), "parede invisível abaixo da porta")


# --- Módulo 3: Conselheiro Gabriel, diálogo e porta trancada ----------------

func _gabriel() -> Npc:
	return world.get_node("Map_village/Npc_gabriel")


func _talk_to_end() -> void:
	# Cada advance(): completa o texto e depois passa para a próxima fala.
	for i in 40:
		if not world.dialogue_box.is_open():
			return
		await wait_process_frames(1)
		world.dialogue_box.advance()


func _walk_next_to_gabriel() -> void:
	world.player.global_position = _gabriel().global_position + Vector2(-16, 0)
	await wait_physics_frames(3)


func test_porta_comeca_trancada_e_avisa() -> void:
	assert_true(world.is_door_locked("house"))
	world.player.global_position = MapData.cell_center(Vector2i(14, 5)) + Vector2(0, -2)
	await wait_physics_frames(3)
	assert_true(world.dialogue_box.is_open(), "aviso de porta trancada")
	assert_false(world.player.controls_enabled, "não anda durante o diálogo")
	await _talk_to_end()
	assert_eq(world.current.id, "village", "não entrou na casa")
	assert_true(world.player.controls_enabled)


func test_botao_falar_aparece_perto_do_npc() -> void:
	assert_false(world.hud.interact_button.visible)
	await _walk_next_to_gabriel()
	assert_true(world.hud.interact_button.visible)


func test_conversa_entrega_a_chave_e_a_fala_muda() -> void:
	await _walk_next_to_gabriel()
	assert_true(world.try_interact())
	assert_eq(_gabriel().facing, MovementMath.Facing.LEFT, "vira para o jogador")
	var first_line: String = world.dialogue_box.text_label.text
	await _talk_to_end()
	assert_true(GameState.has_flag("house_key"))
	assert_false(world.is_door_locked("house"), "porta abriu por ação do diálogo")
	await wait_process_frames(2)
	assert_true(world.try_interact())
	assert_ne(world.dialogue_box.text_label.text, first_line, "fala muda depois da flag")
	await _talk_to_end()


func test_casa_abre_depois_da_chave() -> void:
	GameState.apply_actions([{"open_door": "house"}])
	await wait_process_frames(2)
	world.player.global_position = MapData.cell_center(Vector2i(14, 5))
	world.player.controls_enabled = false
	await wait_physics_frames(2)
	world.player.global_position = MapData.cell_center(Vector2i(14, 4))
	await wait_for_signal(EventBus.map_loaded, 3)
	assert_eq(world.current.id, "house")
