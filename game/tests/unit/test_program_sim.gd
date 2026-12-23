extends GutTest
## Módulo 8a: ProgramSim (rodar programas de blocos na grade) e ProgramValidator.

const A := {"do": "andar"}
const P := {"do": "pegar"}
const E := {"do": "virar", "to": "esquerda"}
const D := {"do": "virar", "to": "direita"}


func _rep(n: int, body: Array) -> Dictionary:
	return {"do": "repita", "times": n, "body": body}


func _sc(rows: Array, facing := "right") -> Dictionary:
	var s := ProgramSim.parse_scenario({"rows": rows, "facing": facing})
	assert_false(s.has("error"), str(s.get("error", "")))
	return s


func _ch(rows: Array, extra := {}) -> Dictionary:
	return {"blocks": ProgramSim.BLOCKS, "scenarios": [{"rows": rows, "facing": "right"}]}.merged(extra, true)


# --- cenário --------------------------------------------------------------------

func test_le_o_cenario() -> void:
	var s := _sc(["#####", "#H.K#", "#.#G#", "#####"])
	assert_eq(s["size"], Vector2i(5, 4))
	assert_eq(s["hero"], Vector2i(1, 1))
	assert_eq(s["keys"], [Vector2i(3, 1)])
	assert_eq(s["goal"], Vector2i(3, 2))
	assert_true(s["walls"].has(Vector2i(2, 2)))
	assert_false(s["walls"].has(Vector2i(2, 1)))


func test_cenarios_invalidos() -> void:
	var bad := [
		{"rows": ["H.G", "..."]},  # sem facing
		{"rows": ["H.G"], "facing": "norte"},
		{"rows": [], "facing": "up"},
		{"rows": ["H.G", ".."], "facing": "up"},  # torta
		{"rows": ["H........G"], "facing": "up"},  # larga demais
		{"rows": ["H", ".", ".", ".", ".", ".", "G"], "facing": "up"},  # alta demais
		{"rows": ["..G"], "facing": "up"},  # sem herói
		{"rows": ["HHG"], "facing": "up"},
		{"rows": ["H.."], "facing": "up"},  # sem objetivo
		{"rows": ["HGG"], "facing": "up"},
		{"rows": ["HXG"], "facing": "up"},
		{"rows": ["H", 3], "facing": "up"},
		"x", null,
	]
	for s in bad:
		assert_true(ProgramSim.parse_scenario(s).has("error"), str(s))


# --- comandos ---------------------------------------------------------------------

func test_andar_e_virar() -> void:
	var s := _sc(["....", ".H..", "...G"])
	var r := ProgramSim.run([A, D, A], s)
	assert_eq(r["cell"], Vector2i(2, 2))
	assert_eq(r["facing"], "down")
	r = ProgramSim.run([E, A], s)
	assert_eq(r["cell"], Vector2i(1, 0), "à esquerda de quem olha para a direita é para cima")
	assert_eq(r["facing"], "up")
	r = ProgramSim.run([E, E, E, E], s)
	assert_eq(r["facing"], "right", "4 viradas: volta ao começo")
	r = ProgramSim.run([D, D, D, D, D], s)
	assert_eq(r["facing"], "down")


func test_bater_na_arvore_para_o_programa() -> void:
	var s := _sc(["#####", "#H#G#", "#####"])
	var r := ProgramSim.run([A, D, A], s)
	assert_eq(r["reason"], ProgramSim.BUMP)
	assert_eq(r["cell"], Vector2i(1, 1), "não sai do lugar")
	assert_eq(r["steps"].size(), 1, "os blocos depois do erro não rodam")
	assert_true(r["steps"][0]["bump"])


func test_sair_da_grade_e_bater() -> void:
	var r := ProgramSim.run([E, A], _sc(["H.G"]))
	assert_eq(r["reason"], ProgramSim.BUMP)


