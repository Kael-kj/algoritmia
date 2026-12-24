class_name MapData
extends RefCounted
## Mapa lido de um JSON. Formato:
## {
##   "id": "village", "name": "Vila",
##   "legend": {".": {"ground": "grass"}, "T": {"ground": "grass", "object": "tree"}},
##   "rows": ["TTTT", "T..T", ...],
##   "spawns": {"start": [x, y]},
##   "doors": [{"cell": [x, y], "to": "house", "spawn": "entry",
##              "id": "house", "locked": {"dialogue": "house_locked"}}],
##   "dialogues": "village",   (arquivo em content/pt_BR/dialogues/)
##   "npcs": [{"id": "gabriel", "sprite": "mentor", "cell": [x, y],
##             "facing": "left", "dialogue": "gabriel_intro"}],
##   (NPC com "duel": id do duels.json, sem "dialogue"; Módulo 9)
##   (NPC com "if": condição do EventData; só aparece quando vale; Módulo 10a)
##   "rest": spawn do ponto de descanso (opcional, Módulo 9),
##   "props": [{"id": "seal", "sprite": "seal_stone", "cell": [x, y], "dialogue": "seal"}]
## }
## Porta com "locked" fica fechada até GameState.is_door_open(id); NPCs e objetos
## (props: sprite do TileCatalog.PROPS, botão "Examinar") são sólidos.
## Use MapData.parse(); se [member error] não estiver vazio, o mapa é inválido.

var id: String = ""
var display_name: String = ""
var size: Vector2i = Vector2i.ZERO
## Vector2i → nome do tile de chão
var ground: Dictionary = {}
## Vector2i → nome do objeto (só células com objeto)
var objects: Dictionary = {}
## nome → Vector2i
var spawns: Dictionary = {}
## Array de {"cell": Vector2i, "to": String, "spawn": String, "id": String,
##   "locked_dialogue": String} (id e locked_dialogue vazios quando não há)
var doors: Array = []
## Arquivo de diálogos do mapa (id; vazio se o mapa não tem falas)
var dialogue_file: String = ""
## Array de {"id", "sprite", "cell": Vector2i, "facing", "dialogue"}
var npcs: Array = []
## Array de {"id", "sprite", "cell": Vector2i, "dialogue"} (objetos que se examinam)
var props: Array = []
## Spawn do ponto de descanso (Módulo 9; "" = o mapa não tem).
var rest: String = ""
var _npc_cells: Dictionary = {}
var error: String = ""

## Limite de tamanho (em células) e formato de ids de mapa/spawn: evita mapas
## gigantes e destinos como "../x" virando caminho de arquivo.
const MAX_SIDE := 256
const ID_PATTERN := "^[a-z0-9_]{1,32}$"


static func load_file(path: String) -> MapData:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return _fail("arquivo de mapa vazio ou inexistente: %s" % path)
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		return _fail("JSON inválido em %s" % path)
	return parse(parsed)


