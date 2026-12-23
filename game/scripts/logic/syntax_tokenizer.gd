class_name SyntaxTokenizer
## Divide código em pedaços com tipo, para o realce de sintaxe e para o verificador
## de conteúdo (Módulo 5c). Lógica pura e genérica: cada linguagem é uma tabela
## (palavras-chave, comandos, comentários e tipos de aspas).
##
## Garantia: juntar o texto de todos os pedaços devolve o código original, sem
## faltar nem sobrar um caractere.

## Tipos de pedaço.
const KEYWORD := "keyword"
const COMMAND := "command"
const STRING := "string"
const NUMBER := "number"
const COMMENT := "comment"
const NAME := "name"
const PUNCT := "punct"
const SPACE := "space"

## Erros de [method tokenize] (o verificador transforma em bad_code).
const ERR_STRING := "unclosed_string"
const ERR_COMMENT := "unclosed_comment"

## Aspas: [abre, fecha, várias linhas?, escape com barra?, prefixos aceitos].
## A ordem importa: a abertura mais longa vem antes ("""" antes de ").
const LANGS := {
	"logica": {
		"keywords": PseudoLang.KEYWORDS,
		"commands": PseudoLang.COMMANDS,
		"line_comment": PseudoLang.COMMENT,
		"block_comment": [],
		"strings": [["\"", "\"", false, true]],
		"prefixes": "",
	},
	"python": {
		"keywords": ["False", "None", "True", "and", "as", "assert", "break", "class", "continue",
			"def", "del", "elif", "else", "except", "finally", "for", "from", "global", "if",
			"import", "in", "is", "lambda", "nonlocal", "not", "or", "pass", "raise", "return",
			"try", "while", "with", "yield"],
		"commands": ["print", "input", "len", "range", "int", "str", "float", "list", "dict",
			"abs", "min", "max", "sum", "type"],
		"line_comment": "#",
		"block_comment": [],
		"strings": [["\"\"\"", "\"\"\"", true, true], ["'''", "'''", true, true],
			["\"", "\"", false, true], ["'", "'", false, true]],
		"prefixes": "fFrRbBuU",
	},
	"csharp": {
		"keywords": ["bool", "break", "case", "class", "const", "continue", "default", "do",
			"double", "else", "false", "float", "for", "foreach", "if", "in", "int", "new",
			"null", "private", "public", "return", "static", "string", "switch", "true", "using",
			"var", "void", "while"],
		"commands": ["Console", "WriteLine", "Write", "ReadLine"],
		"line_comment": "//",
		"block_comment": ["/*", "*/"],
		"strings": [["\"\"\"", "\"\"\"", true, false], ["@\"", "\"", true, false],
			["$\"", "\"", false, true], ["\"", "\"", false, true], ["'", "'", false, true]],
		"prefixes": "",
	},
	"kotlin": {
		"keywords": ["break", "class", "continue", "do", "else", "false", "for", "fun", "if",
			"in", "is", "null", "object", "return", "true", "val", "var", "when", "while"],
		"commands": ["println", "print", "readLine", "listOf", "mutableListOf"],
		"line_comment": "//",
		"block_comment": ["/*", "*/"],
		"strings": [["\"\"\"", "\"\"\"", true, false], ["\"", "\"", false, true],
			["'", "'", false, true]],
		"prefixes": "",
	},
}

const BRACKETS := "()[]{}"


static func knows(language: String) -> bool:
	return LANGS.has(language)


## Pedaços de [param code]: {"tokens": [{"kind", "text"}], "error": "" ou ERR_*,
## "error_line": linha (1..) onde o texto ou comentário sem fechar começou}.
## Linguagem desconhecida: um pedaço só, do tipo NAME.
static func tokenize(code: String, language: String) -> Dictionary:
	var out := {"tokens": [], "error": "", "error_line": 0}
	if not LANGS.has(language):
		if not code.is_empty():
			out["tokens"].append({"kind": NAME, "text": code})
		return out
	var lang: Dictionary = LANGS[language]
	var keywords: Array = lang["keywords"]
	var commands: Array = lang["commands"]
	var line_comment: String = lang["line_comment"]
	var block: Array = lang["block_comment"]
	var n := code.length()
	var i := 0
	while i < n:
		var ch := code[i]
		# espaço e quebra de linha
		if ch == " " or ch == "\n" or ch == "\t" or ch == "\r":
			var j := i
			while j < n and code[j] in [" ", "\n", "\t", "\r"]:
				j += 1
			_add(out, SPACE, code.substr(i, j - i))
			i = j
			continue
		# comentário de linha
		if not line_comment.is_empty() and code.substr(i, line_comment.length()) == line_comment:
			var j := code.find("\n", i)
			if j < 0:
				j = n
			_add(out, COMMENT, code.substr(i, j - i))
			i = j
			continue
		# comentário de bloco
		if not block.is_empty() and code.substr(i, block[0].length()) == block[0]:
			var j := code.find(block[1], i + block[0].length())
			if j < 0:
				_fail(out, ERR_COMMENT, code, i)
				_add(out, COMMENT, code.substr(i))
				return out
			j += block[1].length()
			_add(out, COMMENT, code.substr(i, j - i))
			i = j
			continue
		# texto entre aspas (com prefixo opcional, como f"..." no Python)
		var s := _string_at(code, i, lang)
		if s.size() > 0:
			var end := _string_end(code, i + s[0], s[1])
			if end < 0:
				_fail(out, ERR_STRING, code, i)
				# o pedaço vai até o fim da linha (ou do código, se for de várias linhas)
				var stop := n if s[1][2] else code.find("\n", i)
				if stop < 0:
					stop = n
				_add(out, STRING, code.substr(i, stop - i))
				i = stop
				continue
			_add(out, STRING, code.substr(i, end - i))
			i = end
			continue
		# número
		if _is_digit(ch):
			var j := i + 1
			while j < n and (_is_word(code[j]) or (code[j] == "." and j + 1 < n and _is_digit(code[j + 1]))):
				j += 1
			_add(out, NUMBER, code.substr(i, j - i))
			i = j
			continue
		# palavra
		if _is_word(ch):
			var j := i + 1
			while j < n and _is_word(code[j]):
				j += 1
			var word := code.substr(i, j - i)
			var kind := NAME
			if word in keywords:
				kind = KEYWORD
			elif word in commands or _next_non_space(code, j) == "(":
				kind = COMMAND
			_add(out, kind, word)
			i = j
			continue
		# pontuação e operadores: um caractere por pedaço
		_add(out, PUNCT, ch)
		i += 1
	return out


