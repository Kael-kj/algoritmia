extends GutTest
## Módulo 4: ContentLinter. Critério 1 do ROADMAP: cada fixture inválida reprova
## com o código do nome do arquivo; as válidas (inclusive C# e Kotlin) passam.

const FIXTURES := "res://tests/fixtures/content/"
## Erros que acompanham o da fixture por consequência (nenhum desde o Módulo 5a).
const EXPECTED_EXTRA := {}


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
	# 3 linhas: com 2, uma alternativa já cobriria todas as ordens (regra M5B-05).
	var c := _order_challenge()
	c["lines"].append({"id": "l3", "text": "x = 2"})
	c["answer"]["order"] = ["l1", "l2", "l3"]
	c["answer"]["alternatives"] = [["l1", "l2", "l3"]]  # igual à ordem principal
	assert_eq(_check(c), ["bad_answer"])
	c["answer"]["alternatives"] = [["l2", "l1", "l3"], ["l2", "l1", "l3"]]
	assert_eq(_check(c), ["bad_answer"], "alternativa repetida")
	c["answer"]["alternatives"] = [["l2", "l1"]]
	assert_eq(_check(c), ["bad_answer"], "alternativa incompleta")
	c["answer"]["alternatives"] = "l2,l1,l3"
	assert_eq(_check(c), ["bad_type"])
	c["answer"]["alternatives"] = [["l2", "l1", "l3"]]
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


func test_todo_tipo_tem_tela() -> void:
	# Módulo 8a: o último tipo (build_program) ganhou tela; a regra do
	# start_challenge (M5A-02) continua para tipos futuros.
	for t in ContentLinter.TYPES:
		assert_true(ChallengeService.SUPPORTED.has(t), "tipo com tela: " + t)


func test_codigo_python_indentacao_e_espacos() -> void:
	var c := _order_challenge()
	c["lines"][1]["text"] = "  x = 1"
	assert_eq(_check(c), ["bad_code"], "indentação de 2")
	c["lines"][1]["text"] = "x = 1 "
	assert_eq(_check(c), ["bad_code"], "espaço no fim")


## M4-01: cada campo (e cada item de lista) trocado por um valor de tipo errado
## deve gerar erro, nunca derrubar o linter (o GUT reprova erros de script).
func test_tipos_errados_nao_derrubam_o_linter() -> void:
	var bad_values := [[], {}, null, [[1]], {"x": [2]}]
	var tried := 0
	for fixture in ["logica", "python", "csharp", "kotlin"]:
		var bundle: Dictionary = _fixtures("valid")[fixture]
		for region in bundle["regions"].values():
			for original in region["challenges"]:
				for path in _paths(original):
					for bad in bad_values:
						if str(path[-1]) == "alternatives" and bad is Array and bad.is_empty():
							continue  # lista vazia de alternativas é válida
						var c: Dictionary = original.duplicate(true)
						_set_path(c, path, bad)
						var l := ContentLinter.new()
						var ok := l.check_challenge(c, region["region"], "fuzz")
						tried += 1
						if ok or l.errors.is_empty():
							fail_test("%s %s = %s passou sem erro" % [original["id"], path, bad])
	assert_gt(tried, 500, "casos testados")


## Caminhos de todos os campos e itens de um desafio: ["answer", "option"], ["options", 0, "text"]...
func _paths(c: Dictionary) -> Array:
	var out := []
	for k in c:
		if k == "id":
			continue
		out.append([k])
		var v = c[k]
		if v is Dictionary:
			for k2 in v:
				out.append([k, k2])
		elif v is Array and not v.is_empty():
			out.append([k, 0])
			if v[0] is Dictionary:
				for k2 in v[0]:
					out.append([k, 0, k2])
			elif v[0] is Array:
				out.append([k, 0, 0])
	return out


func _set_path(c: Dictionary, path: Array, value) -> void:
	var node = c
	for i in path.size() - 1:
		node = node[path[i]]
	node[path[-1]] = value