func test_pegar() -> void:
	var s := _sc(["HKK"])
	var r := ProgramSim.run([A, P], s)
	assert_eq(r["reason"], ProgramSim.KEYS_LEFT)
	assert_eq(r["keys_left"], 1)
	assert_true(r["steps"][1]["picked"])
	r = ProgramSim.run([A, P, A, P], s)
	assert_eq(r["reason"], ProgramSim.OK)
	r = ProgramSim.run([P], s)
	assert_eq(r["reason"], ProgramSim.NOTHING, "pegar no chão vazio")
	r = ProgramSim.run([A, P, P], s)
	assert_eq(r["reason"], ProgramSim.NOTHING, "a mesma chave não se pega duas vezes")


func test_objetivos() -> void:
	assert_eq(ProgramSim.run([A], _sc(["H.G"]))["reason"], ProgramSim.NOT_AT_GOAL)
	assert_eq(ProgramSim.run([A, A], _sc(["H.G"]))["reason"], ProgramSim.OK)
	assert_eq(ProgramSim.run([], _sc(["H.G"]))["reason"], ProgramSim.NOT_AT_GOAL, "programa vazio")
	# Chave e bandeira: precisa das duas coisas.
	var s := _sc(["HK.G"])
	assert_eq(ProgramSim.run([A, A, A], s)["reason"], ProgramSim.KEYS_LEFT)
	assert_eq(ProgramSim.run([A, P, A], s)["reason"], ProgramSim.NOT_AT_GOAL)
	assert_eq(ProgramSim.run([A, P, A, A], s)["reason"], ProgramSim.OK)
	# Nem a chave nem a bandeira: a chave é o motivo dito primeiro (M8A-03, P7).
	assert_eq(ProgramSim.run([A], s)["reason"], ProgramSim.KEYS_LEFT)
	# Passar pela bandeira não basta: precisa terminar nela.
	assert_eq(ProgramSim.run([A, A, A], _sc(["H.G."]))["reason"], ProgramSim.NOT_AT_GOAL)


func test_repita_e_aninhado() -> void:
	var s := _sc(["H.....G"])
	var r := ProgramSim.run([_rep(3, [_rep(2, [A])])], s)
	assert_eq(r["reason"], ProgramSim.OK)
	assert_eq(r["steps"].size(), 6, "3 × 2 andares")
	assert_eq(r["steps"][0]["path"], [0, 0, 0], "caminho até o bloco que rodou")
	r = ProgramSim.run([_rep(2, [A]), _rep(4, [A])], s)
	assert_eq(r["reason"], ProgramSim.OK)
	# Quadrado: repita 4 { andar; virar } volta ao começo.
	var q := _sc(["...", ".H.", "..G"], "up")
	r = ProgramSim.run([_rep(4, [A, D])], q)
	assert_eq(r["cell"], Vector2i(1, 1))


func test_limite_de_passos_encerra_o_programa() -> void:
	# 9 × 9 × 9 = 729 viradas: nunca termina "de verdade" num jogo; o simulador para em 200.
	var r := ProgramSim.run([_rep(9, [_rep(9, [_rep(9, [D])])])], _sc(["H.G"]))
	assert_eq(r["reason"], ProgramSim.TOO_MANY)
	assert_eq(r["steps"].size(), ProgramSim.MAX_STEPS)
	# Exatamente 200 passos ainda vale; 201 não.
	var exact := [_rep(7, [_rep(7, [D, D, D, D])]), E, D, A, A]  # 196 + 4
	assert_eq(ProgramSim.run(exact, _sc(["H.G"]))["reason"], ProgramSim.OK)
	var over := [_rep(7, [_rep(7, [D, D, D, D])]), E, D, E, D, A, A]  # 196 + 6
	assert_eq(ProgramSim.run(over, _sc(["H.G"]))["reason"], ProgramSim.TOO_MANY)


