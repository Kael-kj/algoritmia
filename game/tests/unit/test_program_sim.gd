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
	assert_eq(r["steps"][0]["path"], [0, "body", 0, "body", 0], "caminho até o bloco que rodou")
	r = ProgramSim.run([_rep(2, [A]), _rep(4, [A])], s)
	assert_eq(r["reason"], ProgramSim.OK)
	# Quadrado: repita 4 { andar; virar } volta ao começo.
	var q := _sc(["...", ".H.", "..G"], "up")
	r = ProgramSim.run([_rep(4, [A, D])], q)
	assert_eq(r["cell"], Vector2i(1, 1))


func test_limite_de_passos_encerra_o_programa() -> void:
	# 9 × 9 × 9 = 729 viradas: o simulador para em 500 (8b).
	var r := ProgramSim.run([_rep(9, [_rep(9, [_rep(9, [D])])])], _sc(["H.G"]))
	assert_eq(r["reason"], ProgramSim.TOO_MANY)
	assert_eq(r["steps"].size(), ProgramSim.MAX_STEPS)
	# Exatamente 500 passos ainda vale; 502 não.
	var spin := [_rep(4, [_rep(4, [_rep(4, [D, D, D, D])])]), _rep(3, [_rep(4, [_rep(5, [D, D, D, D])])])]  # 256 + 240
	var exact := spin + [A, A, A, A]  # 496 + 4
	assert_eq(ProgramSim.run(exact, _sc(["H...G"]))["reason"], ProgramSim.OK)
	var over := spin + [E, D, A, A, A, A]  # 496 + 6
	assert_eq(ProgramSim.run(over, _sc(["H...G"]))["reason"], ProgramSim.TOO_MANY)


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


# --- 8b: condições, se, enquanto, variáveis ------------------------------------------

const FREE := {"sense": "frente_livre"}
const COIN := {"sense": "ha_moeda"}
const FLAG := {"sense": "na_bandeira"}
const KEYH := {"sense": "ha_chave"}
const S := ["frente_livre", "ha_chave", "ha_moeda", "na_bandeira"]
const V := ["moedas"]


func _se(c: Variant, then: Array, other = null) -> Dictionary:
	var b := {"do": "se", "cond": c, "then": then}
	if other != null:
		b["else"] = other
	return b


func _enq(c: Dictionary, body: Array) -> Dictionary:
	return {"do": "enquanto", "cond": c, "body": body}


func _not(c: Dictionary) -> Dictionary:
	return {"not": c}


func _cmp(op: String, n: int) -> Dictionary:
	return {"var": "moedas", "op": op, "value": n}


const INC := {"do": "atribuir", "var": "moedas", "add": 1}
const DEC := {"do": "atribuir", "var": "moedas", "add": -1}


func test_sensores() -> void:
	var s := _sc(["#####", "#HKM#", "#..G#"])
	var st := {"cell": s["hero"], "facing": "right", "keys": s["keys"].duplicate(), "vars": {}}
	assert_true(ProgramSim.eval_cond(FREE, s, st))
	st["facing"] = "up"
	assert_false(ProgramSim.eval_cond(FREE, s, st), "árvore à frente")
	st["facing"] = "left"
	assert_false(ProgramSim.eval_cond(FREE, s, st))
	st["cell"] = Vector2i(2, 1)
	assert_true(ProgramSim.eval_cond(KEYH, s, st))
	assert_false(ProgramSim.eval_cond(COIN, s, st))
	st["keys"] = []
	assert_false(ProgramSim.eval_cond(KEYH, s, st), "chave pega já não está aqui")
	st["cell"] = Vector2i(3, 1)
	assert_true(ProgramSim.eval_cond(COIN, s, st))
	assert_false(ProgramSim.eval_cond(FLAG, s, st))
	st["cell"] = Vector2i(3, 2)
	assert_true(ProgramSim.eval_cond(FLAG, s, st))
	var edge := _sc(["H.G"])
	var st2 := {"cell": edge["hero"], "facing": "up", "keys": [], "vars": {}}
	assert_false(ProgramSim.eval_cond(FREE, edge, st2), "borda não é livre")