func test_brechas_do_texto_no_codigo() -> void:
	var cases := {
		"var a := \"Olá, herói da vila\"  # print(x)": "print( só no comentário",
		"var b := blueprint(\"Olá, herói da vila\")": "blueprint( não é print(",
		"var c := \"use print(x) para ver o valor\"": "print( dentro da string",
		"var d := \"\"\"Olá, herói da vila\"\"\"": "três aspas numa linha",
	}
	for code in cases:
		var l := ContentLinter.new()
		l.check_source(code, "x.gd")
		assert_eq(_codes(l.errors), ["text_in_code"], cases[code])
	var l := ContentLinter.new()
	l.check_source("var e := \"\"\"Olá,\nherói da\nvila\"\"\"\nvar f := 1", "x.gd")
	assert_eq(_codes(l.errors), ["text_in_code"], "três aspas em várias linhas")
	assert_eq(l.errors[0]["where"], "x.gd:1")
	l = ContentLinter.new()
	l.check_source("push_error(\"\"\"mensagem técnica\nem várias linhas\"\"\")", "x.gd")
	assert_eq(l.errors.size(), 0, "três aspas em chamada técnica")
	l = ContentLinter.new()
	l.check_source("# texto técnico: início\nvar g := \"três palavras aqui\"", "x.gd")
	assert_eq(_codes(l.errors), ["text_in_code"], "bloco sem fim")
	l = ContentLinter.new()
	l.check_source("\tMapData.invalid(\"mensagem bem técnica aqui\")", "x.gd")
	assert_eq(l.errors.size(), 0, "chamada qualificada")


func test_copia_de_fala_em_cena() -> void:
	var bundle: Dictionary = _fixtures("valid")["bundle_completo"].duplicate(true)
	bundle["regions"]["fx_ok"]["challenges"][0]["prompt"] = "Qual comando mostra um texto na tela do herói?"
	bundle["sources"] = {"res://fx/cena.tscn": "[node name=\"L\" type=\"Label\"]\ntext = \"Qual comando mostra um texto\"\n"}
	assert_eq(_codes(ContentLinter.new().lint_bundle(bundle)), ["text_in_code"])


func test_regras_novas_da_auditoria() -> void:
	var c := _order_challenge()
	c["lines"][0]["text"] = "x = [__]"
	assert_eq(_check(c), ["bad_code"], "lacuna fora de fill_blanks")
	c = _order_challenge()
	c["lines"][0]["text"] = "print(\"oi)"
	assert_eq(_check(c), ["bad_code"], "string sem fechar")
	c = _order_challenge()
	c["type"] = "find_bug"
	c["answer"] = {"line": "l2", "fix": "a"}
	c["fixes"] = [{"id": "a", "text": "x  = 1 "}, {"id": "b", "text": "x == 1"}]
	assert_eq(_check(c), ["bad_code"], "conserto segue as regras de código")
	c["fixes"] = [{"id": "a", "text": "x = 1"}, {"id": "b", "text": "x = 1"}]
	assert_eq(_check(c), ["bad_answer"], "consertos repetidos")
	c["fixes"] = [{"id": "a", "text": "    x = 1"}, {"id": "b", "text": "x = 1"}, {"id": "c", "text": "        x = 1"}]
	assert_eq(_check(c), [], "mesma linha com indentação diferente não é repetição (M4-R1)")
	c = _order_challenge()
	c["prompt"] = 5
	assert_eq(_check(c), ["bad_type"], "texto com tipo errado")
	c = _order_challenge()
	c["rev"] = 0
	assert_eq(_check(c), ["bad_type"], "rev 0")
	c = _order_challenge()
	c["lines"][0]["text"] = "x = 0\r"
	assert_eq(_check(c), ["bad_code"], "\\r")


func test_regiao_com_nome_diferente_fica_de_fora() -> void:
	var region: Dictionary = _fixtures("valid")["python"]["regions"]["fx_py"]
	var l := ContentLinter.new()
	assert_eq(l.check_region(region, "regions/outro.json", "outro"), [])
	assert_eq(_codes(l.errors), ["bad_id"])


func test_manifesto_e_mapas_referencias() -> void:
	var bundle: Dictionary = _fixtures("valid")["bundle_completo"].duplicate(true)
	bundle["manifest"]["content_version"] = "abc"
	assert_eq(_codes(ContentLinter.new().lint_bundle(bundle)), ["bad_manifest"])
	bundle = _fixtures("valid")["bundle_completo"].duplicate(true)
	bundle["maps"]["fx_a"]["doors"][0]["spawn"] = "nada"
	assert_eq(_codes(ContentLinter.new().lint_bundle(bundle)), ["bad_map"], "spawn inexistente no destino")
	bundle = _fixtures("valid")["bundle_completo"].duplicate(true)
	bundle["maps"]["fx_a"]["npcs"][0]["sprite"] = "sem_folha"
	assert_eq(_codes(ContentLinter.new().lint_bundle(bundle)), ["bad_map"], "sprite inexistente")


