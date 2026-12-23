extends Node2D
## Raiz do mundo: carrega mapas a partir de JSON, posiciona o jogador, faz a
## transição com fade nas portas, conduz as conversas com NPCs e objetos e abre
## os desafios pedidos pelos diálogos (start_challenge).

const MAP_DIR := "res://scenes/world/%s/%s.json"
const DIALOGUE_DIR := "res://content/pt_BR/dialogues/%s.json"
const NPC_SCENE := preload("res://scenes/actors/npc/npc.tscn")
const PROP_SCRIPT := preload("res://scenes/actors/prop/prop.gd")
const FADE_TIME := 0.25
## Espessura das paredes invisíveis em volta do mapa: impedem sair pela linha
## de uma porta na borda (por exemplo, quando o mapa de destino é inválido).
const BOUNDARY := 16.0
## Quanto a área que avisa "trancada" passa da porta (o jogador encosta nela).
const LOCK_REACH := 4.0

@export var start_map: String = "village"
@export var start_spawn: String = "start"

var current: MapData
var dialogues: DialogueRunner
var _tile_set: TileSet
var _map_root: Node2D
var _busy := false
## NPCs e objetos com o jogador dentro da área de conversa (o último que entrou vence).
var _nearby: Array[Node2D] = []
var _talking_to: Node2D = null
## id da porta → nós que a mantêm fechada (parede + área do aviso)
var _locks: Dictionary = {}

@onready var player: Player = $Player
@onready var hud = $Hud
@onready var fade: ColorRect = %Fade
@onready var dialogue_box: DialogueBox = %DialogueBox
@onready var challenge_screen: ChallengeScreen = %ChallengeScreen


func _ready() -> void:
	_tile_set = TileCatalog.build_tileset()
	EventBus.door_entered.connect(_on_door_entered)
	GameState.flag_changed.connect(func(_f: String, _v: bool) -> void: _refresh_locks())
	get_viewport().size_changed.connect(_update_camera_limits)
	hud.interact_pressed.connect(try_interact)
	dialogue_box.finished.connect(_on_dialogue_finished)
	challenge_screen.closed.connect(_on_challenge_closed)
	fade.color.a = 1.0
	_busy = true
	await _load_map(start_map, start_spawn)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo():
		if try_interact():
			get_viewport().set_input_as_handled()


func _on_door_entered(map_id: String, spawn: String) -> void:
	# Durante a transição os controles ficam desligados, e o MapData garante que
	# nenhum spawn fica sobre uma porta: não é preciso janela de tempo.
	if _busy or _in_overlay():
		_log("porta ignorada → %s:%s" % [map_id, spawn])
		return
	_log("porta → %s:%s (jogador em %s)" % [map_id, spawn, player.position])
	_busy = true
	player.controls_enabled = false
	_set_nearby_clear()
	await _fade_to(1.0)
	await _load_map(map_id, spawn)


# --- Conversa -----------------------------------------------------------

## Conversa com o NPC (ou examina o objeto) ao alcance. Devolve true se abriu um diálogo.
func try_interact() -> bool:
	if _nearby.is_empty():
		return false
	var target: Node2D = _nearby.back()
	return start_dialogue(target.dialogue_id, target)


## Abre o diálogo [param id] do mapa atual ([param target]: NPC, que vira para
## o jogador, ou objeto).
func start_dialogue(id: String, target: Node2D = null) -> bool:
	if _busy or _in_overlay() or dialogues == null:
		return false
	if not dialogue_box.open(dialogues, id):
		return false
	_log("diálogo %s" % id)
	player.controls_enabled = false
	hud.set_interact_visible(false)
	_talking_to = target
	if target is Npc:
		target.face_toward(player.global_position)
	return true


func _on_dialogue_finished(actions: Array) -> void:
	var challenge := ""
	var state_actions := []
	for a: Dictionary in actions:
		if a.has("start_challenge"):
			challenge = a["start_challenge"]
		else:
			state_actions.append(a)
	GameState.apply_actions(state_actions)
	if _talking_to is Npc and is_instance_valid(_talking_to):
		_talking_to.restore_facing()
	_talking_to = null
	if challenge.is_empty():
		player.controls_enabled = true
	# Um quadro depois: o mesmo toque que fechou o diálogo não pode cair num botão
	# (nem no "Falar" nem numa opção do desafio).
	await get_tree().process_frame
	if not challenge.is_empty() and open_challenge(challenge):
		return
	player.controls_enabled = true
	_refresh_interact()


## Abre a tela do desafio [param id]; os controles do mundo ficam desligados.
func open_challenge(id: String) -> bool:
	if _busy or challenge_screen.is_open() or not challenge_screen.open(id):
		return false
	_log("desafio %s" % [id])
	player.controls_enabled = false
	hud.set_interact_visible(false)
	return true


func _on_challenge_closed(id: String, completed: bool) -> void:
	_log("desafio %s fechado (%s)" % [id, "resolvido" if completed else "sem resolver"])
	# Um quadro depois, pelo mesmo motivo do diálogo.
	await get_tree().process_frame
	player.controls_enabled = true
	_refresh_interact()