func test_comparacoes_e_logica() -> void:
	var s := _sc(["H.G"])
	var st := {"cell": s["hero"], "facing": "right", "keys": [], "vars": {"moedas": 3}}
	assert_true(ProgramSim.eval_cond(_cmp("=", 3), s, st))
	assert_false(ProgramSim.eval_cond(_cmp("=", 2), s, st))
	assert_true(ProgramSim.eval_cond(_cmp("<", 4), s, st))
	assert_false(ProgramSim.eval_cond(_cmp("<", 3), s, st))
	assert_true(ProgramSim.eval_cond(_cmp(">", 2), s, st))
	assert_false(ProgramSim.eval_cond(_cmp(">", 3), s, st))
	assert_true(ProgramSim.eval_cond(_not(FLAG), s, st))
	assert_true(ProgramSim.eval_cond({"and": [FREE, _cmp("=", 3)]}, s, st))
	assert_false(ProgramSim.eval_cond({"and": [FREE, FLAG]}, s, st))
	assert_true(ProgramSim.eval_cond({"or": [FLAG, FREE]}, s, st))
	assert_false(ProgramSim.eval_cond({"or": [FLAG, _cmp("<", 1)]}, s, st))
	assert_true(ProgramSim.eval_cond({"and": [_not(FLAG), _not(_cmp("=", 0))]}, s, st))


func test_se_com_e_sem_senao() -> void:
	# Mesmo programa em 2 corredores: a árvore muda de lugar.
	var prog := [_rep(3, [_se(FREE, [A], [D, A, E])])]
	var a := _sc(["#....", "H.#..", "...G."], "right")
	var r := ProgramSim.run(prog, a, [])
	assert_eq(r["cell"], Vector2i(2, 2), "desviou da árvore")
	var b := ProgramSim.run([_se(FLAG, [D])], _sc(["H.G"]))
	assert_eq(b["facing"], "right", "sem senão: condição falsa não faz nada")
	assert_eq(b["steps"].size(), 1, "só o teste")
	assert_true(b["steps"][0]["test"])
	assert_false(b["steps"][0]["result"])
	var c := ProgramSim.run([_se(FREE, [A, A], [D])], _sc(["H.G"]))
	assert_eq(c["reason"], ProgramSim.OK)
	assert_eq(c["facing"], "right", "condição verdadeira: o senão não roda")
	assert_eq(c["steps"].size(), 3, "teste + 2 andar, sem o virar do senão")
	assert_eq(c["steps"][1]["path"], [0, "then", 0])


func test_enquanto() -> void:
	var prog := [_enq(_not(FLAG), [A])]
	for rows in [["HG"], ["H..G"], ["H.....G"]]:
		var r := ProgramSim.run(prog, _sc(rows))
		assert_eq(r["reason"], ProgramSim.OK, str(rows))
		# n andares + n+1 testes
		var n: int = rows[0].length() - 1
		assert_eq(r["steps"].size(), 2 * n + 1, "testes contam como passos")
	var never := ProgramSim.run([_enq(FLAG, [A])], _sc(["H.G"]))
	assert_eq(never["steps"].size(), 1, "condição falsa: corpo não roda")
	assert_eq(never["reason"], ProgramSim.NOT_AT_GOAL)


func test_laco_vazio_que_nao_acaba() -> void:
	var r := ProgramSim.run([_enq(FREE, [])], _sc(["H.G"]))
	assert_eq(r["reason"], ProgramSim.TOO_MANY, "enquanto sem nada dentro também para")
	assert_eq(r["steps"].size(), ProgramSim.MAX_STEPS)
	var turn := ProgramSim.run([_enq(_not(FLAG), [D])], _sc(["H.G"]))
	assert_eq(turn["reason"], ProgramSim.TOO_MANY, "girando para sempre")