func _order_challenge() -> Dictionary:
	return {"id": "py.fx.ordem.001", "rev": 1, "language": "python", "type": "order_lines",
		"difficulty": 1, "points": 10, "ranked": true, "concepts": ["sequencia"], "prompt": "Ordene.",
		"lines": [{"id": "l1", "text": "x = 0"}, {"id": "l2", "text": "x = 1"}],
		"answer": {"order": ["l1", "l2"]}, "explanation": "Ordem.", "hints": ["Ordem."]}


func _check(c: Dictionary) -> Array:
	var l := ContentLinter.new()
	l.check_challenge(c, "fx", "teste")
	return _codes(l.errors)


func _program() -> Dictionary:
	return {"id": "lg.fx.caminho.001", "rev": 1, "language": "logica", "type": "build_program",
		"difficulty": 1, "points": 10, "ranked": false, "concepts": ["sequencia"], "prompt": "Vá.",
		"blocks": ["andar", "virar", "pegar", "repita"], "max_blocks": 4,
		"scenarios": [{"rows": ["######", "#H..G#", "######"], "facing": "right"}],
		"solution": [{"do": "repita", "times": 3, "body": [{"do": "andar"}]}],
		"explanation": "Três passos.", "hints": ["Conte."]}


func test_montar_o_programa() -> void:
	assert_eq(_check(_program()), [], "válido")
	var c := _program()
	c["language"] = "python"
	c["id"] = "py.fx.caminho.001"
	assert_has(_check(c), "bad_type", "só em lógica")
	c = _program()
	c["scenarios"][0]["rows"][1] = "#H..G"
	assert_eq(_check(c), ["bad_program"], "grade torta")
	c = _program()
	c["scenarios"][0]["rows"][1] = "#...G#"
	assert_eq(_check(c), ["bad_program"], "sem herói")
	c = _program()
	c["scenarios"][0]["rows"][1] = "#HH.G#"
	assert_eq(_check(c), ["bad_program"], "dois heróis")
	c = _program()
	c["scenarios"][0]["rows"][1] = "#H.XG#"
	assert_eq(_check(c), ["bad_program"], "letra desconhecida")
	c = _program()
	c["scenarios"][0]["rows"][1] = "#H...#"
	assert_eq(_check(c), ["bad_program"], "sem objetivo")
	c = _program()
	c["solution"] = [{"do": "andar"}, {"do": "andar"}]
	assert_eq(_check(c), ["bad_program"], "solução que não chega")
	c = _program()
	c["max_blocks"] = 1
	assert_eq(_check(c), ["bad_program"], "solução acima de max_blocks")
	c = _program()
	c["blocks"] = ["andar"]
	assert_eq(_check(c), ["bad_program"], "solução com bloco fora da paleta")
	c = _program()
	c["blocks"] = ["andar", "voar"]
	assert_eq(_check(c), ["bad_type"], "bloco desconhecido na paleta")
	c = _program()
	c["scenarios"].append({"rows": ["####", "#HG#", "####"], "facing": "right"})
	assert_eq(_check(c), ["bad_program"], "a solução precisa servir em todo cenário")
	c = _program()
	c["scenarios"][0]["extra"] = 1
	assert_eq(_check(c), ["unknown_field"])
	c = _program()
	c["ranked"] = true
	assert_eq(_check(c), ["bad_type"], "build_program usa ranked: false (M8A-05)")
	c = _program()
	c["answer"] = {}
	assert_eq(_check(c), ["unknown_field"], "a resposta é a solução")


## M5C-R1: a aspa simples no pseudocódigo vale também nas linhas do achar o bug.
func test_aspa_simples_em_linha_de_logica() -> void:
	var c := _order_challenge()
	c["id"] = "lg.fx.ordem.001"
	c["language"] = "logica"
	c["type"] = "find_bug"
	c["lines"] = [{"id": "l1", "text": "mostrar('oi')"}, {"id": "l2", "text": "andar"}]
	c["answer"] = {"line": "l1"}
	assert_eq(_check(c), ["bad_code"])


func test_regras_novas_do_5b() -> void:
	# M5B-05: 2 linhas + a outra ordem como alternativa = começa resolvido.
	var c := _order_challenge()
	c["answer"]["alternatives"] = [["l2", "l1"]]
	assert_eq(_check(c), ["bad_answer"], "todas as ordens são certas")
	c["answer"].erase("alternatives")
	assert_eq(_check(c), [], "só uma ordem certa")
	# M5B-08: ficha longa demais.
	var fb := {"id": "py.fx.variavel.001", "rev": 1, "language": "python", "type": "fill_blanks",
		"difficulty": 1, "points": 10, "ranked": true, "concepts": ["variavel"], "prompt": "Complete.",
		"code": "x = [__]", "tokens": [{"id": "t1", "text": "1"}, {"id": "t2", "text": "2"}],
		"answer": {"blanks": ["t1"]}, "explanation": "Um.", "hints": ["Um."]}
	assert_eq(_check(fb), [])
	fb["tokens"][1]["text"] = "y".repeat(ContentLinter.MAX_TOKEN + 1)
	assert_eq(_check(fb), ["text_too_long"])