## Confere (, [ e { fora de texto e comentário. Devolve "" ou a mensagem.
static func check_balance(tokens: Array) -> String:
	var pairs := {")": "(", "]": "[", "}": "{"}
	var stack := []
	for t: Dictionary in tokens:
		if t["kind"] != PUNCT:
			continue
		var ch: String = t["text"]
		if ch in ["(", "[", "{"]:
			stack.append(ch)
		elif pairs.has(ch):
			if stack.is_empty() or stack.pop_back() != pairs[ch]:
				return "'%s' sem par" % [ch]
	if not stack.is_empty():
		return "'%s' aberto e não fechado" % [stack.back()]  # texto técnico
	return ""


## Os pedaços entre os caracteres [param from] e [param to] do código (cortando
## os pedaços das pontas). Usado pelas lacunas: a linha é lida inteira e depois
## dividida em volta de cada lacuna.
static func slice(tokens: Array, from: int, to: int) -> Array:
	var out := []
	var pos := 0
	for t: Dictionary in tokens:
		var text: String = t["text"]
		var a := maxi(from, pos)
		var b := mini(to, pos + text.length())
		if a < b:
			out.append({"kind": t["kind"], "text": text.substr(a - pos, b - a)})
		pos += text.length()
		if pos >= to:
			break
	return out


static func _add(out: Dictionary, kind: String, text: String) -> void:
	if not text.is_empty():
		out["tokens"].append({"kind": kind, "text": text})


static func _fail(out: Dictionary, err: String, code: String, at: int) -> void:
	if out["error"].is_empty():
		out["error"] = err
		out["error_line"] = code.substr(0, at).count("\n") + 1


## [tamanho do prefixo + abertura, regra] se um texto começa em [param i]; [] se não.
static func _string_at(code: String, i: int, lang: Dictionary) -> Array:
	var start := i
	var prefixes: String = lang["prefixes"]
	# prefixo de até 2 letras (f, r, rb...) colado nas aspas, no começo de uma palavra
	if not prefixes.is_empty() and (i == 0 or not _is_word(code[i - 1])):
		var k := i
		while k < code.length() and k - i < 2 and code[k] in prefixes:
			k += 1
		if k > i and k < code.length() and (code[k] == "\"" or code[k] == "'"):
			start = k
	for rule: Array in lang["strings"]:
		var open: String = rule[0]
		if code.substr(start, open.length()) == open:
			return [start - i + open.length(), rule]
	return []


## Posição logo depois de fechar o texto, ou -1 se não fecha.
static func _string_end(code: String, i: int, rule: Array) -> int:
	var close: String = rule[1]
	var multiline: bool = rule[2]
	var escapes: bool = rule[3]
	var n := code.length()
	while i < n:
		var ch := code[i]
		if ch == "\n" and not multiline:
			return -1
		if escapes and ch == "\\":
			if not multiline and i + 1 < n and code[i + 1] == "\n":
				return -1  # a barra não leva o texto para a linha seguinte (M5C-01)
			i += 2
			continue
		if code.substr(i, close.length()) == close:
			# @"..." do C#: "" é uma aspa dentro do texto
			if not escapes and close == "\"" and code.substr(i, 2) == "\"\"" and rule[0] == "@\"":
				i += 2
				continue
			return i + close.length()
		i += 1
	return -1


static func _next_non_space(code: String, i: int) -> String:
	while i < code.length() and code[i] == " ":
		i += 1
	return code[i] if i < code.length() else ""


static func _is_digit(ch: String) -> bool:
	return ch >= "0" and ch <= "9"


## Letra (com acento), dígito ou sublinhado.
static func _is_word(ch: String) -> bool:
	return ch == "_" or _is_digit(ch) or ch.to_upper() != ch.to_lower()