static func parse(d: Dictionary) -> MapData:
	var m := MapData.new()
	m.id = str(d.get("id", ""))
	m.display_name = str(d.get("name", m.id))
	if m.id.is_empty():
		return _fail("mapa sem 'id'")
	if not is_valid_id(m.id):
		return _fail("id de mapa inválido: '%s'" % m.id)

	var legend = d.get("legend")
	if not legend is Dictionary or legend.is_empty():
		return _fail("%s: 'legend' ausente" % m.id)
	for key in legend:
		if str(key).length() != 1:
			return _fail("%s: chave de legenda '%s' deve ter 1 caractere" % [m.id, key])
		var entry = legend[key]
		if not entry is Dictionary or not entry.has("ground"):
			return _fail("%s: legenda '%s' sem 'ground'" % [m.id, key])
		for field in ["ground", "object"]:
			if entry.has(field) and not TileCatalog.has(str(entry[field])):
				return _fail("%s: tile desconhecido '%s' na legenda '%s'" % [m.id, entry[field], key])

	var rows = d.get("rows")
	if not rows is Array or rows.is_empty():
		return _fail("%s: 'rows' ausente" % m.id)
	if rows.size() > MAX_SIDE:
		return _fail("%s: mapa com mais de %d linhas" % [m.id, MAX_SIDE])
	var width := str(rows[0]).length()
	if width == 0 or width > MAX_SIDE:
		return _fail("%s: largura inválida (%d)" % [m.id, width])
	for y in rows.size():
		var row := str(rows[y])
		if row.length() != width:
			return _fail("%s: linha %d tem %d colunas (esperado %d)" % [m.id, y, row.length(), width])
		for x in width:
			var ch := row[x]
			if not legend.has(ch):
				return _fail("%s: caractere '%s' em (%d,%d) não está na legenda" % [m.id, ch, x, y])
			var cell := Vector2i(x, y)
			m.ground[cell] = str(legend[ch]["ground"])
			if legend[ch].has("object"):
				m.objects[cell] = str(legend[ch]["object"])
	m.size = Vector2i(width, rows.size())

	var spawns = d.get("spawns", {})
	if not spawns is Dictionary or spawns.is_empty():
		return _fail("%s: precisa de ao menos um 'spawn'" % m.id)
	for spawn_name in spawns:
		var cell = _cell(spawns[spawn_name])
		if cell == null or not m.contains(cell):
			return _fail("%s: spawn '%s' fora do mapa" % [m.id, spawn_name])
		if m.is_blocked(cell):
			return _fail("%s: spawn '%s' em célula sólida" % [m.id, spawn_name])
		m.spawns[str(spawn_name)] = cell

	var door_list = d.get("doors", [])
	if not door_list is Array:
		return _fail("%s: 'doors' deve ser uma lista" % m.id)
	for door in door_list:
		if not door is Dictionary:
			return _fail("%s: porta deve ser um objeto" % m.id)
		var cell = _cell(door.get("cell"))
		if cell == null or not m.contains(cell):
			return _fail("%s: porta fora do mapa" % m.id)
		if str(door.get("to", "")).is_empty() or str(door.get("spawn", "")).is_empty():
			return _fail("%s: porta em %s sem 'to' ou 'spawn'" % [m.id, cell])
		if not is_valid_id(str(door["to"])) or not is_valid_id(str(door["spawn"])):
			return _fail("%s: porta em %s com destino inválido" % [m.id, cell])
		if m.spawns.values().has(cell):
			return _fail("%s: porta em %s em cima de um spawn" % [m.id, cell])
		var door_id := str(door.get("id", ""))
		if not door_id.is_empty() and (not is_valid_id(door_id) or m.doors.any(func(o): return o["id"] == door_id)):
			return _fail("%s: porta em %s com id inválido ou repetido" % [m.id, cell])
		var locked_dialogue := ""
		if door.has("locked"):
			var lk = door["locked"]
			if door_id.is_empty() or not lk is Dictionary or not is_valid_id(str(lk.get("dialogue", ""))):
				return _fail("%s: porta trancada em %s precisa de 'id' e 'locked.dialogue'" % [m.id, cell])
			locked_dialogue = str(lk["dialogue"])
		m.doors.append({"cell": cell, "to": str(door["to"]), "spawn": str(door["spawn"]),
			"id": door_id, "locked_dialogue": locked_dialogue})

	m.dialogue_file = str(d.get("dialogues", ""))
	if not m.dialogue_file.is_empty() and not is_valid_id(m.dialogue_file):
		return _fail("%s: 'dialogues' inválido" % m.id)

	var npc_list = d.get("npcs", [])
	if not npc_list is Array:
		return _fail("%s: 'npcs' deve ser uma lista" % m.id)
	var door_cells := m.doors.map(func(o): return o["cell"])
	for npc in npc_list:
		if not npc is Dictionary:
			return _fail("%s: NPC deve ser um objeto" % m.id)
		var nid := str(npc.get("id", ""))
		if not is_valid_id(nid) or m.npcs.any(func(o): return o["id"] == nid):
			return _fail("%s: NPC com id inválido ou repetido: '%s'" % [m.id, nid])
		var ncell = _cell(npc.get("cell"))
		if ncell == null or not m.contains(ncell) or m.is_blocked(ncell):
			return _fail("%s: NPC '%s' fora do mapa ou em célula sólida" % [m.id, nid])
		if m.spawns.values().has(ncell) or door_cells.has(ncell):
			return _fail("%s: NPC '%s' em cima de spawn ou porta" % [m.id, nid])
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if door_cells.has(ncell + step):
				return _fail("%s: NPC '%s' colado numa porta (bloquearia a passagem)" % [m.id, nid])
		var facing := str(npc.get("facing", "down"))
		if not facing in MovementMath.FACING_NAMES:
			return _fail("%s: NPC '%s' com direção inválida" % [m.id, nid])
		var sprite := str(npc.get("sprite", ""))
		var dlg := str(npc.get("dialogue", ""))
		# Rival ou guardião (Módulo 9): as falas vêm do duels.json, não do diálogo.
		var duel := str(npc.get("duel", ""))
		if npc.has("duel") and not is_valid_id(duel):
			return _fail("%s: NPC '%s' com 'duel' inválido" % [m.id, nid])
		if not is_valid_id(sprite) or (duel.is_empty() and not is_valid_id(dlg)):
			return _fail("%s: NPC '%s' precisa de 'sprite' e 'dialogue'" % [m.id, nid])
		if not dlg.is_empty() and not duel.is_empty():
			return _fail("%s: NPC '%s' com duelo não usa 'dialogue'" % [m.id, nid])
		if duel.is_empty() and m.dialogue_file.is_empty():
			return _fail("%s: NPC '%s' exige 'dialogues' no mapa" % [m.id, nid])
		# Só aparece com a condição (Módulo 10a); sem "if", sempre.
		var cond = npc.get("if", {})
		var why := EventData.check_condition(cond)
		if not why.is_empty():
			return _fail("%s: NPC '%s': %s" % [m.id, nid, why])
		m.npcs.append({"id": nid, "sprite": sprite, "cell": ncell, "facing": facing, "dialogue": dlg,
			"duel": duel, "facing_given": npc.has("facing"), "if": cond})
		m._npc_cells[ncell] = true
	var prop_list = d.get("props", [])
	if not prop_list is Array:
		return _fail("%s: 'props' deve ser uma lista" % [m.id])
	for prop in prop_list:
		if not prop is Dictionary:
			return _fail("%s: objeto deve ser um dicionário" % [m.id])
		var pid := str(prop.get("id", ""))
		if not is_valid_id(pid) or m.props.any(func(o): return o["id"] == pid) or m.npcs.any(func(o): return o["id"] == pid):
			return _fail("%s: objeto com id inválido ou repetido: '%s'" % [m.id, pid])
		var pcell = _cell(prop.get("cell"))
		if pcell == null or not m.contains(pcell) or m.is_blocked(pcell):
			return _fail("%s: objeto '%s' fora do mapa ou em célula sólida" % [m.id, pid])
		if m.spawns.values().has(pcell) or door_cells.has(pcell):
			return _fail("%s: objeto '%s' em cima de spawn ou porta" % [m.id, pid])
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if door_cells.has(pcell + step):
				return _fail("%s: objeto '%s' colado numa porta (bloquearia a passagem)" % [m.id, pid])
		var psprite := str(prop.get("sprite", ""))
		if not TileCatalog.PROPS.has(psprite):
			return _fail("%s: objeto '%s' com sprite desconhecido '%s'" % [m.id, pid, psprite])
		var pdlg := str(prop.get("dialogue", ""))
		if not is_valid_id(pdlg) or m.dialogue_file.is_empty():
			return _fail("%s: objeto '%s' precisa de 'dialogue' e de 'dialogues' no mapa" % [m.id, pid])
		m.props.append({"id": pid, "sprite": psprite, "cell": pcell, "dialogue": pdlg})
		m._npc_cells[pcell] = true
	if m.doors.any(func(o): return not o["locked_dialogue"].is_empty()) and m.dialogue_file.is_empty():
		return _fail("%s: porta trancada exige 'dialogues' no mapa" % m.id)
	m.rest = str(d.get("rest", ""))
	if not m.rest.is_empty() and not m.spawns.has(m.rest):
		return _fail("%s: 'rest' deve ser um spawn do mapa" % m.id)
	return m


