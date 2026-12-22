extends Node2D
## Raiz do mundo: carrega mapas a partir de JSON, posiciona o jogador e faz a
## transição com fade quando ele entra numa porta.

const MAP_DIR := "res://scenes/world/%s/%s.json"
const FADE_TIME := 0.25
## Depois de chegar num mapa, portas ficam inativas por este tempo (evita
## voltar na hora se o ponto de chegada encostar na porta).
const DOOR_GRACE := 0.35

@export var start_map: String = "village"
@export var start_spawn: String = "start"

var current: MapData
var _tile_set: TileSet
var _map_root: Node2D
var _busy := false
var _doors_ready_at := 0.0

@onready var player: Player = $Player
@onready var hud = $Hud
@onready var fade: ColorRect = %Fade


func _ready() -> void:
	_tile_set = TileCatalog.build_tileset()
	EventBus.door_entered.connect(_on_door_entered)
	fade.color.a = 1.0
	await _load_map(start_map, start_spawn)


func _on_door_entered(map_id: String, spawn: String) -> void:
	if _busy or Time.get_ticks_msec() / 1000.0 < _doors_ready_at:
		print("[world] porta ignorada → %s:%s (busy=%s)" % [map_id, spawn, _busy])
		return
	print("[world] porta → %s:%s (jogador em %s)" % [map_id, spawn, player.position])
	_busy = true
	player.controls_enabled = false
	await _fade_to(1.0)
	await _load_map(map_id, spawn)
	_busy = false


func _load_map(map_id: String, spawn: String) -> void:
	var data := MapData.load_file(MAP_DIR % [map_id, map_id])
	if not data.error.is_empty():
		push_error("Mapa inválido: " + data.error)
		player.controls_enabled = true
		await _fade_to(0.0)
		return
	if not data.spawns.has(spawn):
		push_error("Mapa %s não tem o spawn '%s'" % [map_id, spawn])
		spawn = data.spawns.keys()[0]

	if is_instance_valid(_map_root):
		_map_root.queue_free()
	_map_root = _build_map(data)
	add_child(_map_root)
	move_child(_map_root, 0)
	current = data

	# Chegando por uma porta de baixo (porta acima do ponto), olha para baixo; senão, para cima.
	var spawn_cell: Vector2i = data.spawns[spawn]
	var facing := MovementMath.Facing.DOWN
	if data.contains(spawn_cell + Vector2i.DOWN) and _door_at(data, spawn_cell + Vector2i.DOWN):
		facing = MovementMath.Facing.UP
	player.teleport(MapData.cell_center(spawn_cell), facing)
	player.set_camera_limits(MovementMath.camera_limits(data.pixel_size(), get_viewport_rect().size))
	_doors_ready_at = Time.get_ticks_msec() / 1000.0 + DOOR_GRACE
	print("[world] mapa %s carregado, spawn %s em %s" % [map_id, spawn, player.position])

	await get_tree().process_frame
	await _fade_to(0.0)
	player.controls_enabled = true
	hud.show_map_title(data.display_name)
	EventBus.map_loaded.emit(map_id)


func _build_map(data: MapData) -> Node2D:
	var root := Node2D.new()
	root.name = "Map_" + data.id
	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = _tile_set
	var objects := TileMapLayer.new()
	objects.name = "Objects"
	objects.tile_set = _tile_set
	for cell in data.ground:
		ground.set_cell(cell, 0, TileCatalog.atlas_of(data.ground[cell]))
	for cell in data.objects:
		objects.set_cell(cell, 0, TileCatalog.atlas_of(data.objects[cell]))
	root.add_child(ground)
	root.add_child(objects)

	for door in data.doors:
		var area := Area2D.new()
		area.name = "Door_%d_%d" % [door["cell"].x, door["cell"].y]
		area.position = MapData.cell_center(door["cell"])
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2.ONE * (TileCatalog.TILE_SIZE - 6)  # menor que o tile: só entra quem pisa na porta
		shape.shape = rect
		area.add_child(shape)
		var to: String = door["to"]
		var spawn: String = door["spawn"]
		area.body_entered.connect(func(body: Node2D) -> void:
			if body == player:
				EventBus.door_entered.emit(to, spawn))
		root.add_child(area)
	return root


func _door_at(data: MapData, cell: Vector2i) -> bool:
	for door in data.doors:
		if door["cell"] == cell:
			return true
	return false


func _fade_to(alpha: float) -> void:
	var t := create_tween()
	t.tween_property(fade, "color:a", alpha, FADE_TIME)
	await t.finished
