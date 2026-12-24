extends GutTest
## Módulo 7: formato do save e migração.


func _ok() -> Dictionary:
	return SaveData.build("village", Vector2i(14, 12), "down",
		["house_key", "door_open.house", "done.lg.tutorial.sequencia.001"], 754.6)


func test_montar_e_validar() -> void:
	var d := _ok()
	assert_eq(SaveData.validate(d), "")
	assert_eq(d["schema_version"], SaveData.SCHEMA_VERSION)
	assert_eq(d["play_seconds"], 754)
	assert_eq(d["flags"], ["done.lg.tutorial.sequencia.001", "door_open.house", "house_key"], "flags em ordem (save estável)")
	assert_eq(SaveData.cell_of(d), Vector2i(14, 12))


func test_ida_e_volta_pelo_json() -> void:
	var d := _ok()
	var back = JSON.parse_string(JSON.stringify(d))
	assert_eq(SaveData.validate(back), "", "números do JSON viram float e continuam válidos")
	assert_eq(SaveData.cell_of(back), Vector2i(14, 12))


func test_sem_dado_pessoal() -> void:
	assert_eq(_ok().keys().size(), SaveData.FIELDS.size())
	for k in _ok():
		assert_true(k in SaveData.FIELDS)


func test_cada_campo_invalido_e_recusado() -> void:
	var cases := {
		"schema_version": 99, "game_version": 7, "saved_at": [], "play_seconds": -1,
		"map": "../fora", "cell": [1], "facing": "diagonal", "flags": "house_key",
	}
	for field in cases:
		var d := _ok()
		d[field] = cases[field]
		assert_ne(SaveData.validate(d), "", "campo %s inválido" % field)
	var missing := _ok()
	missing.erase("map")
	assert_ne(SaveData.validate(missing), "", "campo ausente")
	var extra := _ok()
	extra["email"] = "x"
	assert_ne(SaveData.validate(extra), "", "campo desconhecido (nada de dado pessoal)")
	assert_ne(SaveData.validate([]), "", "não é objeto")
	var frac := _ok()
	frac["cell"] = [1.5, 2]
	assert_ne(SaveData.validate(frac), "", "célula fracionária")


func test_flags_com_formato_estranho() -> void:
	for bad in ["", "Casa", "a b", "../x", "x..y", "a.b.c.d.e.f.g", 3, null, "x".repeat(41)]:
		var d := _ok()
		d["flags"] = [bad]
		assert_ne(SaveData.validate(d), "", "flag %s" % [bad])


func test_limite_de_flags() -> void:
	var d := _ok()
	var many := []
	for i in SaveData.MAX_FLAGS + 1:
		many.append("f%d" % i)
	d["flags"] = many
	assert_ne(SaveData.validate(d), "")


# --- migração ---------------------------------------------------------------

func test_versao_atual_passa_intacta() -> void:
	var r := SaveMigrator.migrate(_ok())
	assert_eq(r["result"], SaveMigrator.Result.OK)
	assert_eq(r["data"], _ok().merged({"saved_at": r["data"]["saved_at"]}, true))


func test_v0_vira_v1() -> void:
	var v0 := {"schema_version": 0, "game_version": "0.6.9", "saved_at": "x", "play_seconds": 10,
		"map": "village", "position": [232.0, 200.0], "facing": "up",
		"flags": {"house_key": true, "velha": false}}
	var r := SaveMigrator.migrate(v0)
	assert_eq(r["result"], SaveMigrator.Result.OK)
	assert_eq(SaveData.validate(r["data"]), "")
	assert_eq(SaveData.cell_of(r["data"]), Vector2i(14, 12))
	assert_eq(r["data"]["flags"], ["house_key"])


func test_versao_mais_nova_e_recusada() -> void:
	var d := _ok()
	d["schema_version"] = SaveData.SCHEMA_VERSION + 1
	assert_eq(SaveMigrator.migrate(d)["result"], SaveMigrator.Result.TOO_NEW)