# --- Módulo 5c: o verificador usa o tokenizador (M4-B4, M4-R4) -----------------

func _predict(language: String, code: String) -> Dictionary:
	var prefix: String = ContentLinter.LANGUAGES[language]
	return {"id": prefix + ".fx.prever.001", "rev": 1, "language": language, "type": "predict_output",
		"difficulty": 1, "points": 10, "ranked": true, "concepts": ["sequencia"], "prompt": "Prever.",
		"code": code, "options": [{"id": "a", "text": "1"}, {"id": "b", "text": "2"}],
		"answer": {"option": "a"}, "explanation": "Saída.", "hints": ["Leia."]}


func test_codigo_valido_que_antes_era_recusado() -> void:
	assert_eq(_check(_predict("python", "def f():\n    \"\"\"Soma dois\n    numeros (e mais).\"\"\"\n    return 1\nprint(f())")), [],
		"M4-R4: docstring de várias linhas")
	assert_eq(_check(_predict("csharp", "/* ( */\nint x = 1;\nConsole.WriteLine(x);")), [], "M4-B4: /* ( */")
	assert_eq(_check(_predict("csharp", "var p = @\"C:\\pasta (1)\n\"\"x\"\"\";\nConsole.WriteLine(p);")), [],
		"M4-B4: @\"...\" de várias linhas")
	assert_eq(_check(_predict("kotlin", "val t = \"\"\"linha (\nlinha 2\"\"\"\nprintln(t)")), [],
		"M4-B4: \"\"\" do Kotlin com (")
	assert_eq(_check(_predict("logica", "repita 2 vezes\n    mostrar(\"oi (\")  # )")), [],
		"pseudocódigo com # e ( no texto")


func test_erros_antigos_continuam_pegos() -> void:
	assert_eq(_check(_predict("python", "print(\"oi)")), ["bad_code"], "texto sem fechar")
	assert_eq(_check(_predict("python", "print(\"oi\"")), ["bad_code"], "( sem fechar")
	assert_eq(_check(_predict("python", "x = [1, 2)")), ["bad_code"], "par errado")
	assert_eq(_check(_predict("python", "print(\"a\nb\")")), ["bad_code"], "aspas simples não passam de linha")
	assert_eq(_check(_predict("kotlin", "/* (\nprintln(1)")), ["bad_code"], "comentário de bloco sem fechar")
	assert_eq(_check(_predict("python", "\"\"\"abre\nprint(1)")), ["bad_code"], "\"\"\" sem fechar")
	assert_eq(_check(_predict("csharp", "int x = 1; // (")), [], "// no C# continua comentário")
	assert_eq(_check(_predict("python", "x = 1  # (")), [], "# no Python continua comentário")
	for lang in ["logica", "python", "csharp", "kotlin"]:
		assert_eq(_check(_predict(lang, "x = \"abc\\\nxyz\"")), ["bad_code"], "M5C-01: \\ no fim da linha não continua o texto (%s)" % [lang])
	assert_eq(_check(_predict("python", "x = \"\"\"abc\\\nxyz\"\"\"")), [], "no texto de várias linhas a \\ pode ficar no fim")
	assert_eq(_check(_predict("logica", "mostrar('oi')")), ["bad_code"], "M5C-03: aspa simples no pseudocódigo")
	assert_eq(_check(_predict("logica", "mostrar(\"d'água\")")), [], "apóstrofo dentro do texto vale")


## Montar o programa com as peças do 8b: conta as moedas em 2 cenários.
func _program_8b() -> Dictionary:
	return {"id": "lg.fx.moedas.001", "rev": 1, "language": "logica", "type": "build_program",
		"difficulty": 2, "points": 20, "ranked": false, "concepts": ["variavel"], "prompt": "Conte.",
		"blocks": ["andar", "se", "enquanto", "atribuir"], "sensors": ["ha_moeda", "na_bandeira"],
		"variables": ["moedas"],
		"scenarios": [{"rows": ["HM.M.G"], "facing": "right", "expect": {"moedas": 2}},
			{"rows": ["H.MMMG"], "facing": "right", "expect": {"moedas": 3}}],
		"solution": [{"do": "enquanto", "cond": {"not": {"sense": "na_bandeira"}}, "body": [
			{"do": "andar"}, {"do": "se", "cond": {"sense": "ha_moeda"}, "then": [
				{"do": "atribuir", "var": "moedas", "add": 1}]}]}],
		"explanation": "Contou.", "hints": ["Conte."]}