static var _id_re: RegEx


static func is_valid_id(value: String) -> bool:
	if _id_re == null:
		_id_re = RegEx.create_from_string(ID_PATTERN)
	return _id_re.search(value) != null


func contains(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y


## Bloqueado só pelo terreno (fora do mapa, chão ou objeto sólido), sem contar
## NPCs e objetos que se examinam: o mundo soma os que estão de fato no mapa
## (NPC com condição pode não estar; NPC de evento anda; Módulo 10a).
func blocks_terrain(cell: Vector2i) -> bool:
	if not contains(cell):
		return true
	if objects.has(cell) and TileCatalog.is_solid(objects[cell]):
		return true
	return TileCatalog.is_solid(ground[cell])


func is_blocked(cell: Vector2i) -> bool:
	if not contains(cell):
		return true
	if _npc_cells.has(cell):
		return true
	if objects.has(cell) and TileCatalog.is_solid(objects[cell]):
		return true
	return TileCatalog.is_solid(ground[cell])


## Tamanho do mapa em pixels.
func pixel_size() -> Vector2:
	return Vector2(size * TileCatalog.TILE_SIZE)


## Centro da célula em pixels.
static func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell * TileCatalog.TILE_SIZE) + Vector2.ONE * TileCatalog.TILE_SIZE / 2.0


static func _cell(value) -> Variant:
	if value is Array and value.size() == 2:
		return Vector2i(int(value[0]), int(value[1]))
	return null


## Mapa vazio com [member error] preenchido (para quem chama tratar como inválido).
static func invalid(message: String) -> MapData:
	return _fail(message)


static func _fail(message: String) -> MapData:
	var m := MapData.new()
	m.error = message
	return m
