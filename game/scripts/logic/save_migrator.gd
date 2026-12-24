class_name SaveMigrator
extends RefCounted
## Leva um save antigo até SaveData.SCHEMA_VERSION, uma versão por vez
## (Módulo 7). Cada mudança de formato nos próximos módulos ganha um passo aqui
## e um teste.

enum Result { OK, TOO_NEW, INVALID }

## Versão 0: formato fictício dos testes (pré-lançamento), com "position" em
## pixels e flags num dicionário. Serve para provar o caminho de migração.
const STEPS := {0: "_v0_to_v1", 1: "_v1_to_v2"}


## Devolve {"result": Result, "data": Dictionary}. TOO_NEW: save de uma versão
## mais nova do jogo; quem chama não deve gravar por cima.
## [param points]: pontos de um desafio pelo id (a 1 → 2 recalcula a experiência dos
## desafios já feitos, M9-02). Sem ele, cada desafio vale 0.
static func migrate(d: Variant, points := Callable()) -> Dictionary:
	if not d is Dictionary or not d.has("schema_version"):
		return {"result": Result.INVALID, "data": {}}
	var v = d["schema_version"]
	if not (v is int or (v is float and v == floorf(v))):
		return {"result": Result.INVALID, "data": {}}
	var version := int(v)
	if version > SaveData.SCHEMA_VERSION:
		return {"result": Result.TOO_NEW, "data": {}}
	var data: Dictionary = d.duplicate(true)
	while version < SaveData.SCHEMA_VERSION:
		if not STEPS.has(version):
			return {"result": Result.INVALID, "data": {}}
		data = Callable(SaveMigrator, STEPS[version]).call(data, points)
		if data.is_empty():
			return {"result": Result.INVALID, "data": {}}
		version += 1
		data["schema_version"] = version
	return {"result": Result.OK, "data": data}


static func _v0_to_v1(d: Dictionary, _points: Callable) -> Dictionary:
	var pos = d.get("position")
	var flags = d.get("flags")
	if not pos is Array or pos.size() != 2 or not flags is Dictionary:
		return {}
	var seconds = d.get("play_seconds", 0)
	for n in [pos[0], pos[1], seconds]:
		if not (n is int or n is float):  # float()/int() de outro tipo derruba o script (M7-02)
			return {}
	var out := {
		"game_version": str(d.get("game_version", "")),
		"saved_at": str(d.get("saved_at", "")),
		"play_seconds": int(seconds),
		"map": str(d.get("map", "")),
		"cell": [int(floor(float(pos[0]) / TileCatalog.TILE_SIZE)), int(floor(float(pos[1]) / TileCatalog.TILE_SIZE))],
		"facing": str(d.get("facing", "down")),
		"flags": flags.keys().filter(func(k): return flags[k] == true),
	}
	return out


## Schema 2 (Módulo 9): sem experiência nem descanso ainda.
static func _v1_to_v2(d: Dictionary, points: Callable) -> Dictionary:
	var out := d.duplicate(true)
	# A experiência dos desafios já feitos (antes do schema 2 não era guardada).
	var xp := 0
	var flags = d.get("flags")
	if points.is_valid() and flags is Array:
		for f in flags:
			if f is String and f.begins_with(DialogueRunner.DONE_PREFIX):
				xp += int(points.call(f.trim_prefix(DialogueRunner.DONE_PREFIX)))
	out["xp"] = Progression.clamp_xp(xp)
	out["rest_map"] = ""
	out["rest_spawn"] = ""
	return out
