extends GutTest
## Módulo 5b: validadores de fill_blanks, order_lines e find_bug (TESTING §2):
## certo, cada erro relevante, `alternatives`, find_bug com e sem `fixes` e
## entradas malformadas (devolvem false sem lançar erro).

const BAD := [null, 0, "x", [], {}, {"x": 1}]


func _blanks() -> Dictionary:
	return {"type": "fill_blanks", "code": "a = [__]\nb = [__]",
		"tokens": [{"id": "t1", "text": "1"}, {"id": "t2", "text": "2"}, {"id": "t3", "text": "3"}],
		"answer": {"blanks": ["t1", "t1"]}}


func _order() -> Dictionary:
	return {"type": "order_lines",
		"lines": [{"id": "l1", "text": "a"}, {"id": "l2", "text": "b"}, {"id": "l3", "text": "c"}],
		"answer": {"order": ["l1", "l2", "l3"], "alternatives": [["l2", "l1", "l3"]]}}


func _bug(with_fixes: bool) -> Dictionary:
	var c := {"type": "find_bug",
		"lines": [{"id": "l1", "text": "a"}, {"id": "l2", "text": "b"}], "answer": {"line": "l2"}}
	if with_fixes:
		c["fixes"] = [{"id": "a", "text": "x"}, {"id": "b", "text": "y"}]
		c["answer"]["fix"] = "b"
	return c


func test_lacunas() -> void:
	var c := _blanks()
	assert_true(FillBlanksValidator.is_correct(c, {"blanks": ["t1", "t1"]}), "a mesma ficha em duas lacunas")
	for wrong in [["t1", "t2"], ["t2", "t1"], ["t1"], ["t1", "t1", "t1"], ["t1", "zz"], ["t1", 1], []]:
		assert_false(FillBlanksValidator.is_correct(c, {"blanks": wrong}), str(wrong))
	for bad in BAD + [{"blanks": "t1"}, {"blanks": ["t1", "t1"], "x": 1}]:
		assert_false(FillBlanksValidator.is_correct(c, bad), str(bad))
	assert_eq(FillBlanksValidator.blank_count(c), 2)


func test_ordenar_com_alternativas() -> void:
	var c := _order()
	assert_true(OrderLinesValidator.is_correct(c, {"order": ["l1", "l2", "l3"]}))
	assert_true(OrderLinesValidator.is_correct(c, {"order": ["l2", "l1", "l3"]}), "alternativa aceita")
	for wrong in [["l3", "l2", "l1"], ["l1", "l3", "l2"], ["l1", "l2"], ["l1", "l1", "l3"], ["l1", "l2", "l3", "l3"], ["l1", "l2", "zz"], [1, 2, 3]]:
		assert_false(OrderLinesValidator.is_correct(c, {"order": wrong}), str(wrong))
	for bad in BAD + [{"order": "l1"}, {"order": ["l1", "l2", "l3"], "x": 1}]:
		assert_false(OrderLinesValidator.is_correct(c, bad), str(bad))
	c["answer"].erase("alternatives")
	assert_false(OrderLinesValidator.is_correct(c, {"order": ["l2", "l1", "l3"]}), "sem alternativas, só a ordem principal")
	c["answer"]["alternatives"] = "l2"
	assert_true(OrderLinesValidator.is_correct(c, {"order": ["l1", "l2", "l3"]}), "alternativas malformadas não derrubam a principal")
	assert_false(OrderLinesValidator.is_correct(c, {"order": ["l2", "l1", "l3"]}))


func test_achar_o_bug_sem_conserto() -> void:
	var c := _bug(false)
	assert_true(FindBugValidator.is_correct(c, {"line": "l2"}))
	assert_false(FindBugValidator.is_correct(c, {"line": "l1"}))
	assert_false(FindBugValidator.is_correct(c, {"line": "l2", "fix": "a"}), "conserto sobrando é recusado")
	assert_false(FindBugValidator.is_correct(c, {"line": "zz"}))
	for bad in BAD + [{"line": 2}, {"line": ["l2"]}]:
		assert_false(FindBugValidator.is_correct(c, bad), str(bad))
	assert_true(FindBugValidator.check_line(c, "l2"))
	assert_false(FindBugValidator.check_line(c, "l1"))
	assert_false(FindBugValidator.check_line(c, null))


