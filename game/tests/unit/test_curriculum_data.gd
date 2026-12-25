extends GutTest
## Módulo 11: currículo (CurriculumData) e as regras pedagógicas do ADR-019.

const REAL := "res://content/pt_BR/curriculum.json"


func _real() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(REAL))


func _seals() -> Array:
	return _real()["seals"]


## Desafio de lógica de múltipla escolha, Selo 1, dificuldade [param diff].
func _choice(id: String, concepts: Array, diff := 1) -> Dictionary:
	return {"id": id, "language": "logica", "type": "multiple_choice", "difficulty": diff, "concepts": concepts}


func _program(id: String, blocks: Array, solution: Array, diff := 1) -> Dictionary:
	return {"id": id, "language": "logica", "type": "build_program", "difficulty": diff,
		"concepts": ["sequencia"], "blocks": blocks, "solution": solution}


## Confere [param list] (desafios) na ordem dada, com os Selos [param seals_of].
func _check(list: Array, seals_of: Array, guardians := {}) -> Array:
	var order := []
	var by_id := {}
	for i in list.size():
		order.append({"challenge": list[i]["id"], "seal": seals_of[i]})
		by_id[list[i]["id"]] = list[i]
	var parsed := CurriculumData.parse({"seals": _seals(), "journey_order": order})
	assert_eq(parsed["errors"], [], "formato")
	return CurriculumData.check(parsed, by_id, guardians).map(func(e): return e["message"])


func _has(messages: Array, part: String) -> bool:
	return messages.any(func(m): return str(m).contains(part))


# --- conteúdo real -------------------------------------------------------------

func test_curriculo_real_passa() -> void:
	var parsed := CurriculumData.parse(_real())
	assert_eq(parsed["errors"], [])
	assert_eq(parsed["seals"].size(), 8)
	assert_gt(parsed["order"].size(), 0, "a ordem de exemplo existe")
	var challenges := {}
	for id in ContentDB._challenges:
		challenges[id] = ContentDB.get_challenge(id)
	assert_eq(CurriculumData.check(parsed, challenges), [])


# --- conceitos tirados do desafio ----------------------------------------------

func test_conceitos_dos_blocos_e_das_condicoes() -> void:
	var maps := CurriculumData.seal_maps(_seals())
	var c := _program("a", ["andar", "repita"], [{"do": "repita", "times": 2, "body": [{"do": "andar"}]}])
	assert_true("repeticao" in CurriculumData.concepts_of(c, maps), "bloco da paleta")
	c = _program("b", ["andar"], [{"do": "repita", "times": 2, "body": [
		{"do": "se", "cond": {"and": [{"sense": "frente_livre"}, {"not": {"var": "n", "op": "<", "value": 3}}]}, "then": [{"do": "andar"}]}]}])
	var got := CurriculumData.concepts_of(c, maps)
	for k in ["repeticao", "condicao", "logica_combinada", "variavel", "sequencia"]:
		assert_true(k in got, "aninhado: %s em %s" % [k, got])
	assert_false("repetir_enquanto" in got)


func test_conceitos_das_palavras_do_codigo() -> void:
	var maps := CurriculumData.seal_maps(_seals())
	var c := {"type": "order_lines", "lines": [{"id": "l1", "text": "enquanto frente livre faça"}, {"id": "l2", "text": "mostrar(\"se der\")"}]}
	var got := CurriculumData.concepts_of(c, maps)
	assert_true("repetir_enquanto" in got)
	assert_false("condicao" in got, "palavra dentro de texto não conta")
	assert_true("condicao" in CurriculumData.concepts_of({"code": "se frente livre então\n    andar\nfim"}, maps))


func test_tamanho() -> void:
	assert_eq(CurriculumData.size_of(_program("a", ["andar", "repita"], [{"do": "repita", "times": 2, "body": [{"do": "andar"}, {"do": "andar"}]}])), 3)
	assert_eq(CurriculumData.size_of({"code": "a\nb\nc"}), 3)
	assert_eq(CurriculumData.size_of({"lines": [{}, {}]}), 2)


# --- as 4 regras -------------------------------------------------------------