func test_passos_batem_com_o_estado_final() -> void:
	var s := _sc(["#######", "#H...##", "#.##.##", "#...G##", "#######"])
	var r := ProgramSim.run([A, A, A, D, A, A], s)
	assert_eq(r["reason"], ProgramSim.OK)
	var last: Dictionary = r["steps"][-1]
	assert_eq(last["cell"], r["cell"])
	assert_eq(last["facing"], r["facing"])
	var cells := []
	for st in r["steps"]:
		cells.append(st["cell"])
	assert_eq(cells, [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(4, 1), Vector2i(4, 2), Vector2i(4, 3)])


# --- forma do programa -----------------------------------------------------------

func test_programas_malformados() -> void:
	var bad := [
		"andar", null, [null], [[A]], [{"do": "voar"}], [{"do": 3}], [{}],
		[{"do": "virar"}], [{"do": "virar", "to": "cima"}], [{"do": "andar", "x": 1}],
		[{"do": "repita", "times": 1, "body": [A]}], [{"do": "repita", "times": 10, "body": [A]}],
		[{"do": "repita", "times": 2.5, "body": [A]}], [{"do": "repita", "times": "3", "body": [A]}],
		[{"do": "repita", "times": 3}], [{"do": "repita", "times": 3, "body": "andar"}],
		[{"do": "repita", "times": 3, "body": [{"do": "voar"}]}],
		[_rep(2, [_rep(2, [_rep(2, [_rep(2, [_rep(2, [A])])])])])],  # fundo demais
	]
	for p in bad:
		assert_ne(ProgramSim.check_program(p), "", str(p))
	var big := []
	for i in ProgramSim.MAX_NODES + 1:
		big.append(A)
	assert_ne(ProgramSim.check_program(big), "", "grande demais")
	assert_eq(ProgramSim.check_program([_rep(2, [_rep(2, [_rep(2, [A])])])]), "", "3 níveis valem")
	assert_eq(ProgramSim.check_program([{"do": "repita", "times": 3.0, "body": [A]}]), "", "3.0 do JSON vale")
	assert_ne(ProgramSim.check_program([P], ["andar"]), "", "fora da paleta")


func test_conta_blocos() -> void:
	assert_eq(ProgramSim.count_blocks([]), 0)
	assert_eq(ProgramSim.count_blocks([A, D]), 2)
	assert_eq(ProgramSim.count_blocks([_rep(3, [A, P]), A]), 4)
	assert_eq(ProgramSim.count_blocks([_rep(3, [_rep(2, [A])])]), 3)


# --- validador -------------------------------------------------------------------

func test_validador_varios_cenarios() -> void:
	var c := {"blocks": ["andar", "pegar", "repita"], "scenarios": [
		{"rows": ["H.G"], "facing": "right"},
		{"rows": ["H...G"], "facing": "right"},
	]}
	assert_false(ProgramValidator.is_correct(c, {"program": [A, A]}), "só serve no 1º")
	var r := ProgramValidator.result(c, {"program": [A, A]})
	assert_eq(r["scenario"], 1, "o resultado é do cenário que falhou")
	c["scenarios"][1]["rows"] = ["H.G.."]
	assert_true(ProgramValidator.is_correct(c, {"program": [A, A]}))


func test_validador_max_blocks() -> void:
	var c := _ch(["HKKK.G"], {"max_blocks": 5})
	var long := [A, P, A, P, A, P, A, A]
	assert_eq(ProgramValidator.result(c, {"program": long})["reason"], "too_many_blocks")
	assert_true(ProgramValidator.is_correct(c, {"program": [_rep(3, [A, P]), A, A]}))
	c.erase("max_blocks")
	assert_true(ProgramValidator.is_correct(c, {"program": long}), "sem limite, o longo vale")


func test_validador_desafio_malformado() -> void:
	var good := {"program": [A, A]}
	for c in [{}, {"scenarios": []}, {"scenarios": "x"}, {"scenarios": [{"rows": ["HXG"], "facing": "up"}]},
			{"scenarios": [null]}]:
		assert_false(ProgramValidator.is_correct(c, good), str(c))
	for a in [null, 5, [], {}, {"program": null}]:
		assert_false(ProgramValidator.is_correct(_ch(["H.G"]), a), str(a))
