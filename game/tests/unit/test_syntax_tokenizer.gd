extends GutTest
## Módulo 5c: tokenizador do realce de sintaxe (fixtures das 4 linguagens).

const T := preload("res://scripts/logic/syntax_tokenizer.gd")
const FIXTURE_DIRS := ["res://content/", "res://tests/fixtures/content/"]


## Só os pedaços com tipo que importa (sem espaço), como "tipo:texto".
func _kinds(code: String, language: String) -> Array:
	var out := []
	for t: Dictionary in T.tokenize(code, language)["tokens"]:
		if t["kind"] != T.SPACE:
			out.append("%s:%s" % [t["kind"], t["text"]])
	return out


func _join(tokens: Array) -> String:
	var s := ""
	for t: Dictionary in tokens:
		s += t["text"]
	return s


# --- fixtures por linguagem ----------------------------------------------------

func test_pseudocodigo() -> void:
	var code := "repita 3 vezes\n    andar\n    se não porta_aberta então\n        abrir(porta)  # entra\nmostrar(\"Olá, posição\")"
	assert_eq(_kinds(code, "logica"), [
		"keyword:repita", "number:3", "keyword:vezes",
		"command:andar",
		"keyword:se", "keyword:não", "name:porta_aberta", "keyword:então",
		"command:abrir", "punct:(", "name:porta", "punct:)", "comment:# entra",
		"command:mostrar", "punct:(", "string:\"Olá, posição\"", "punct:)",
	])


func test_pseudocodigo_nomes_com_acento() -> void:
	assert_eq(_kinds("posição = senão_vale", "logica"), ["name:posição", "punct:=", "name:senão_vale"],
		"palavra-chave só quando é a palavra inteira")


func test_python() -> void:
	var code := "def soma(a, b):\n    \"\"\"Soma (dois)\n    números.\"\"\"\n    return a + b  # fim\nprint(f\"{soma(1, 2.5)}\", 'x', len([1]))"
	assert_eq(_kinds(code, "python"), [
		"keyword:def", "command:soma", "punct:(", "name:a", "punct:,", "name:b", "punct:)", "punct::",
		"string:\"\"\"Soma (dois)\n    números.\"\"\"",
		"keyword:return", "name:a", "punct:+", "name:b", "comment:# fim",
		"command:print", "punct:(", "string:f\"{soma(1, 2.5)}\"", "punct:,", "string:'x'", "punct:,",
		"command:len", "punct:(", "punct:[", "number:1", "punct:]", "punct:)", "punct:)",
	])


func test_python_escape_e_numero() -> void:
	assert_eq(_kinds("x = \"a\\\"b\" + 'c'\ny = 10_000 + 3.14", "python"), [
		"name:x", "punct:=", "string:\"a\\\"b\"", "punct:+", "string:'c'",
		"name:y", "punct:=", "number:10_000", "punct:+", "number:3.14",
	])


func test_csharp() -> void:
	var code := "/* bloco ( */\nvar s = @\"C:\\pasta \"\"x\"\"\";\nConsole.WriteLine($\"{s}\"); // )"
	assert_eq(_kinds(code, "csharp"), [
		"comment:/* bloco ( */",
		"keyword:var", "name:s", "punct:=", "string:@\"C:\\pasta \"\"x\"\"\"", "punct:;",
		"command:Console", "punct:.", "command:WriteLine", "punct:(", "string:$\"{s}\"", "punct:)",
		"punct:;", "comment:// )",
	])


func test_kotlin() -> void:
	var code := "val t = \"\"\"linha (1\nlinha 2\"\"\"\nfun main() { println(\"\\$t\") }"
	assert_eq(_kinds(code, "kotlin"), [
		"keyword:val", "name:t", "punct:=", "string:\"\"\"linha (1\nlinha 2\"\"\"",
		"keyword:fun", "command:main", "punct:(", "punct:)", "punct:{",
		"command:println", "punct:(", "string:\"\\$t\"", "punct:)", "punct:}",
	])