func test_variaveis_e_expect() -> void:
	var count := [_enq(_not(FLAG), [A, _se(COIN, [INC])])]
	for case in [[["HM.M.G"], 2], [["H.MMMG"], 3], [["H....G"], 0]]:
		var sc := _sc(case[0])
		var r := ProgramSim.run(count, sc, V)
		assert_eq(r["vars"]["moedas"], case[1], str(case[0]))
	var s := ProgramSim.parse_scenario({"rows": ["HM.M.G"], "facing": "right", "expect": {"moedas": 2}})
	assert_eq(ProgramSim.run(count, s, V)["reason"], ProgramSim.OK)
	s["expect"]["moedas"] = 3
	assert_eq(ProgramSim.run(count, s, V)["reason"], ProgramSim.WRONG_VALUE)
	var fixed := [{"do": "atribuir", "var": "moedas", "value": 2}, _enq(_not(FLAG), [A])]
	s["expect"]["moedas"] = 2
	assert_eq(ProgramSim.run(fixed, s, V)["reason"], ProgramSim.OK, "num cenário passa decorado...")
	var all := [{"rows": ["HM.M.G"], "facing": "right", "expect": {"moedas": 2}},
		{"rows": ["H.MMMG"], "facing": "right", "expect": {"moedas": 3}}]
	assert_eq(ProgramSim.run_all(fixed, all, V)["reason"], ProgramSim.WRONG_VALUE, "...mas não nos dois")
	assert_eq(ProgramSim.run_all(count, all, V)["reason"], ProgramSim.OK)
	var down := ProgramSim.run([INC, INC, DEC], _sc(["HG"]).merged({"expect": {}}, true), V)
	assert_eq(down["vars"]["moedas"], 1)
	assert_eq(down["steps"][1]["vars"], {"moedas": 2}, "cada passo guarda os valores")


func test_aninhado() -> void:
	# repita { enquanto { se } }
	var prog := [_rep(2, [_enq(FREE, [A, _se(COIN, [INC])]), D, D])]
	var sc := ProgramSim.parse_scenario({"rows": ["HM.M"], "facing": "right", "expect": {"moedas": 3}})
	var r := ProgramSim.run(prog, sc, V)
	assert_eq(r["vars"]["moedas"], 3, "ida: 2 moedas; volta: só a do meio (a da ponta fica sob o herói na virada)")
	assert_eq(r["reason"], ProgramSim.OK)


func test_cenario_com_expect_ou_moedas() -> void:
	assert_false(ProgramSim.parse_scenario({"rows": ["HM"], "facing": "up", "expect": {"moedas": 1}}).has("error"),
		"só expect já é objetivo")
	for bad in [{"rows": ["HM"], "facing": "up"}, {"rows": ["HG"], "facing": "up", "expect": []},
			{"rows": ["HG"], "facing": "up", "expect": {"a": -1}}, {"rows": ["HG"], "facing": "up", "expect": {"a": 100}},
			{"rows": ["HG"], "facing": "up", "expect": {"a": 1, "b": 1, "c": 1}}, {"rows": ["HG"], "facing": "up", "expect": {"a": "1"}}]:
		assert_true(ProgramSim.parse_scenario(bad).has("error"), str(bad))


func test_forma_das_pecas_novas() -> void:
	var ok := [
		[_se(FREE, [A])], [_se(FREE, [A], [])], [_enq(_not(FLAG), [A])],
		[_se({"and": [FREE, _not(COIN)]}, [A])], [_se({"or": [_cmp("=", 3), FLAG]}, [INC])],
		[{"do": "atribuir", "var": "moedas", "value": 9}], [DEC],
	]
	for p in ok:
		assert_eq(ProgramSim.check_program(p, [], S, V), "", str(p))
	var bad := [
		[{"do": "se", "then": [A]}], [{"do": "se", "cond": FREE}], [{"do": "se", "cond": FREE, "then": [A], "x": 1}],
		[_se({"sense": "voar"}, [A])], [_se({"sense": "frente_livre", "x": 1}, [A])],
		[_se({"and": [FREE]}, [A])], [_se({"and": [FREE, FLAG, COIN]}, [A])],
		[_se({"and": [FREE, {"and": [FREE, FLAG]}]}, [A])], [_se({"not": {"not": FREE}}, [A])],
		[_se({"not": {"and": [FREE, FLAG]}}, [A])], [_se({"and": [FREE, FLAG], "or": [FREE, FLAG]}, [A])],
		[_se(_cmp("<=", 3), [A])], [_se({"var": "ouro", "op": "=", "value": 1}, [A])], [_se(_cmp("=", 10), [A])],
		[_se({"var": "moedas", "op": "=", "value": 1.5}, [A])], [_se([], [A])], [_se(null, [A])],
		[{"do": "enquanto", "cond": FREE}], [{"do": "enquanto", "cond": FREE, "body": "andar"}],
		[{"do": "atribuir", "var": "ouro", "value": 1}], [{"do": "atribuir", "var": "moedas"}],
		[{"do": "atribuir", "var": "moedas", "value": 1, "add": 1}], [{"do": "atribuir", "var": "moedas", "value": 10}],
		[{"do": "atribuir", "var": "moedas", "add": 2}], [{"do": "atribuir", "var": "moedas", "value": -1}],
	]
	for p in bad:
		assert_ne(ProgramSim.check_program(p, [], S, V), "", str(p))
	assert_ne(ProgramSim.check_program([_se(COIN, [A])], [], ["frente_livre"], V), "", "sensor não liberado")
	assert_ne(ProgramSim.check_program([_se(FREE, [A])], [], [], V), "", "sem sensores liberados")
	assert_ne(ProgramSim.check_program([INC], [], S, []), "", "sem variáveis")
	assert_ne(ProgramSim.check_program([_se(FREE, [A])], ["andar"], S, V), "", "se fora da paleta")


