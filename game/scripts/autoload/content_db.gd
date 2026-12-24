extends Node
## Desafios do jogo (Módulo 4), lidos de content/pt_BR/: manifest.json lista as
## regiões; cada desafio passa pelo ContentLinter e só os válidos são indexados
## (o CI já reprova conteúdo inválido; aqui é a segunda barreira).

const ROOT := "res://content/pt_BR/"

var content_version: int = 0
## Textos da interface (content/pt_BR/ui.json): rótulos, frases e o mentor das dicas.
var ui: Dictionary = {}

var _challenges: Dictionary = {}  # id → desafio
var _by_region: Dictionary = {}   # região → Array de ids, na ordem do arquivo
var _duels: Dictionary = {}       # id → duelo (Módulo 9)
var _events: Dictionary = {}      # id do mapa → [evento] (Módulo 10a)
var _journey: Dictionary = {"seals": [], "achievements": [], "journal": []}  # Módulo 10b
const _SERVICE := preload("res://scripts/autoload/challenge_service.gd")


func _ready() -> void:
	load_from(ROOT)


## (Re)carrega o conteúdo de [param root]; devolve o número de desafios válidos.
func load_from(root: String) -> int:
	_challenges = {}
	_by_region = {}
	_duels = {}
	_events = {}
	content_version = 0
	_journey = {"seals": [], "achievements": [], "journal": []}
	var ui_data = _read(root + "ui.json")
	ui = ui_data if ui_data is Dictionary else {}
	var manifest = _read(root + "manifest.json")
	if not manifest is Dictionary or not ContentLinter.is_int(manifest.get("schema_version")) \
			or int(manifest["schema_version"]) != ContentLinter.SCHEMA_VERSION:
		push_error("ContentDB: manifesto ausente ou com schema_version não suportado em %s" % [root])
		return 0
	var version = manifest.get("content_version")
	if ContentLinter.is_int(version) and int(version) >= 1:
		content_version = int(version)
	else:
		push_error("ContentDB: 'content_version' inválido no manifesto: %s" % [version])
	var regions = manifest.get("regions", [])
	if not regions is Array:
		push_error("ContentDB: 'regions' do manifesto não é uma lista")
		return 0
	var linter := ContentLinter.new()
	for name in regions:
		if not name is String or not MapData.is_valid_id(name):
			push_error("ContentDB: nome de região inválido no manifesto: %s" % [name])
			continue
		var where := "regions/%s.json" % [name]
		var region = _read(root + where)
		if not region is Dictionary:
			push_error("ContentDB: %s ausente ou com JSON inválido" % [where])
			continue
		linter.errors = []
		var valid := linter.check_region(region, where, name)
		for e in linter.errors:
			push_error("ContentDB: " + ContentLinter.format(e))
		for c in valid:
			var id := str(c["id"])
			if _challenges.has(id):
				push_error("ContentDB: id repetido '%s' em %s; mantido o primeiro" % [id, where])
				continue
			_challenges[id] = c
			if not _by_region.has(name):
				_by_region[name] = []
			_by_region[name].append(id)
	_load_duels(root)
	_load_events(root)
	_load_journey(root)
	if OS.is_debug_build():
		print("[content] ContentDB: %d desafios (conteúdo v%d)" % [_challenges.size(), content_version])
	return _challenges.size()


## Texto da interface pela chave (a própria chave se faltar: aparece e o linter acusa).
func text(key: String) -> String:
	var v = ui.get(key)
	return v if v is String else key


## Quem fala as dicas: {"name", "sprite"} (vazio se ui.json não tiver).
func mentor() -> Dictionary:
	var m = ui.get("mentor")
	return (m as Dictionary).duplicate() if m is Dictionary else {"name": "", "sprite": ""}


func has_challenge(id: String) -> bool:
	return _challenges.has(id)


## Cópia do desafio (quem usa não altera o banco); {} se não existir.
func get_challenge(id: String) -> Dictionary:
	if not _challenges.has(id):
		return {}
	return (_challenges[id] as Dictionary).duplicate(true)


## Ids dos desafios de uma região, na ordem do arquivo.
func challenges_in_region(region: String) -> Array:
	return (_by_region.get(region, []) as Array).duplicate()


func has_duel(id: String) -> bool:
	return _duels.has(id)


## Cópia do duelo; {} se não existir.
func get_duel(id: String) -> Dictionary:
	return (_duels[id] as Dictionary).duplicate(true) if _duels.has(id) else {}


## Tipo do desafio [param id] ("" se não existe).
func challenge_type(id: String) -> String:
	return str(_challenges[id]["type"]) if _challenges.has(id) else ""


## Duelos válidos de duels.json (sem o arquivo, nenhum duelo).
func _load_duels(root: String) -> void:
	var data = _read(root + "duels.json")
	if data == null:
		return
	var parsed := DuelData.parse(data, challenge_type, _SERVICE.SUPPORTED.keys())
	for e in parsed["errors"]:
		push_error("ContentDB: duels.json: %s: %s" % [e["id"], e["message"]])
	_duels = parsed["duels"]

func count() -> int:
	return _challenges.size()


static func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


## Eventos válidos de events.json (só o formato: os mapas e diálogos são
## conferidos pelo verificador no build). Sem o arquivo, nenhum evento.
func _load_events(root: String) -> void:
	var data = _read(root + "events.json")
	if data == null:
		return
	var parsed := EventData.parse(data)
	for e in parsed["errors"]:
		push_error("ContentDB: events.json: %s: %s" % [e["id"], e["message"]])
	_events = parsed["events"]


## Eventos do mapa [param map_id], na ordem do arquivo (cópias).
func events_for(map_id: String) -> Array:
	return (_events.get(map_id, []) as Array).duplicate(true)


## Ids dos duelos válidos.
func duel_ids() -> Array:
	return _duels.keys()


## Selos, conquistas e diário (Módulo 10b): só os itens válidos.
func _load_journey(root: String) -> void:
	var files := [_read(root + "journey.json"), _read(root + "achievements.json"), _read(root + "journal.json")]
	if files.all(func(f): return f == null):
		return  # conteúdo sem a jornada (os de teste): nada a mostrar
	var parsed := JourneyData.parse(files[0], files[1], files[2], has_challenge)
	for e in parsed["errors"]:
		push_error("ContentDB: %s: %s" % [e["where"], e["message"]])
	parsed.erase("errors")
	_journey = parsed


## Os 8 Selos: [{"n", "name", "concept"}].
func seals() -> Array:
	return (_journey["seals"] as Array).duplicate(true)


func achievements() -> Array:
	return (_journey["achievements"] as Array).duplicate(true)


func journal_entries() -> Array:
	return (_journey["journal"] as Array).duplicate(true)