func _in_overlay() -> bool:
	return dialogue_box.is_open() or challenge_screen.is_open()


## Botão de interagir: visível se há algo ao alcance e nada em andamento.
## "Falar" para NPC, "Examinar" para objeto.
func _refresh_interact() -> void:
	var on := not _nearby.is_empty() and not _in_overlay() and not _busy
	if on:
		hud.set_interact_text(ContentDB.text("examine" if _nearby.back() is Prop else "talk"))
	hud.set_interact_visible(on)


func _on_nearby(target: Node2D, near: bool) -> void:
	_nearby.erase(target)
	if near:
		_nearby.append(target)
	_refresh_interact()


func _set_nearby_clear() -> void:
	_nearby.clear()
	hud.set_interact_visible(false)


# --- Mapas ----------------------------------------------------------------

func _load_map(map_id: String, spawn: String) -> void:
	var data := MapData.load_file(MAP_DIR % [map_id, map_id]) if MapData.is_valid_id(map_id) \
		else MapData.invalid("id de mapa inválido: '%s'" % map_id)
	var dlg: DialogueRunner = null
	if data.error.is_empty() and not data.dialogue_file.is_empty():
		dlg = DialogueRunner.load_file(DIALOGUE_DIR % data.dialogue_file)
		if not dlg.error.is_empty():
			data = MapData.invalid("diálogos de %s: %s" % [map_id, dlg.error])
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
	_set_nearby_clear()
	_locks.clear()
	current = data
	dialogues = dlg
	_map_root = _build_map(data)
	add_child(_map_root)
	move_child(_map_root, 0)
	_refresh_locks()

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
	_refresh_interact()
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
		var area := _rect_area(MapData.cell_center(door["cell"]), TileCatalog.TILE_SIZE - 6)  # só entra quem pisa na porta
		area.name = "Door_%d_%d" % [door["cell"].x, door["cell"].y]
		var to: String = door["to"]
		var spawn: String = door["spawn"]
		area.body_entered.connect(func(body: Node2D) -> void:
			if body == player:
				EventBus.door_entered.emit(to, spawn))
		root.add_child(area)
		if not door["locked_dialogue"].is_empty():
			_locks[door["id"]] = _build_lock(root, door)

	for npc_data in data.npcs:
		var path := CharacterFrames.sheet_path(npc_data["sprite"])
		if not ResourceLoader.exists(path):
			push_error("NPC %s: sprite inexistente %s" % [npc_data["id"], path])
			continue
		if not dialogues.has_dialogue(npc_data["dialogue"]):
			push_error("NPC %s: diálogo inexistente '%s'" % [npc_data["id"], npc_data["dialogue"]])
			continue
		var npc: Npc = NPC_SCENE.instantiate()
		npc.position = MapData.cell_center(npc_data["cell"])
		root.add_child(npc)
		npc.setup(npc_data, load(path))
		npc.player_nearby.connect(_on_nearby)

	for prop_data in data.props:
		if not dialogues.has_dialogue(prop_data["dialogue"]):
			push_error("Objeto %s: diálogo inexistente '%s'" % [prop_data["id"], prop_data["dialogue"]])
			continue
		var prop: Prop = PROP_SCRIPT.new()
		prop.position = MapData.cell_center(prop_data["cell"])
		prop.setup(prop_data)
		root.add_child(prop)
		prop.player_nearby.connect(_on_nearby)
	return root


## Porta trancada: parede no lugar da porta e uma área um pouco maior que, ao
## ser tocada, mostra a fala de "trancada".
func _build_lock(root: Node2D, door: Dictionary) -> Array:
	var center := MapData.cell_center(door["cell"])
	var wall := StaticBody2D.new()
	wall.name = "Lock_%s" % door["id"]
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2.ONE * TileCatalog.TILE_SIZE
	shape.shape = rect
	wall.add_child(shape)
	wall.position = center
	root.add_child(wall)
	var zone := _rect_area(center, TileCatalog.TILE_SIZE + 2 * LOCK_REACH)
	zone.name = "LockZone_%s" % door["id"]
	var dlg: String = door["locked_dialogue"]
	zone.body_entered.connect(func(body: Node2D) -> void:
		if body == player:
			start_dialogue(dlg))
	root.add_child(zone)
	return [wall, zone]


## Tira as trancas das portas que o GameState já abriu.
func _refresh_locks() -> void:
	for id in _locks.keys():
		if GameState.is_door_open(id):
			for node in _locks[id]:
				if is_instance_valid(node):
					node.queue_free()
			_locks.erase(id)
			_log("porta %s destrancada" % id)


func is_door_locked(id: String) -> bool:
	return _locks.has(id)


func _rect_area(center: Vector2, side: float) -> Area2D:
	var area := Area2D.new()
	area.position = center
	area.collision_layer = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2.ONE * side
	shape.shape = rect
	area.add_child(shape)
	return area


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