func test_montar_o_programa_8b() -> void:
	assert_eq(_check(_program_8b()), [], "válido")
	var c := _program_8b()
	c["sensors"] = ["na_bandeira"]
	assert_eq(_check(c), ["bad_program"], "a solução usa um sensor não liberado")
	c = _program_8b()
	c["sensors"] = ["voar"]
	assert_eq(_check(c), ["bad_type"], "sensor desconhecido")
	c = _program_8b()
	c["sensors"] = ["ha_moeda", "ha_moeda"]
	assert_eq(_check(c), ["bad_type"], "sensor repetido")
	c = _program_8b()
	c["variables"] = []
	assert_eq(_check(c), ["bad_type"], "atribuir sem variáveis")
	for name in ["Moedas", "se", "andar", "1x", "moedas moedas", "abcdefghijklm", 3]:
		c = _program_8b()
		c["variables"] = [name]
		assert_eq(_check(c), ["bad_type"], "nome de variável inválido: %s" % [name])
	c = _program_8b()
	c["variables"] = ["moedas", "ouro", "prata"]
	assert_eq(_check(c), ["bad_type"], "no máximo 2 variáveis")
	c = _program_8b()
	c["scenarios"][1]["expect"] = {"moedas": 3, "ouro": 0}  # 0: a solução até "acertaria"
	assert_eq(_check(c), ["bad_program"], "expect de variável não declarada")
	c = _program_8b()
	c["scenarios"][1]["expect"]["moedas"] = 4
	assert_eq(_check(c), ["bad_program"], "a solução erra a contagem num cenário")
	c = _program_8b()
	c["scenarios"][0]["extra"] = 1
	assert_eq(_check(c), ["unknown_field"])
	c = _program_8b()
	c["blocks"] = ["andar", "enquanto"]
	c["variables"] = []
	c["sensors"] = []
	c["scenarios"] = [{"rows": ["H.G"], "facing": "right"}]
	c["solution"] = [{"do": "andar"}, {"do": "andar"}]
	assert_eq(_check(c), ["bad_type"], "enquanto sem nada para testar")
	c = _program_8b()
	c["solution"] = [{"do": "atribuir", "var": "moedas", "value": 2}, {"do": "enquanto", "cond": {"not": {"sense": "na_bandeira"}}, "body": [{"do": "andar"}]}]
	assert_eq(_check(c), ["bad_program"], "solução decorada falha no 2º cenário")


## Os desafios do 8c, como estão no conteúdo, com o id da região de teste.
func _program_8c(id: String) -> Dictionary:
	var c := ContentDB.get_challenge(id)
	c["id"] = "lg.fx.%s.001" % [id.split(".")[2]]
	return c


