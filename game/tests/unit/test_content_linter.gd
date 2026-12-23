extends GutTest
## Módulo 4: ContentLinter. Critério 1 do ROADMAP: cada fixture inválida reprova
## com o código do nome do arquivo; as válidas (inclusive C# e Kotlin) passam.

const FIXTURES := "res://tests/fixtures/content/"
## Erros que acompanham o da fixture por consequência (start_challenge só é
## liberado no Módulo 5a, então o DialogueRunner ainda recusa a ação).
const EXPECTED_EXTRA := {"missing_challenge": ["bad_dialogue"]}


func _fixtures(kind: String) -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at(FIXTURES + kind):
		if f.ends_with(".json"):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + kind + "/" + f))
			assert_true(parsed is Dictionary, "fixture ilegível: " + f)
			out[f.get_basename()] = parsed if parsed is Dictionary else {}
	return out


func _codes(errors: Array) -> Array:
	return errors.map(func(e): return e["code"])


func _dump(errors: Array) -> String:
	return "\n".join(errors.map(func(e): return ContentLinter.format(e)))


func test_fixtures_validas_passam() -> void:
	var valid := _fixtures("valid")
	for name in ["logica", "python", "csharp", "kotlin", "bundle_completo"]:
		assert_true(valid.has(name), "falta a fixture válida " + name)
	for name in valid:
		var errors := ContentLinter.new().lint_bundle(valid[name])
		assert_eq(errors.size(), 0, "%s deveria passar:\n%s" % [name, _dump(errors)])


func test_cada_fixture_invalida_reprova_com_seu_codigo() -> void:
	var invalid := _fixtures("invalid")
	assert_gt(invalid.size(), 0)
	for name in invalid:
		assert_true(name in ContentLinter.CODES, "fixture sem código correspondente: " + name)
		var errors := ContentLinter.new().lint_bundle(invalid[name])
		assert_true(name in _codes(errors), "%s deveria gerar '%s'; gerou:\n%s" % [name, name, _dump(errors)])
		var others := _codes(errors).filter(func(c): return c != name and not c in EXPECTED_EXTRA.get(name, []))
		assert_eq(others, [], "%s gerou outros erros (fixture deve testar uma regra só):\n%s" % [name, _dump(errors)])


func test_todo_codigo_tem_fixture() -> void:
	var invalid := _fixtures("invalid")
	for code in ContentLinter.CODES:
		assert_true(invalid.has(code), "regra '%s' sem fixture em invalid/" % code)


func test_conteudo_real_passa() -> void:
	var bundle := ContentLinter.load_project()
	assert_gt(bundle["regions"].size(), 0)
	assert_gt(bundle["dialogues"].size(), 0)
	assert_gt(bundle["maps"].size(), 1)
	assert_gt(bundle["sources"].size(), 10)
	var errors := ContentLinter.new().lint_bundle(bundle)
	assert_eq(errors.size(), 0, _dump(errors))


func test_texto_no_codigo() -> void:
	var l := ContentLinter.new()
	l.check_source("var a := \"Bem-vindo à vila, herói\"", "x.gd")
	assert_eq(_codes(l.errors), ["text_in_code"], "frase proibida")
	l.errors = []
	l.check_source("\tpush_error(\"isto é técnico demais\")", "x.gd")
	l.check_source("\t_log(\"porta %s destrancada agora\" % id)", "x.gd")
	l.check_source("var b := \"três palavras aqui\"  # texto técnico", "x.gd")
	l.check_source("## Comentário de documentação com frase.", "x.gd")
	l.check_source("var c := \"%s, variante %d\" % [a, b]", "x.gd")
	l.check_source("var d := \"res://content/pt_BR/x.json\"", "x.gd")
	l.check_source("var e := 1  # comentário \"com aspas e frase longa\"", "x.gd")
	assert_eq(l.errors.size(), 0, _dump(l.errors))
	l.check_source("# texto técnico: início\nvar js := \"var a = 1; var b = 2\"\n# texto técnico: fim\nvar f := \"de novo uma frase\"", "x.gd")
	assert_eq(l.errors.size(), 1, "só a linha depois do bloco")
	assert_eq(l.errors[0]["where"], "x.gd:4")


