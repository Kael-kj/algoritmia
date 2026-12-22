extends GutTest
## Módulo 2 (achado M2-02): transição entre mapas e paredes da borda, com a cena
## real do mundo.

const WORLD := preload("res://scenes/world/world.tscn")

var world


func before_each() -> void:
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