func test_achar_o_bug_com_conserto() -> void:
	var c := _bug(true)
	assert_true(FindBugValidator.is_correct(c, {"line": "l2", "fix": "b"}))
	assert_false(FindBugValidator.is_correct(c, {"line": "l2"}), "só a linha não basta")
	assert_false(FindBugValidator.is_correct(c, {"line": "l2", "fix": "a"}))
	assert_false(FindBugValidator.is_correct(c, {"line": "l1", "fix": "b"}))
	assert_false(FindBugValidator.is_correct(c, {"line": "l2", "fix": "z"}))
	assert_false(FindBugValidator.is_correct(c, {"line": "l2", "fix": "b", "x": 1}))
	assert_true(FindBugValidator.check_line(c, "l2"), "1º passo independe do conserto")


func test_desafio_malformado_nao_quebra() -> void:
	for c in [{}, {"answer": null}, {"answer": {"blanks": "x"}}, {"answer": {"blanks": [1]}, "tokens": [{"id": "1"}]},
			{"answer": {"order": ["a"]}, "lines": "a"}, {"answer": {"line": 1}, "lines": [{"id": 1}]},
			{"answer": {"line": "a"}, "lines": [{"id": "a"}], "fixes": [null, {"id": 3}]}]:
		for answer in [{"blanks": ["1"]}, {"order": ["a"]}, {"line": "a"}, {"line": "a", "fix": "b"}]:
			FillBlanksValidator.is_correct(c, answer)
			OrderLinesValidator.is_correct(c, answer)
			FindBugValidator.is_correct(c, answer)
	assert_true(FindBugValidator.is_correct({"answer": {"line": "a"}, "lines": [{"id": "a"}], "fixes": [null, {"id": 3}]}, {"line": "a"}),
		"fixes sem ids válidos conta como sem conserto")
	assert_false(AnswerValidator.is_correct({"type": "tipo_inexistente"}, {}), "tipo sem validador: false")


func test_todo_desafio_do_conteudo_real() -> void:
	# A resposta do próprio conteúdo é aceita pelo validador do tipo, e uma
	# troca simples dela não é (garante que o conteúdo e o validador concordam).
	var n := 0
	for id in ContentDB.challenges_in_region("tutorial"):
		var c := ContentDB.get_challenge(id)
		if c["type"] == "build_program":
			# A resposta é a solução (Módulo 8a); sem o último bloco, não chega.
			assert_true(AnswerValidator.is_correct(c, {"program": c["solution"]}), id)
			var cut: Array = c["solution"].duplicate(true)
			cut.pop_back()
			assert_false(AnswerValidator.is_correct(c, {"program": cut}), id)
			n += 1
			continue
		var given: Dictionary = c["answer"].duplicate(true)
		given.erase("alternatives")  # a resposta do jogador não traz as alternativas
		assert_true(AnswerValidator.is_correct(c, given), id)
		match c["type"]:
			"fill_blanks":
				var b: Array = c["answer"]["blanks"].duplicate()
				for t in FillBlanksValidator.token_ids(c):
					if t != b[0]:
						b[0] = t
						break
				assert_false(AnswerValidator.is_correct(c, {"blanks": b}), id)
			"order_lines":
				var o: Array = c["answer"]["order"].duplicate()
				o.reverse()
				assert_false(AnswerValidator.is_correct(c, {"order": o}), id)
			"find_bug":
				assert_false(AnswerValidator.is_correct(c, {"line": c["answer"]["line"]}), id + " sem o conserto")
		n += 1
	assert_eq(n, 27, "7 dos Módulos 5 a 8a + 3 do 8b + 3 do 8c + 14 dos duelos (10c)")