func test_pre_requisito() -> void:
	var msgs := _check([_program("x", ["andar", "repita"], [{"do": "andar"}])], [1])
	assert_true(_has(msgs, "usa 'repeticao', do Selo 2, antes de ser apresentado"), str(msgs))
	assert_eq(_check([_choice("s", ["sequencia"]), _program("x", ["andar", "repita"], [{"do": "andar"}])], [1, 2]), [], "no Selo 2 vale")
	msgs = _check([_choice("y", ["sequencia", "voar"])], [1])
	assert_true(_has(msgs, "conceito fora do currículo: voar"), str(msgs))


func test_uma_ideia_nova_por_desafio() -> void:
	var msgs := _check([_choice("a", ["sequencia", "algoritmo"])], [1])
	assert_true(_has(msgs, "mais de uma ideia nova: sequencia, algoritmo"), str(msgs))
	assert_eq(_check([_choice("a", ["sequencia"]), _choice("b", ["sequencia", "algoritmo"])], [1, 1]), [], "uma de cada vez")
	# O bloco também conta como ideia: repita escondido num desafio de sequência.
	msgs = _check([_choice("a", ["sequencia"]), _program("b", ["andar", "repita", "se"], [{"do": "andar"}])], [1, 3])
	assert_true(_has(msgs, "mais de uma ideia nova: repeticao, condicao"), str(msgs))


func test_tamanho_por_selo() -> void:
	var long := []
	for i in 9:
		long.append({"do": "andar"})
	var msgs := _check([_program("a", ["andar"], long)], [1])
	assert_true(_has(msgs, "tamanho 9 passa do limite do Selo 1 (8)"), str(msgs))
	long.pop_back()
	assert_eq(_check([_program("a", ["andar"], long)], [1]), [], "8 é o limite")


func test_queda_de_dificuldade() -> void:
	var msgs := _check([_choice("a", ["sequencia"], 3), _choice("b", ["sequencia"], 1)], [1, 1])
	assert_true(_has(msgs, "a dificuldade cai de 3 para 1"), str(msgs))
	assert_eq(_check([_choice("a", ["sequencia"], 3), _choice("b", ["sequencia"], 2), _choice("c", ["sequencia"], 1)], [1, 1, 1]), [], "um nível por vez vale")


func test_inexistente_python_e_guardiao() -> void:
	var parsed := CurriculumData.parse({"seals": _seals(), "journey_order": [{"challenge": "lg.a.b.001", "seal": 1}]})
	assert_eq(CurriculumData.check(parsed, {}).map(func(e): return e["message"]), ["desafio inexistente"])
	var py := _choice("p", ["sequencia"])
	py["language"] = "python"
	assert_true(_has(_check([py], [1]), "só há desafios de lógica"))
	var msgs := _check([_choice("a", ["sequencia"]), _program("b", ["andar", "repita"], [{"do": "andar"}])], [1, 2],
		{"guarda": {"seal": 1, "challenges": ["a", "b"]}})
	assert_true(_has(msgs, "o guardião guarda (Selo 1) usa um desafio do Selo 2"), str(msgs))


# --- formato -------------------------------------------------------------------

func test_formato() -> void:
	var base := _real()
	var cases := {
		"campo desconhecido: extra": func(d): d["extra"] = 1,
		"'seals' deve ter os 8 Selos": func(d): d["seals"].pop_back(),
		"'seal' deve ser 2 (em ordem)": func(d): d["seals"][1]["seal"] = 3,
		"conceito 'sequencia' já é do Selo 1": func(d): d["seals"][1]["concepts"].append("sequencia"),
		"'blocks': voar não existe": func(d): d["seals"][0]["blocks"].append("voar"),
		"'blocks': andar já é do Selo 1": func(d): d["seals"][1]["blocks"].append("andar"),
		"'words': se já é do Selo 3": func(d): d["seals"][4]["words"].append("se"),
		"'conditions': xor não existe": func(d): d["seals"][5]["conditions"].append("xor"),
		"'max_size' deve ser de 1 a 40": func(d): d["seals"][0]["max_size"] = 0,
		"'concepts' deve ser uma lista não vazia": func(d): d["seals"][2]["concepts"] = [],
		"aparece mais de uma vez": func(d): d["journey_order"].append(d["journey_order"][0].duplicate()),
		"o Selo não pode voltar (1 depois de 2)": func(d): d["journey_order"].append({"challenge": "lg.x.y.001", "seal": 1}),
		"'seal' deve ser de 1 a 8": func(d): d["journey_order"][0]["seal"] = 9,
		"falta 'challenge'": func(d): d["journey_order"].append({"seal": 2}),
	}
	for k in cases:
		var d: Dictionary = base.duplicate(true)
		cases[k].call(d)
		var msgs: Array = CurriculumData.parse(d)["errors"].map(func(e): return e["message"])
		assert_true(_has(msgs, k), "%s: %s" % [k, msgs])