func test_conta_blocos_com_ramos() -> void:
	assert_eq(ProgramSim.count_blocks([_se(FREE, [A], [D, A])]), 4)
	assert_eq(ProgramSim.count_blocks([_enq(FREE, [A, _se(COIN, [INC])])]), 4)


func test_grande_demais() -> void:
	# M8B-03: tamanho e profundidade, como o check_program.
	var deep: Array = [A]
	for i in ProgramSim.MAX_DEPTH - 1:
		deep = [_enq(FREE, deep)]
	assert_false(ProgramSim.too_big(deep), "4 níveis: no limite")
	assert_eq(ProgramSim.check_program(deep, [], S, V), "")
	deep = [_enq(FREE, deep)]
	assert_true(ProgramSim.too_big(deep), "5 níveis")
	assert_ne(ProgramSim.check_program(deep, [], S, V), "")
	var wide := []
	for i in ProgramSim.MAX_NODES:
		wide.append(A)
	assert_false(ProgramSim.too_big(wide), "60 blocos: no limite")
	wide.append(A)
	assert_true(ProgramSim.too_big(wide), "61 blocos")
	assert_true(ProgramSim.too_big([_se(FREE, [], wide)]), "conta o senão")
	var deep_else: Array = [A]
	for i in ProgramSim.MAX_DEPTH - 1:
		deep_else = [_se(FREE, [], deep_else)]
	assert_false(ProgramSim.too_big(deep_else), "4 níveis pelo senão: no limite")
	assert_true(ProgramSim.too_big([_se(FREE, [], deep_else)]), "5 níveis pelo senão (M8B-08)")
	assert_false(ProgramSim.too_big("andar"))
	assert_false(ProgramSim.too_big([{"do": "voar"}]), "malformado não é grande demais")


# --- Módulo 8c: procedimentos e listas -------------------------------------------------------

const PROCS := {"procedures": ["contornar"], "item": "pedido"}
const CALL := {"do": "chamar", "name": "contornar"}
const GIVE := {"do": "entregar"}
const FILA := ["########", "#H......", "#.P.P.P."]


func _def(body: Array, name := "contornar") -> Dictionary:
	return {"do": "definir", "name": name, "body": body}


func _cada(body: Array) -> Dictionary:
	return {"do": "para_cada", "body": body}


func _fila(list: Array, rows := FILA) -> Dictionary:
	var s := ProgramSim.parse_scenario({"rows": rows, "facing": "right", "list": list})
	assert_false(s.has("error"), str(s.get("error", "")))
	return s


## Para cada pedido: andar até a frente do NPC, entregar o pedido, voltar a olhar
## para a direita e andar (os NPCs ficam de 2 em 2 tiles, embaixo do caminho).
func _entregas() -> Array:
	return [_cada([A, D, {"do": "repita", "times": "pedido", "body": [GIVE]}, E, A])]


func test_procedimento_roda_o_corpo_a_cada_chamada() -> void:
	var s := _sc(["#######", "#H....G", "#######"])
	var prog := [_def([A, A]), A, CALL, A]
	assert_eq(ProgramSim.check_program(prog, [], [], [], PROCS), "")
	var r := ProgramSim.run(prog, s)
	assert_eq(r["reason"], ProgramSim.NOT_AT_GOAL, "só 4 passos de andar: falta 1")
	r = ProgramSim.run([_def([A, A]), CALL, CALL, A], s)
	assert_eq(r["reason"], ProgramSim.OK)
	var paths: Array = r["steps"].map(func(st): return st["path"])
	assert_eq(paths, [[1], [0, "body", 0], [0, "body", 1], [2], [0, "body", 0], [0, "body", 1], [3]],
		"a chamada acende e depois as linhas da definição")
	assert_eq(r["steps"][0]["do"], "chamar")
	assert_eq(r["unused"], [])