func test_montar_o_programa_8c() -> void:
	for id in ["lg.tutorial.contornar.001", "lg.tutorial.fila.001", "lg.tutorial.fila_arvores.001"]:
		assert_eq(_check(_program_8c(id)), [], "válido: " + id)
	var c := _program_8c("lg.tutorial.contornar.001")
	c["procedures"] = []
	assert_eq(_check(c), ["bad_program"], "a solução define um procedimento que o desafio não tem")
	for names in [["andar"], ["Contornar"], ["a", "b", "c"], ["x", "x"], "contornar", [3]]:
		c = _program_8c("lg.tutorial.contornar.001")
		c["procedures"] = names
		assert_eq(_check(c), ["bad_type"], "procedures inválido: %s" % [names])
	c = _program_8c("lg.tutorial.contornar.001")
	c["blocks"] = ["andar", "virar", "chamar"]
	assert_eq(_check(c), ["bad_type"], "chamar não entra em blocks")
	c = _program_8c("lg.tutorial.contornar.001")
	c["max_blocks"] = 12
	assert_eq(_check(c), ["bad_program"], "a solução passa do max_blocks")
	c = _program_8c("lg.tutorial.contornar.001")
	c["solution"][0]["body"].append({"do": "chamar", "name": "contornar"})
	assert_eq(_check(c), ["bad_program"], "procedimento chamando a si mesmo")
	# Lista.
	c = _program_8c("lg.tutorial.fila.001")
	c.erase("item_name")
	assert_eq(_check(c), ["bad_type"], "para_cada sem item_name")
	c = _program_8c("lg.tutorial.fila.001")
	c["item_name"] = "pedidos"
	assert_eq(_check(c), ["bad_type"], "lista e item com o mesmo nome")
	c = _program_8c("lg.tutorial.fila.001")
	c["variables"] = ["pedido"]
	assert_eq(_check(c), ["bad_type"], "variável com o nome do item")
	c = _program_8c("lg.tutorial.fila.001")
	c["scenarios"][1].erase("list")
	assert_eq(_check(c), ["bad_program"], "cenário sem list")
	# Sem fila na grade, o cenário sem list não quebra por outro motivo.
	c = _program_8c("lg.tutorial.fila.001")
	c["blocks"] = ["andar", "para_cada"]
	c["scenarios"] = [{"rows": ["H.G"], "facing": "right", "list": [1]}, {"rows": ["H.G"], "facing": "right"}]
	c["solution"] = [{"do": "andar"}, {"do": "andar"}]
	assert_eq(_check(c), ["bad_program"], "para_cada com um cenário sem list (e sem fila)")
	c["scenarios"][1]["list"] = [0]
	assert_eq(_check(c), [], "com list nos dois: vale")
	c = _program_8c("lg.tutorial.fila.001")
	c["scenarios"][0]["list"] = [2, 1]
	assert_eq(_check(c), ["bad_program"], "fila de 3 com lista de 2")
	c = _program_8c("lg.tutorial.fila.001")
	c["scenarios"][0]["list"] = [2, 1, 10]
	assert_eq(_check(c), ["bad_program"], "número da lista fora de 0..9")
	c = _program_8c("lg.tutorial.fila.001")
	c["scenarios"][0]["list"] = [2, 2, 3]
	assert_eq(_check(c), [], "a solução lê a lista: outra lista também vale")
	c["solution"] = [{"do": "andar"}, {"do": "virar", "to": "direita"}, {"do": "entregar"}, {"do": "entregar"}]
	assert_eq(_check(c), ["bad_program"], "solução decorada falha")
	c = _program_8c("lg.tutorial.fila.001")
	c["scenarios"][0]["extra"] = 1
	assert_eq(_check(c), ["unknown_field"])


func test_paleta_que_nao_cabe() -> void:
	var c := _program_8c("lg.tutorial.fila_arvores.001")
	assert_lte(ProgramSim.palette_width(PseudoLang.palette_labels(c["blocks"], c["procedures"])), ProgramSim.MAX_PALETTE_WIDTH)
	c["procedures"] = ["contornar", "pular"]
	c["solution"].push_front({"do": "definir", "name": "pular", "body": []})
	assert_eq(_check(c), ["bad_type"], "8 botões com nomes longos não cabem em 480")
	c = _program_8c("lg.tutorial.fila_arvores.001")
	c["procedures"] = ["contorne_ali"]  # 12 letras: 466 de 460 px
	c["solution"][0]["name"] = "contorne_ali"
	c["solution"][1]["body"][4]["name"] = "contorne_ali"
	assert_eq(_check(c), ["bad_type"], "nome longo demais para a paleta")


# --- duelos (Módulo 9) --------------------------------------------------------

## O conteúdo real sem os scripts (mais rápido); cada caso muda uma coisa.
func _duel_bundle() -> Dictionary:
	var b := ContentLinter.load_project()
	b.erase("sources")
	return b


func _duel_codes(b: Dictionary) -> Array:
	return _codes(ContentLinter.new().lint_bundle(b))


