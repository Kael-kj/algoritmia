class_name SyntaxTheme
## Cores do realce de sintaxe (Módulo 5c). A cor é só reforço: nada no desafio
## depende dela (daltonismo, RNF-12). Toda cor tem contraste AA (≥ 4,5:1) contra
## todo fundo em que o código aparece (test_syntax_theme).

## Linguagens com cor no jogo. C# e Kotlin só nos testes do tokenizador (FUT).
const ACTIVE := ["logica", "python"]

## Cor do texto comum (nomes, operadores, espaço): a do código antes do 5c.
const DEFAULT := Color("e6e1d6")

const COLORS := {
	SyntaxTokenizer.KEYWORD: Color("f2a65a"),
	SyntaxTokenizer.COMMAND: Color("7ac7ff"),
	SyntaxTokenizer.STRING: Color("a8d977"),
	SyntaxTokenizer.NUMBER: Color("d7a6ff"),
	SyntaxTokenizer.COMMENT: Color("aaa3b8"),
}

## Contraste mínimo do WCAG 2.1 AA para texto comum.
const MIN_CONTRAST := 4.5


static func is_active(language: String) -> bool:
	return language in ACTIVE


static func color_of(kind: String) -> Color:
	return COLORS.get(kind, DEFAULT)


## Pedaços de [param code] para colorir, ou [] se a linguagem não tem cor.
static func tokens_for(code: String, language: String) -> Array:
	if not is_active(language):
		return []
	return SyntaxTokenizer.tokenize(code, language)["tokens"]


## BBCode do RichTextLabel. "[" do código vira [lb], para nunca virar marcação
## (listas do Python, a lacuna [__]).
static func to_bbcode(tokens: Array) -> String:
	var out := ""
	for t: Dictionary in tokens:
		var text: String = t["text"].replace("[", "[lb]")
		var color := color_of(t["kind"])
		if color == DEFAULT:
			out += text
		else:
			out += "[color=#%s]%s[/color]" % [color.to_html(false), text]
	return out


## Razão de contraste do WCAG entre duas cores opacas (1 a 21).
static func contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _luminance(c: Color) -> float:
	var ch := func(v: float) -> float:
		return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * ch.call(c.r) + 0.7152 * ch.call(c.g) + 0.0722 * ch.call(c.b)