func test_definicao_sozinha_nao_faz_nada() -> void:
	var s := _sc(["#######", "#H....G", "#######"])
	var r := ProgramSim.run([_def([A, A, A, A, A])], s)
	assert_eq(r["steps"], [], "a definição é pulada")
	assert_eq(r["unused"], ["contornar"], "o aviso de comando não usado")
	assert_eq(ProgramSim.run([_def([])], s)["unused"], [], "vazio não avisa")
	var empty := ProgramSim.run([_def([]), CALL], s)
	assert_eq(empty["steps"].size(), 1, "chamar um procedimento vazio conta 1 passo")


func test_procedimento_com_repita_se_e_enquanto() -> void:
	var s := _sc(["#######", "#H....G", "#######"])
	var body := [_enq(FREE, [_se(FREE, [A])])]
	var opts := PROCS
	assert_eq(ProgramSim.check_program([_def(body), CALL], [], S, [], opts), "")
	assert_eq(ProgramSim.run([_def(body), CALL], s)["reason"], ProgramSim.OK)
	assert_eq(ProgramSim.run([_def([_rep(5, [A])]), CALL], s)["reason"], ProgramSim.OK)


func test_procedimento_vazio_num_laco_e_encerrado() -> void:
	var s := _sc(["#######", "#H....G", "#######"])
	var r := ProgramSim.run([_def([]), _enq(FREE, [CALL])], s)
	assert_eq(r["reason"], ProgramSim.TOO_MANY)
	assert_eq(r["steps"].size(), ProgramSim.MAX_STEPS)


func test_regras_dos_procedimentos() -> void:
	var cases := {
		"sem definição": [CALL],
		"definição repetida": [_def([A]), _def([A]), CALL],
		"definição fora do topo": [_rep(2, [_def([A])])],
		"nome fora do desafio": [_def([A]), _def([A], "pular")],
		"chamada fora do desafio": [_def([A]), {"do": "chamar", "name": "pular"}],
		"chamada sem nome": [_def([A]), {"do": "chamar"}],
		"definição sem corpo": [{"do": "definir", "name": "contornar"}],
		"campo estranho": [_def([A]).merged({"x": 1})],
	}
	for k in cases:
		assert_ne(ProgramSim.check_program(cases[k], [], [], [], PROCS), "", k)
	assert_eq(ProgramSim.check_program([_def([CALL])], [], [], [], PROCS), ProgramSim.CALL_IN_DEF)
	assert_eq(ProgramSim.check_program([_def([_rep(2, [CALL])])], [], [], [], PROCS), ProgramSim.CALL_IN_DEF,
		"nem dentro de um repita da definição")
	assert_ne(ProgramSim.check_program([_def([A])], [], [], [], {}), "", "sem procedures no desafio")
	# M8C-01: nem dentro de outra definição (antes, isso abria a recursão).
	var two := {"procedures": ["contornar", "pular"]}
	assert_ne(ProgramSim.check_program([_def([_def([], "pular"), CALL]), CALL], [], [], [], two), "", "recursão")
	assert_ne(ProgramSim.check_program([_def([_def([A], "pular")]), {"do": "chamar", "name": "pular"}], [], [], [], two), "",
		"definição dentro de definição, chamada de fora")
	assert_eq(ProgramSim.check_program([_def([A]), CALL], ["andar"], [], [], PROCS), "",
		"definir e chamar não precisam estar em blocks")


func test_largura_da_paleta() -> void:
	assert_eq(ProgramSim.palette_width(["andar"]), 45)
	assert_eq(ProgramSim.palette_width(["se"]), ProgramSim.PALETTE_MIN_W, "rótulo curto: largura mínima (M8C-02)")
	assert_eq(ProgramSim.palette_width(["se", "andar"]), ProgramSim.PALETTE_MIN_W + 45 + ProgramSim.PALETTE_SEP)


func test_definicao_conta_blocos_uma_vez() -> void:
	assert_eq(ProgramSim.count_blocks([_def([A, D, A]), CALL, CALL, CALL]), 6, "3 do corpo + 3 chamadas")
	assert_eq(ProgramSim.count_blocks([_def([_rep(2, [A])]), CALL]), 3)