func test_duelos() -> void:
	var base := _duel_bundle()
	assert_eq(_duel_codes(base), [], "o conteúdo real passa")
	var lia := func(b: Dictionary) -> Dictionary: return b["duels"]["duels"][0]
	var iris := func(b: Dictionary) -> Dictionary: return b["duels"]["duels"][1]
	var cases := {
		"kind": func(b): lia.call(b)["kind"] = "chefe",
		"energia baixa": func(b): lia.call(b)["energy"] = 7,
		"energia alta": func(b): lia.call(b)["energy"] = 31,
		"ataque baixo": func(b): lia.call(b)["attack"] = 1,
		"herói não aguenta 2 erros": func(b): lia.call(b)["attack"] = 5,
		"rival sem sight": func(b): lia.call(b).erase("sight"),
		"sight longe demais": func(b): lia.call(b)["sight"] = 6,
		"rival com Selo": func(b): lia.call(b)["seal"] = 2,
		"guardião com sight": func(b): iris.call(b)["sight"] = 2,
		"guardião sem Selo": func(b): iris.call(b).erase("seal"),
		"Selo 9": func(b): iris.call(b)["seal"] = 9,
		"um desafio só": func(b): lia.call(b)["challenges"] = ["lg.tutorial.sequencia.001"],
		"desafio repetido": func(b): lia.call(b)["challenges"] = ["lg.tutorial.sequencia.001", "lg.tutorial.sequencia.001"],
		"desafio inexistente": func(b): lia.call(b)["challenges"][0] = "lg.tutorial.nada.001",
		"fala vazia": func(b): lia.call(b)["intro"] = " ",
		"fala longa": func(b): lia.call(b)["win"] = "a".repeat(181),
		"nome longo": func(b): lia.call(b)["name"] = "Lia da Silva Souza",
		"ação desconhecida": func(b): iris.call(b)["on_win"] = [{"start_challenge": "lg.tutorial.sequencia.001"}],
		"valor de ação inválido": func(b): iris.call(b)["on_win"] = [{"set_flag": "Com Espaço"}],
		"campo estranho": func(b): lia.call(b)["vida"] = 3,
		"sprite inexistente": func(b): lia.call(b)["sprite"] = "sem_folha",
		"id repetido": func(b): iris.call(b)["id"] = "lia_vila",
		"id inválido": func(b): lia.call(b)["id"] = "Lia Vila",
		"duelo sem NPC": func(b): b["duels"]["duels"].append(lia.call(b).merged({"id": "outra"}, true)),
	}
	for k in cases:
		var b: Dictionary = base.duplicate(true)
		cases[k].call(b)
		assert_true("bad_duel" in _duel_codes(b), k + ": " + str(_duel_codes(b)))
	# Selo repetido entre guardiões.
	var b2: Dictionary = base.duplicate(true)
	var other: Dictionary = iris.call(b2).duplicate(true)
	other["id"] = "outra_guardia"
	b2["duels"]["duels"].append(other)
	b2["maps"]["village"]["npcs"].append({"id": "outra", "sprite": "iris", "cell": [5, 15], "facing": "up", "duel": "outra_guardia"})
	# O duelo recusado também deixa o NPC dele sem duelo (bad_map).
	assert_true("bad_duel" in _duel_codes(b2), "Selo 1 dado duas vezes")



func test_desafios_proprios_por_duelo() -> void:
	# Módulo 10c: exclusivos do duelo e em número suficiente para a luta não repetir.
	var base := _duel_bundle()
	var duel := func(b: Dictionary, i: int) -> Dictionary: return b["duels"]["duels"][i]
	var cases := {
		"também está num terminal": func(b): duel.call(b, 0)["challenges"][0] = "lg.tutorial.sequencia.001",
		"já é do duelo lia_vila": func(b): duel.call(b, 2)["challenges"][0] = "lg.tutorial.duelo_lia.001",
		"precisa de pelo menos 4 desafios": func(b): duel.call(b, 0)["challenges"].pop_back(),
		"precisa de pelo menos 5 desafios": func(b): duel.call(b, 0)["energy"] = 13,
	}
	for k in cases:
		var b: Dictionary = base.duplicate(true)
		cases[k].call(b)
		var errs := ContentLinter.new().lint_bundle(b)
		assert_eq(_codes(errs), ["bad_duel"], k)
		assert_true(errs.size() == 1 and str(errs[0]["message"]).contains(k), "%s: %s" % [k, errs])
	# Dificuldade maior pede menos acertos: a Lia com um desafio de dificuldade 2.
	var b3: Dictionary = base.duplicate(true)
	duel.call(b3, 0)["energy"] = 16  # 4 acertos de 4 + 1 = 5; tem 4
	assert_eq(_duel_codes(b3), ["bad_duel"])
	for c in b3["regions"]["tutorial"]["challenges"]:
		if str(c["id"]).begins_with("lg.tutorial.duelo_lia."):
			c["difficulty"] = 2  # 3 acertos de 6 + 1 = 4
			c["points"] = 20
	assert_eq(_duel_codes(b3), [], "o golpe maior reduz o mínimo")
	# Desafio de duelo não conta como feito: as Conquistas contam só os dos terminais.
	var b4: Dictionary = base.duplicate(true)
	for a in b4["achievements"]["achievements"]:
		if a["when"].has("challenges"):
			a["when"]["challenges"] = 14
	assert_true("bad_journey" in _duel_codes(b4), "14 desafios: o conteúdo tem 13 fora dos duelos")