# --- correções da auditoria (M11-01 a M11-03) ---------------------------------

func test_fichas_do_completar_contam() -> void:
	var c := {"id": "f", "language": "logica", "type": "fill_blanks", "difficulty": 1, "concepts": ["condicao"],
		"code": "se frente livre [__] tem chave então\n    andar\nfim",
		"tokens": [{"id": "t_e", "text": "e"}, {"id": "t_ou", "text": "ou"}, {"id": "t_x", "text": "enquanto"}],
		"answer": {"blanks": ["t_e"]}}
	var maps := CurriculumData.seal_maps(_seals())
	var got := CurriculumData.concepts_of(c, maps)
	assert_true("logica_combinada" in got, "a ficha da resposta: %s" % [got])
	assert_false("repetir_enquanto" in got, "a ficha distratora não conta")
	var msgs := _check([_choice("a", ["sequencia"]), _choice("b", ["condicao"]), c], [3, 3, 3])
	assert_true(_has(msgs, "usa 'logica_combinada', do Selo 6"), str(msgs))


func test_opcao_certa_que_e_codigo_conta() -> void:
	var c := _choice("m", ["sequencia"])
	c["options"] = [{"id": "a", "text": "enquanto não na_bandeira faça andar"}, {"id": "b", "text": "se der, ande"}]
	c["answer"] = {"option": "a"}
	var msgs := _check([c], [1])
	assert_true(_has(msgs, "usa 'repetir_enquanto', do Selo 5"), str(msgs))
	# Prosa não é código: "e" e "se" são palavras comuns do português.
	var p := _choice("p", ["sequencia"])
	p["options"] = [{"id": "a", "text": "Lavar e cortar as frutas"}, {"id": "b", "text": "se der, servir"}]
	p["answer"] = {"option": "a"}
	assert_eq(_check([p], [1]), [], "prosa na opção certa")
	p["answer"] = {"option": "b"}
	assert_eq(_check([p], [1]), [], "a opção errada nunca conta")


func test_nao_verdadeiro_e_falso_tem_selo() -> void:
	var c := {"id": "o", "language": "logica", "type": "order_lines", "difficulty": 1, "concepts": ["sequencia"],
		"lines": [{"id": "l1", "text": "pronto ← verdadeiro"}, {"id": "l2", "text": "x ← não pronto"}]}
	var msgs := _check([c], [1])
	assert_true(_has(msgs, "usa 'condicao', do Selo 3"), str(msgs))
	var d := _real()
	d["seals"][2]["words"].erase("falso")
	var errs: Array = CurriculumData.parse(d)["errors"].map(func(e): return e["message"])
	assert_true(_has(errs, "a palavra-chave 'falso' não tem Selo"), str(errs))


func test_consertos_do_achar_o_bug_contam() -> void:
	var c := {"id": "b", "language": "logica", "type": "find_bug", "difficulty": 1, "concepts": ["sequencia"],
		"lines": [{"id": "l1", "text": "andar"}, {"id": "l2", "text": "virar"}],
		"fixes": [{"id": "a", "text": "repita 2 vezes"}, {"id": "b", "text": "pegar"}]}
	var msgs := _check([c], [1])
	assert_true(_has(msgs, "usa 'repeticao', do Selo 2"), str(msgs))


func test_selo_novo_pode_recomecar_facil() -> void:
	var list := [_choice("a", ["sequencia"], 1), _choice("b", ["sequencia"], 2), _choice("c", ["sequencia"], 3),
		_program("d", ["andar", "repita"], [{"do": "andar"}], 1)]
	assert_eq(_check(list, [1, 1, 1, 2]), [], "do 3 no fim do Selo 1 para o 1 no começo do Selo 2")
	assert_true(_has(_check(list, [1, 1, 2, 2]), "a dificuldade cai de 3 para 1"), "dentro do Selo continua valendo")