func test_definicao_conta_niveis_a_partir_de_1() -> void:
	var deep: Array = [A]
	for i in ProgramSim.MAX_DEPTH - 1:
		deep = [_rep(2, deep)]
	assert_eq(ProgramSim.check_program([_def(deep), CALL], [], [], [], PROCS), "", "4 níveis no corpo")
	assert_false(ProgramSim.too_big([_def(deep), CALL]))
	assert_ne(ProgramSim.check_program([_def([_rep(2, deep)]), CALL], [], [], [], PROCS), "", "5 níveis")
	assert_true(ProgramSim.too_big([_def([_rep(2, deep)]), CALL]))


func test_le_a_lista_e_a_fila() -> void:
	var s := _fila([2, 1, 3])
	assert_eq(s["npcs"], [Vector2i(2, 2), Vector2i(4, 2), Vector2i(6, 2)], "ordem de leitura")
	assert_eq(s["list"], [2, 1, 3])
	assert_true(s["walls"].has(Vector2i(4, 2)), "o NPC é parede")
	var bad := [
		{"rows": FILA, "facing": "right", "list": [2, 1]},  # fila de 3
		{"rows": FILA, "facing": "right"},  # sem lista
		{"rows": ["H.G"], "facing": "right", "list": []},
		{"rows": ["H.G"], "facing": "right", "list": [1, 1, 1, 1, 1, 1, 1]},
		{"rows": ["H.G"], "facing": "right", "list": [10]},
		{"rows": ["H.G"], "facing": "right", "list": [-1]},
		{"rows": ["H.G"], "facing": "right", "list": ["2"]},
		{"rows": ["H.G"], "facing": "right", "list": 2},
	]
	for b in bad:
		assert_true(ProgramSim.parse_scenario(b).has("error"), str(b))
	assert_false(ProgramSim.parse_scenario({"rows": ["HP"], "facing": "right", "list": [0]}).has("error"),
		"a fila sozinha já é objetivo")


func test_para_cada_entrega_os_pedidos() -> void:
	for list in [[2, 1, 3], [0, 0, 0], [9, 9, 9]]:
		var r := ProgramSim.run(_entregas(), _fila(list), [], "pedido")
		assert_eq(r["reason"], ProgramSim.OK, str(list))
		assert_eq(r["given"], list)
	var two := ["######", "#H....", "#.P.P."]
	assert_eq(ProgramSim.run(_entregas(), _fila([1, 3], two), [], "pedido")["reason"], ProgramSim.OK)


func test_passos_do_para_cada() -> void:
	var r := ProgramSim.run(_entregas(), _fila([1, 0, 2]), [], "pedido")
	var loops: Array = r["steps"].filter(func(st): return st["do"] == "para_cada")
	assert_eq(loops.size(), 3, "cada item conta 1 passo")
	assert_eq(loops.map(func(st): return st["item"]), [0, 1, 2])
	assert_eq(loops.map(func(st): return st["vars"]["pedido"]), [1, 0, 2])
	assert_false(r["vars"].has("pedido"), "fora do laço a variável some")
	var after := ProgramSim.run(_entregas() + [E], _fila([1, 0, 2]), [], "pedido")
	assert_eq(after["steps"][-1]["item"], -1, "depois do laço, nenhum item marcado (M8C-04)")
	var gives: Array = r["steps"].filter(func(st): return st["do"] == "entregar")
	assert_eq(gives.map(func(st): return st["given"]), [[1, 0, 0], [1, 0, 1], [1, 0, 2]])


func test_entregas_erradas() -> void:
	var s := _fila([2, 1, 3])
	var r := ProgramSim.run([_cada([A, D, GIVE, GIVE, E, A])], s, [], "pedido")
	assert_eq(r["reason"], ProgramSim.WRONG_DELIVERY)
	assert_eq([r["npc"], r["got"], r["want"]], [1, 2, 1], "o 2º recebeu 2 e pediu 1")
	r = ProgramSim.run([A, D, GIVE, GIVE], s, [], "pedido")
	assert_eq([r["reason"], r["npc"], r["got"], r["want"]], [ProgramSim.WRONG_DELIVERY, 1, 0, 1], "faltou o 2º")
	r = ProgramSim.run([GIVE], s, [], "pedido")
	assert_eq(r["reason"], ProgramSim.NO_ONE, "ninguém na frente")
	assert_true(r["steps"][0]["bump"])
	# Ordem: o 1º pedido entregue ao 2º NPC não vale.
	r = ProgramSim.run([A, A, A, D, GIVE, GIVE], _fila([2, 0, 0]), [], "pedido")
	assert_eq([r["reason"], r["npc"]], [ProgramSim.WRONG_DELIVERY, 0])