# --- garantias -----------------------------------------------------------------

## Juntar os pedaços devolve o código, para todo código do conteúdo e das fixtures.
func test_soma_dos_pedacos_e_o_codigo() -> void:
	var codes := _all_code()
	assert_gt(codes.size(), 20, "achou código suficiente para testar")
	for item: Array in codes:
		for lang in T.LANGS:
			var r := T.tokenize(item[0], lang)
			assert_eq(_join(r["tokens"]), item[0], "%s em %s" % [item[1], lang])


func test_soma_dos_pedacos_com_lixo() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var alphabet := "ab ç\"'#/*\\\n()[]{}@$fr1.=_"
	for k in 300:
		var s := ""
		for c in rng.randi_range(0, 30):
			s += alphabet[rng.randi_range(0, alphabet.length() - 1)]
		for lang in T.LANGS:
			assert_eq(_join(T.tokenize(s, lang)["tokens"]), s)


func test_texto_sem_fechar() -> void:
	var r := T.tokenize("x = 1\nprint(\"oi)\ny = 2", "python")
	assert_eq(r["error"], T.ERR_STRING)
	assert_eq(r["error_line"], 2)
	assert_eq(T.tokenize("print(\"oi\nmais\")", "logica")["error"], T.ERR_STRING, "aspas simples não passam de linha")
	assert_eq(T.tokenize("\"\"\"abre e não fecha", "python")["error"], T.ERR_STRING)


func test_comentario_de_bloco_sem_fechar() -> void:
	assert_eq(T.tokenize("x /* (", "kotlin")["error"], T.ERR_COMMENT)
	assert_eq(T.tokenize("x /* ( */", "kotlin")["error"], "")


func test_parenteses_dentro_de_texto_e_comentario_nao_contam() -> void:
	assert_eq(T.check_balance(T.tokenize("print(\")\")  # (", "python")["tokens"]), "")
	assert_eq(T.check_balance(T.tokenize("f(x", "python")["tokens"]), "'(' aberto e não fechado")
	assert_eq(T.check_balance(T.tokenize("f(x]", "python")["tokens"]), "']' sem par")


func test_linguagem_desconhecida_vira_um_pedaco() -> void:
	assert_eq(T.tokenize("a b", "cobol")["tokens"], [{"kind": T.NAME, "text": "a b"}])


func test_slice_corta_nas_pontas() -> void:
	var tokens: Array = T.tokenize("x = \"abc\"", "python")["tokens"]
	assert_eq(T.slice(tokens, 2, 6), [{"kind": T.PUNCT, "text": "="}, {"kind": T.SPACE, "text": " "},
		{"kind": T.STRING, "text": "\"a"}])
	assert_eq(_join(T.slice(tokens, 0, 9)), "x = \"abc\"")


func test_pseudocodigo_usa_a_lista_unica() -> void:
	for w in PseudoLang.KEYWORDS:
		assert_eq(_kinds(w, "logica"), ["keyword:" + w])
	for w in PseudoLang.COMMANDS:
		assert_eq(_kinds(w, "logica"), ["command:" + w])


# --- apoio ---------------------------------------------------------------------

## [código, de onde] de todos os campos de código dos JSONs de conteúdo e fixtures.
func _all_code() -> Array:
	var out := []
	for dir in FIXTURE_DIRS:
		_scan(dir, out)
	return out


func _scan(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + f))
			_collect(data, dir + f, out)
	for d in DirAccess.get_directories_at(dir):
		_scan(dir + d + "/", out)


func _collect(v: Variant, where: String, out: Array) -> void:
	if v is Dictionary:
		for k in v:
			if (k == "code" or k == "text") and v[k] is String:
				out.append([v[k], where])
			else:
				_collect(v[k], where, out)
	elif v is Array:
		for x in v:
			_collect(x, where, out)