func test_lixo_e_invalido() -> void:
	for bad in [null, "x", {}, {"schema_version": "1"}, {"schema_version": -3}, {"schema_version": 0}]:
		assert_eq(SaveMigrator.migrate(bad)["result"], SaveMigrator.Result.INVALID, "%s" % [bad])


## M7-02: v0 com tipos errados é recusada sem derrubar o script.
func test_v0_com_tipos_errados_e_recusada() -> void:
	for bad in [{"position": [{}, 1], "flags": {}}, {"position": [1, 2], "flags": {}, "play_seconds": {}},
			{"position": ["a", 2], "flags": {}}]:
		var v0: Dictionary = bad.duplicate()
		v0["schema_version"] = 0
		assert_eq(SaveMigrator.migrate(v0)["result"], SaveMigrator.Result.INVALID, str(bad))


# --- schema 2 (Módulo 9) --------------------------------------------------------

func test_schema_2_guarda_experiencia_e_descanso() -> void:
	var d := SaveData.build("village", Vector2i(14, 12), "down", [], 10, 70, "house", "entry")
	assert_eq(SaveData.validate(d), "")
	assert_eq([d["xp"], d["rest_map"], d["rest_spawn"]], [70, "house", "entry"])
	assert_eq(SaveData.build("village", Vector2i(1, 1), "down", [], 0, Progression.MAX_XP + 5)["xp"], Progression.MAX_XP, "teto")


func test_schema_2_campos_invalidos() -> void:
	var cases := {
		"xp negativa": {"xp": -1}, "xp acima do teto": {"xp": Progression.MAX_XP + 1}, "xp texto": {"xp": "10"},
		"rest_map inválido": {"rest_map": "../x", "rest_spawn": "entry"},
		"rest_spawn sem rest_map": {"rest_spawn": "entry"},
		"rest_map sem rest_spawn": {"rest_map": "house"},
		"rest_map número": {"rest_map": 3, "rest_spawn": "entry"},
	}
	for k in cases:
		var d := _ok()
		d.merge(cases[k], true)
		assert_ne(SaveData.validate(d), "", k)


func test_v1_vira_v2() -> void:
	var v1 := _ok()
	v1["schema_version"] = 1
	for k in ["xp", "rest_map", "rest_spawn"]:
		v1.erase(k)
	var r := SaveMigrator.migrate(v1)
	assert_eq(r["result"], SaveMigrator.Result.OK)
	assert_eq(SaveData.validate(r["data"]), "")
	assert_eq([r["data"]["xp"], r["data"]["rest_map"], r["data"]["rest_spawn"]], [0, "", ""])
	assert_eq(r["data"]["flags"], v1["flags"], "o resto fica igual")


func test_v1_vira_v2_com_a_experiencia_dos_desafios_feitos() -> void:
	# M9-02: o save antigo não perde a experiência dos desafios já feitos.
	var v1 := _ok()
	v1["schema_version"] = 1
	v1["flags"] = ["done.lg.tutorial.sequencia.001", "done.lg.tutorial.desvio.001", "house_key", "done.sumiu"]
	for k in ["xp", "rest_map", "rest_spawn"]:
		v1.erase(k)
	var pts := func(id: String) -> int:
		return int(ContentDB.get_challenge(id).get("points", 0)) if ContentDB.has_challenge(id) else 0
	var want := 0
	for id in ["lg.tutorial.sequencia.001", "lg.tutorial.desvio.001"]:
		want += int(ContentDB.get_challenge(id)["points"])
	assert_gt(want, 0)
	var r := SaveMigrator.migrate(v1, pts)
	assert_eq(r["result"], SaveMigrator.Result.OK)
	assert_eq(r["data"]["xp"], want, "soma dos pontos; desafio que sumiu vale 0")
	assert_eq(SaveData.validate(r["data"]), "")
	assert_eq(SaveMigrator.migrate(v1, func(_id: String) -> int: return 999999)["data"]["xp"], Progression.MAX_XP, "teto")