func test_regras_do_para_cada() -> void:
	var o := PROCS.duplicate()
	o.erase("procedures")
	var pedido_cmp := {"var": "pedido", "op": ">", "value": 0}
	assert_eq(ProgramSim.check_program(_entregas(), [], [], [], o), "")
	assert_eq(ProgramSim.check_program([_cada([_se(pedido_cmp, [GIVE])])], [], [], [], o), "",
		"pedido nas comparações dentro do laço")
	var cases := {
		"sem item no desafio": [[_cada([A])], {}],
		"aninhado": [[_cada([_cada([A])])], o],
		"repita pedido fora do laço": [[{"do": "repita", "times": "pedido", "body": [A]}], o],
		"pedido fora do laço": [[_se(pedido_cmp, [A])], o],
		"repita com outra variável": [[_cada([{"do": "repita", "times": "moedas", "body": [A]}])], o],
		"atribuir no pedido": [[_cada([{"do": "atribuir", "var": "pedido", "value": 1}])], o],
		"sem corpo": [[{"do": "para_cada"}], o],
	}
	for k in cases:
		assert_ne(ProgramSim.check_program(cases[k][0], [], [], ["moedas"], cases[k][1]), "", k)
	# Procedimento chamado dentro do laço vale; o pedido não entra no corpo dele.
	var both := {"procedures": ["contornar"], "item": "pedido"}
	assert_eq(ProgramSim.check_program([_def([GIVE]), _cada([CALL])], [], [], [], both), "")
	assert_ne(ProgramSim.check_program([_def([_se(pedido_cmp, [GIVE])]), _cada([CALL])], [], [], [], both), "")
	# M8C-03: nem o para_cada dentro de um procedimento.
	assert_eq(ProgramSim.check_program([_def([_cada([GIVE])]), _cada([CALL])], [], [], [], both), ProgramSim.FOR_IN_DEF)
	assert_eq(ProgramSim.check_program([_def([_rep(2, [_cada([])])]), CALL], [], [], [], both), ProgramSim.FOR_IN_DEF)


func test_validador_8c() -> void:
	var ch := {
		"blocks": ["andar", "virar", "repita", "para_cada", "entregar"], "item_name": "pedido",
		"scenarios": [
			{"rows": FILA, "facing": "right", "list": [2, 1, 3]},
			{"rows": ["######", "#H....", "#.P.P."], "facing": "right", "list": [1, 3]},
		],
	}
	assert_true(ProgramValidator.is_correct(ch, {"program": _entregas()}))
	var fixed := [A, D, GIVE, GIVE, E, A, A, D, GIVE, E, A, A, D, GIVE, GIVE, GIVE]
	var r := ProgramValidator.result(ch, {"program": fixed})
	assert_ne(r["reason"], ProgramSim.OK, "decorado para a 1ª fila")
	assert_eq(r["scenario"], 1, "falha na 2ª")
	var proc := {"blocks": ["andar"], "procedures": ["contornar"],
		"scenarios": [{"rows": ["H...G"], "facing": "right"}]}
	assert_eq(ProgramValidator.result(proc, {"program": [_def([CALL]), CALL]})["reason"], "call_in_def")
	proc["blocks"] = ["andar", "para_cada"]
	proc["item_name"] = "pedido"
	proc["list_name"] = "pedidos"
	assert_eq(ProgramValidator.result(proc, {"program": [_def([_cada([])]), CALL]})["reason"], "for_in_def")
	proc.erase("item_name")
	proc.erase("list_name")
	proc["blocks"] = ["andar"]
	assert_true(ProgramValidator.is_correct(proc, {"program": [_def([A, A]), CALL, CALL]}))
	proc["max_blocks"] = 4
	assert_true(ProgramValidator.is_correct(proc, {"program": [_def([A, A]), CALL, CALL]}), "2 + 2 = 4")
	assert_eq(ProgramValidator.result(proc, {"program": [_def([]), A, A, A, A, A]})["reason"], "too_many_blocks")
	assert_eq(ProgramValidator.result(proc, {"program": [A, A, A, A]})["reason"], ProgramSim.INVALID,
		"sem a definição: inválido")
