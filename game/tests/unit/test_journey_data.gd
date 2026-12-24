extends GutTest
## Módulo 10b: formato dos Selos, das conquistas e do diário, e as regras puras
## das conquistas (Achievements).

const ROOT := "res://content/pt_BR/"

var journey: Dictionary
var achievements: Dictionary
var journal: Dictionary


func before_each() -> void:
	journey = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "journey.json"))
	achievements = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "achievements.json"))
	journal = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "journal.json"))


func _parse(exists := Callable()) -> Dictionary:
	return JourneyData.parse(journey, achievements, journal, exists)


func test_conteudo_real_passa() -> void:
	var p := _parse(ContentDB.has_challenge)
	assert_eq(p["errors"], [])
	assert_eq(p["seals"].size(), JourneyData.SEAL_COUNT)
	assert_gte(p["achievements"].size(), 6)
	assert_gte(p["journal"].size(), 6)


func test_selos_invalidos() -> void:
	var cases := {
		"7 Selos": func(): journey["seals"].pop_back(),
		"fora de ordem": func(): journey["seals"][1]["n"] = 5,
		"nome longo": func(): journey["seals"][0]["name"] = "x".repeat(JourneyData.MAX_SEAL_NAME + 1),
		"conceito vazio": func(): journey["seals"][2]["concept"] = " ",
		"campo desconhecido": func(): journey["seals"][3]["cor"] = "azul",
		"sem a lista": func(): journey = {"selos": []},
	}
	for k in cases:
		before_each()
		cases[k].call()
		assert_gt(_parse()["errors"].size(), 0, k)


func test_conquistas_invalidas() -> void:
	var ach := func(when) -> void: achievements["achievements"][0]["when"] = when
	var cases := {
		"id inválido": func(): achievements["achievements"][0]["id"] = "Com Espaço",
		"id repetido": func(): achievements["achievements"][1]["id"] = achievements["achievements"][0]["id"],
		"sem descrição": func(): achievements["achievements"][0].erase("description"),
		"nome longo": func(): achievements["achievements"][0]["name"] = "x".repeat(JourneyData.MAX_ACH_NAME + 1),
		"duas condições": func(): ach.call({"level": 3, "seals": 1}),
		"condição desconhecida": func(): ach.call({"moedas": 3}),
		"nível 1": func(): ach.call({"level": 1}),
		"nível acima do máximo": func(): ach.call({"level": Progression.max_level() + 1}),
		"9 Selos": func(): ach.call({"seals": 9}),
		"zero desafios": func(): ach.call({"challenges": 0}),
		"número quebrado": func(): ach.call({"duels": 1.5}),
		"flag inválida": func(): ach.call({"flag": "Flag Ruim"}),
		"campo desconhecido": func(): achievements["achievements"][0]["icone"] = "x",
	}
	for k in cases:
		before_each()
		cases[k].call()
		assert_eq(_parse()["errors"].size(), 1, k)


func test_diario_invalido() -> void:
	var cases := {
		"título longo": func(): journal["entries"][0]["title"] = "x".repeat(JourneyData.MAX_TITLE + 1),
		"texto longo": func(): journal["entries"][0]["text"] = "x".repeat(JourneyData.MAX_JOURNAL_TEXT + 1),
		"exemplo longo": func(): journal["entries"][0]["example"] = "andar\n".repeat(JourneyData.MAX_EXAMPLE_LINES) + "andar",
		"sem condição": func(): journal["entries"][0].erase("if"),
		"duas condições": func(): journal["entries"][0]["if"] = {"flag": "a", "done": "b"},
		"desafio inexistente": func(): journal["entries"][0]["if"] = {"done": "lg.tutorial.nao_existe.001"},
		"id repetido": func(): journal["entries"][1]["id"] = journal["entries"][0]["id"],
	}
	for k in cases:
		before_each()
		cases[k].call()
		assert_eq(_parse(ContentDB.has_challenge)["errors"].size(), 1, k)


func test_sem_a_lista_de_desafios_so_confere_o_formato() -> void:
	journal["entries"][0]["if"] = {"done": "lg.tutorial.nao_existe.001"}
	assert_eq(_parse()["errors"], [], "o jogo carrega sem conferir referências")


func test_estado_vem_das_flags() -> void:
	var s := Achievements.state(["seal.1", "done.a", "done.b", "duel.won.x", "outra"], 2)
	assert_eq([s["seals"], s["challenges"], s["duels"], s["level"]], [1, 2, 1, 2])
	assert_true(Achievements.met({"challenges": 2}, s))
	assert_false(Achievements.met({"challenges": 3}, s))
	assert_true(Achievements.met({"seals": 1}, s))
	assert_true(Achievements.met({"duels": 1}, s))
	assert_true(Achievements.met({"level": 2}, s))
	assert_false(Achievements.met({"level": 3}, s))
	assert_true(Achievements.met({"flag": "outra"}, s))
	assert_false(Achievements.met({"flag": "nenhuma"}, s))
	assert_false(Achievements.met({}, s))


func test_ganha_uma_vez() -> void:
	var list := [{"id": "um", "when": {"challenges": 1}}, {"id": "dois", "when": {"challenges": 2}}]
	var s := Achievements.state(["done.a"], 1)
	assert_eq(Achievements.newly_earned(list, s).map(func(a): return a["id"]), ["um"])
	s = Achievements.state(["done.a", "ach.um"], 1)
	assert_eq(Achievements.newly_earned(list, s), [], "já ganha não volta")


func test_diario_libera_pelo_desafio_ou_pela_flag() -> void:
	var list := [{"id": "seq", "if": {"done": "lg.x.y.001"}}, {"id": "f", "if": {"flag": "viu"}}]
	assert_eq(Achievements.newly_unlocked(list, Achievements.state([], 1)), [])
	var s := Achievements.state(["done.lg.x.y.001", "viu"], 1)
	assert_eq(Achievements.newly_unlocked(list, s).size(), 2)
	s = Achievements.state(["done.lg.x.y.001", "journal.seq"], 1)
	assert_eq(Achievements.newly_unlocked(list, s), [], "já liberada não volta")