func test_inteiros_do_json() -> void:
	assert_true(ContentLinter.is_int(10))
	assert_true(ContentLinter.is_int(10.0))
	assert_false(ContentLinter.is_int(10.5))
	assert_false(ContentLinter.is_int("10"))
	assert_false(ContentLinter.is_int(null))


func test_order_lines_alternativas() -> void:
	var c := _order_challenge()
	c["answer"]["alternatives"] = [["l1", "l2"]]  # igual à ordem principal
	assert_eq(_check(c), ["bad_answer"])
	c["answer"]["alternatives"] = [["l2", "l1"], ["l2", "l1"]]
	assert_eq(_check(c), ["bad_answer"], "alternativa repetida")
	c["answer"]["alternatives"] = [["l2"]]
	assert_eq(_check(c), ["bad_answer"], "alternativa incompleta")
	c["answer"]["alternatives"] = "l2,l1"
	assert_eq(_check(c), ["bad_type"])
	c["answer"]["alternatives"] = [["l2", "l1"]]
	assert_eq(_check(c), [])


func test_order_lines_programa_desbalanceado() -> void:
	var c := _order_challenge()
	c["lines"][0]["text"] = "print((1)"
	assert_eq(_check(c), ["bad_code"])


func test_find_bug_conserto() -> void:
	var c := _order_challenge()
	c["type"] = "find_bug"
	c["answer"] = {"line": "l2", "fix": "a"}
	assert_eq(_check(c), ["bad_answer"], "fix sem fixes")
	c["fixes"] = [{"id": "a", "text": "x = 1"}, {"id": "b", "text": "x == 1"}]
	assert_eq(_check(c), [])
	c["answer"] = {"line": "l2"}
	assert_eq(_check(c), ["missing_field"], "fixes sem answer.fix")
	c["answer"] = {"line": "l9", "fix": "a"}
	assert_eq(_check(c), ["bad_answer"])


func test_lacunas_exigem_distrator() -> void:
	var c := {"id": "py.fx.lacuna.001", "rev": 1, "language": "python", "type": "fill_blanks",
		"difficulty": 1, "points": 10, "ranked": true, "concepts": ["for"], "prompt": "Complete.",
		"code": "[__] i in range(3):\n    print(i)",
		"tokens": [{"id": "t_for", "text": "for"}, {"id": "t_in", "text": "in"}],
		"answer": {"blanks": ["t_for"]}, "explanation": "for.", "hints": ["for."]}
	assert_eq(_check(c), [])
	c["tokens"] = [{"id": "t_for", "text": "for"}, {"id": "t_for", "text": "in"}]
	assert_eq(_check(c), ["bad_id"], "token repetido")


func test_id_combina_com_linguagem_e_regiao() -> void:
	var c := _order_challenge()
	c["language"] = "kotlin"
	assert_eq(_check(c), ["bad_id"], "prefixo py com kotlin")
	c = _order_challenge()
	var l := ContentLinter.new()
	assert_false(l.check_challenge(c, "outra", "x"))
	assert_eq(_codes(l.errors), ["bad_id"], "região diferente da do id")


func test_comandos_nao_ranqueados() -> void:
	var c := _order_challenge()
	c["type"] = "command_sequence"
	c["ranked"] = true
	assert_eq(_check(c), ["bad_type"])
	c["ranked"] = false
	assert_eq(_check(c), [], "campos da grade só no Módulo 6")


func test_codigo_python_indentacao_e_espacos() -> void:
	var c := _order_challenge()
	c["lines"][1]["text"] = "  x = 1"
	assert_eq(_check(c), ["bad_code"], "indentação de 2")
	c["lines"][1]["text"] = "x = 1 "
	assert_eq(_check(c), ["bad_code"], "espaço no fim")


func _order_challenge() -> Dictionary:
	return {"id": "py.fx.ordem.001", "rev": 1, "language": "python", "type": "order_lines",
		"difficulty": 1, "points": 10, "ranked": true, "concepts": ["sequencia"], "prompt": "Ordene.",
		"lines": [{"id": "l1", "text": "x = 0"}, {"id": "l2", "text": "x = 1"}],
		"answer": {"order": ["l1", "l2"]}, "explanation": "Ordem.", "hints": ["Ordem."]}


func _check(c: Dictionary) -> Array:
	var l := ContentLinter.new()
	l.check_challenge(c, "fx", "teste")
	return _codes(l.errors)
