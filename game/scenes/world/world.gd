extends Node2D
## Raiz do mundo: carrega mapas a partir de JSON, posiciona o jogador e faz a
## transição com fade quando ele entra numa porta.

const MAP_DIR := "res://scenes/world/%s/%s.json"
const FADE_TIME := 0.25
## Espessura das paredes invisíveis em volta do mapa: impedem sair pela linha
## de uma porta na borda (por exemplo, quando o mapa de destino é inválido).
const BOUNDARY := 16.0

@export var start_map: String = "village"
@export var start_spawn: String = "start"

var current: MapData
var _tile_set: TileSet
var _map_root: Node2D
var _busy := false

@onready var player: Player = $Player
@onready var hud = $Hud
@onready var fade: ColorRect = %Fade


func _ready() -> void:
	_tile_set = TileCatalog.build_tileset()
	EventBus.door_entered.connect(_on_door_entered)
	get_viewport().size_changed.connect(_update_camera_limits)
	fade.color.a = 1.0
	_busy = true
	await _load_map(start_map, start_spawn)


func _on_door_entered(map_id: String, spawn: String) -> void:
	# Durante a transição os controles ficam desligados, e o MapData garante que
	# nenhum spawn fica sobre uma porta: não é preciso janela de tempo.
	if _busy:
		_log("porta ignorada → %s:%s" % [map_id, spawn])
		return
	_log("porta → %s:%s (jogador em %s)" % [map_id, spawn, player.position])
	_busy = true
	player.controls_enabled = false
	await _fade_to(1.0)
	await _load_map(map_id, spawn)


func _load_map(map_id: String, spawn: String) -> void:
	var data := MapData.load_file(MAP_DIR % [map_id, map_id]) if MapData.is_valid_id(map_id) \
		else MapData.invalid("id de mapa inválido: '%s'" % map_id)
	if not data.error.is_empty():
		push_error("Mapa inválido: " + data.error)
		# Fica no mapa atual; as paredes da borda impedem sair pela porta.
		await _fade_to(0.0)
		player.controls_enabled = true
		_busy = false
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

	# Se há uma porta logo abaixo do ponto de chegada, o jogador veio por ela:
	# olha para cima (para dentro do mapa). Senão, olha para baixo.
	var spawn_cell: Vector2i = data.spawns[spawn]
	var facing := MovementMath.Facing.DOWN
	if _door_at(data, spawn_cell + Vector2i.DOWN):
		facing = MovementMath.Facing.UP
	player.teleport(MapData.cell_center(spawn_cell), facing)
	_update_camera_limits()
	_log("mapa %s carregado, spawn %s em %s" % [map_id, spawn, player.position])

	await get_tree().process_frame
	await _fade_to(0.0)
	player.controls_enabled = true
	hud.show_map_title(data.display_name)
	_busy = false  # antes do sinal: quem ouve map_loaded já vê o mundo pronto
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
	root.add_child(build_boundary(data.pixel_size()))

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


## Paredes invisíveis coladas por fora das quatro bordas do mapa.
static func build_boundary(map_px: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = "Boundary"
	var b := BOUNDARY
	var rects: Array[Rect2] = [
		Rect2(-b, -b, map_px.x + 2 * b, b),  # cima
		Rect2(-b, map_px.y, map_px.x + 2 * b, b),  # baixo
		Rect2(-b, 0, b, map_px.y),  # esquerda
		Rect2(map_px.x, 0, b, map_px.y),  # direita
	]
	for r in rects:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = r.size
		shape.shape = rect
		shape.position = r.get_center()
		body.add_child(shape)
	return body


func _update_camera_limits() -> void:
	if current != null:
		player.set_camera_limits(MovementMath.camera_limits(current.pixel_size(), get_viewport_rect().size))


func _door_at(data: MapData, cell: Vector2i) -> bool:
	for door in data.doors:
		if door["cell"] == cell:
			return true
	return false


func _fade_to(alpha: float) -> void:
	var t := create_tween()
	t.tween_property(fade, "color:a", alpha, FADE_TIME)
	await t.finished


func _log(message: String) -> void:
	if OS.is_debug_build():
		print("[world] " + message)