func test_npcs_de_duelo_no_mapa() -> void:
	var base := _duel_bundle()
	var npc := func(b: Dictionary, id: String) -> Dictionary:
		return b["maps"]["village"]["npcs"].filter(func(n): return n["id"] == id)[0]
	var cases := {
		"duelo inexistente": func(b): npc.call(b, "lia")["duel"] = "ninguem",
		"sprite diferente do duelo": func(b): npc.call(b, "lia")["sprite"] = "hero",
		"rival sem facing": func(b): npc.call(b, "lia").erase("facing"),
		"duelo e diálogo juntos": func(b): npc.call(b, "lia")["dialogue"] = "gabriel_intro",
		"rest que não é spawn": func(b): b["maps"]["house"]["rest"] = "porta",
	}
	for k in cases:
		var b: Dictionary = base.duplicate(true)
		cases[k].call(b)
		assert_true("bad_map" in _duel_codes(b), k + ": " + str(_duel_codes(b)))
	var b2: Dictionary = base.duplicate(true)
	npc.call(b2, "iris").erase("facing")
	assert_eq(_duel_codes(b2), [], "guardião pode ficar sem facing")
	b2["maps"]["village"]["npcs"].append(npc.call(b2, "lia").merged({"id": "lia2", "cell": [5, 15]}, true))
	assert_eq(_duel_codes(b2), ["bad_duel"], "dois NPCs com o mesmo duelo")


func test_eventos_com_o_conteudo_real() -> void:
	# Módulo 10a: o verificador confere os eventos contra mapas, diálogos e duelos reais.
	var base := _duel_bundle()
	assert_false("bad_event" in _duel_codes(base), "o conteúdo real passa")
	var b: Dictionary = base.duplicate(true)
	b["events"]["events"][0]["if"] = {"won": "duelo_que_nao_existe"}
	assert_true("bad_event" in _duel_codes(b), "duelo inexistente na condição (M10A-04)")
	b = base.duplicate(true)
	b["events"]["events"][0]["steps"].append({"say": "fala_que_nao_existe"})
	assert_true("bad_event" in _duel_codes(b), "diálogo inexistente no mapa")


func test_jornada_com_o_conteudo_real() -> void:
	# Módulo 10b: o exemplo do diário passa pelas regras do código de lógica.
	var base := _duel_bundle()
	assert_false("bad_journey" in _duel_codes(base), "o conteúdo real passa")
	var cases := {
		"tabulação no exemplo": func(b): b["journal"]["entries"][0]["example"] = "repita 2 vezes\n\tandar\nfim",
		"texto sem fechar": func(b): b["journal"]["entries"][0]["example"] = "falar(\"oi)",
		"aspas simples": func(b): b["journal"]["entries"][0]["example"] = "falar('oi')",
		"desafio inexistente": func(b): b["journal"]["entries"][0]["if"] = {"done": "lg.tutorial.nao_existe.001"},
		"8 Selos faltando": func(b): b["journey"]["seals"].pop_back(),
		"flag que ninguém liga (M10B-02)": func(b): b["achievements"]["achievements"][0]["when"] = {"flag": "flag_que_ninguem_liga"},
		"evento que não existe": func(b): b["achievements"]["achievements"][0]["when"] = {"flag": "event.cena_que_nao_existe"},
		"mais desafios que o conteúdo": func(b): b["achievements"]["achievements"][0]["when"] = {"challenges": 999},
		"flag do diário que ninguém liga": func(b): b["journal"]["entries"][0]["if"] = {"flag": "ninguem_liga"},
	}
	for k in cases:
		var b: Dictionary = base.duplicate(true)
		cases[k].call(b)
		var codes := _duel_codes(b)
		assert_true("bad_journey" in codes, k)
		assert_eq(codes.filter(func(c): return c != "bad_journey"), [], k + ": só bad_journey")


func test_flags_que_o_jogo_liga_valem_na_conquista() -> void:
	# M10B-02: set_flag de diálogo, cena feita, duelo vencido, Selo, porta e desafio.
	var base := _duel_bundle()
	for f in ["house_key", "event.gabriel_rota", "duel.won.iris_vila", "seal.3",
			"door_open.route_1", "done.lg.tutorial.caminho.001"]:
		var b: Dictionary = base.duplicate(true)
		b["achievements"]["achievements"][0]["when"] = {"flag": f}
		assert_eq(_duel_codes(b), [], f)
