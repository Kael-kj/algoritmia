class_name SaveData
extends RefCounted
## Formato do save (Módulo 7). Lógica pura: monta e valida o dicionário que o
## SaveManager grava em JSON. Nada de dado pessoal: só onde o herói está, as
## flags do progresso e o tempo de jogo.
##
## {
##   "schema_version": 1, "game_version": "0.7.0", "saved_at": "2026-12-23T10:00:00",
##   "play_seconds": 754, "map": "village", "cell": [14, 12], "facing": "down",
##   "flags": ["door_open.house", "done.lg.tutorial.sequencia.001", "house_key"],
##   "xp": 70, "rest_map": "house", "rest_spawn": "entry"
## }
## Schema 2 (Módulo 9): experiência e ponto de descanso ("" = o início do jogo novo).
## O nível não é salvo: sai do xp (Progression).

const SCHEMA_VERSION := 2
const MAX_FLAGS := 2000
const MAX_BYTES := 64 * 1024
## Flags: ids em minúsculas separados por ponto (house_key, door_open.house,
## done.lg.tutorial.ordem.001).
const FLAG_PATTERN := "^[a-z0-9_]{1,40}(\\.[a-z0-9_]{1,40}){0,5}$"
const FIELDS := ["schema_version", "game_version", "saved_at", "play_seconds", "map", "cell", "facing", "flags",
	"xp", "rest_map", "rest_spawn"]

static var _flag_re: RegEx


## Monta o save a partir do estado atual.
static func build(map_id: String, cell: Vector2i, facing: String, flags: Array, play_seconds: float,
		xp := 0, rest_map := "", rest_spawn := "") -> Dictionary:
	var sorted := flags.duplicate()
	sorted.sort()
	return {
		"schema_version": SCHEMA_VERSION,
		"game_version": str(ProjectSettings.get_setting("application/config/version", "")),
		"saved_at": Time.get_datetime_string_from_system(),
		"play_seconds": int(play_seconds),
		"map": map_id,
		"cell": [cell.x, cell.y],
		"facing": facing,
		"flags": sorted,
		"xp": Progression.clamp_xp(xp),
		"rest_map": rest_map,
		"rest_spawn": rest_spawn,
	}


static func is_valid_flag(flag: Variant) -> bool:
	if not flag is String:
		return false
	if _flag_re == null:
		_flag_re = RegEx.create_from_string(FLAG_PATTERN)
	return _flag_re.search(flag) != null


# texto técnico: início (motivos de save inválido vão só para o log)
## Confere um save já migrado para a versão atual. Devolve "" se está bom, ou
## o motivo (para o log; o jogador vê só o aviso genérico).
static func validate(d: Variant) -> String:
	if not d is Dictionary:
		return "não é um objeto"
	for f in FIELDS:
		if not d.has(f):
			return "campo '%s' ausente" % f
	for k in d:
		if not k in FIELDS:
			return "campo desconhecido '%s'" % k
	if not _is_int(d["schema_version"]) or int(d["schema_version"]) != SCHEMA_VERSION:
		return "schema_version diferente de %d" % SCHEMA_VERSION
	if not d["game_version"] is String or not d["saved_at"] is String:
		return "game_version/saved_at devem ser texto"
	if not _is_int(d["play_seconds"]) or int(d["play_seconds"]) < 0:
		return "play_seconds inválido"
	if not d["map"] is String or not MapData.is_valid_id(d["map"]):
		return "mapa inválido"
	var c = d["cell"]
	if not c is Array or c.size() != 2 or not _is_int(c[0]) or not _is_int(c[1]):
		return "cell inválida"
	if not d["facing"] in MovementMath.FACING_NAMES:
		return "facing inválido"
	var flags = d["flags"]
	if not flags is Array or flags.size() > MAX_FLAGS:
		return "flags devem ser uma lista de até %d" % MAX_FLAGS
	for flag in flags:
		if not is_valid_flag(flag):
			return "flag inválida: %s" % [flag]
	if not _is_int(d["xp"]) or int(d["xp"]) < 0 or int(d["xp"]) > Progression.MAX_XP:
		return "xp fora de 0..%d" % Progression.MAX_XP
	for k in ["rest_map", "rest_spawn"]:
		if not d[k] is String or (not d[k].is_empty() and not MapData.is_valid_id(d[k])):
			return "%s inválido" % k
	if d["rest_map"].is_empty() != d["rest_spawn"].is_empty():
		return "rest_map e rest_spawn vêm juntos"
	return ""
# texto técnico: fim


static func cell_of(d: Dictionary) -> Vector2i:
	return Vector2i(int(d["cell"][0]), int(d["cell"][1]))


## Número inteiro vindo do JSON (o Godot lê todo número como float).
static func _is_int(v: Variant) -> bool:
	return (v is int) or (v is float and is_finite(v) and v == floorf(v))
