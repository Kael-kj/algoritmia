class_name PseudoLang
## Palavras do pseudocódigo pt-BR (Módulo 5c). Lista única: o realce de sintaxe
## usa hoje, e os Módulos 8a–8c (montar e rodar o programa) vão usar a mesma,
## para a cor e o simulador nunca divergirem.

## Estrutura do programa (cor de palavra-chave).
const KEYWORDS := [
	"se", "senão", "então", "repita", "vezes", "enquanto", "faça", "fim",
	"e", "ou", "não", "verdadeiro", "falso", "procedimento", "retorne",
	"para", "cada", "em",
]

## Comandos do herói que podem aparecer sem parênteses (cor de comando). Qualquer
## nome seguido de "(" também é comando.
const COMMANDS := ["andar", "virar", "pegar", "abrir", "falar", "mostrar"]

## Comentário até o fim da linha: o mesmo do Python, que vem depois da 1.0.
const COMMENT := "#"

## Lados do "virar" (Módulo 8a).
const LEFT := "esquerda"
const RIGHT := "direita"


# texto técnico: início (sintaxe do pseudocódigo: são palavras da linguagem, não frases da interface)
## Linha de pseudocódigo de um bloco do "montar o programa" (Módulo 8a).
static func block_text(b: Dictionary) -> String:
	match b.get("do", ""):
		"virar":
			return "virar à %s" % [b.get("to", RIGHT)]
		"repita":
			return "repita %d vezes" % [int(b.get("times", 2))]
		"se":
			return "se %s então" % [cond_text(b.get("cond", {}))]
		"enquanto":
			return "enquanto %s faça" % [cond_text(b.get("cond", {}))]
		"atribuir":
			var v: String = str(b.get("var", ""))
			if b.has("add"):
				return "%s ← %s %s 1" % [v, v, "+" if int(b["add"]) > 0 else "-"]
			return "%s ← %d" % [v, int(b.get("value", 0))]
	return str(b.get("do", ""))


## Texto de cada sensor do herói (Módulo 8b).
const SENSOR_TEXT := {
	"frente_livre": "frente livre",
	"ha_chave": "há chave aqui",
	"ha_moeda": "há moeda aqui",
	"na_bandeira": "na bandeira",
}


## Condição em pseudocódigo: "não na bandeira", "frente livre e moedas < 3".
static func cond_text(c: Variant) -> String:
	if not c is Dictionary:
		return "?"
	if c.has("and") and c["and"] is Array and c["and"].size() == 2:
		return "%s e %s" % [cond_text(c["and"][0]), cond_text(c["and"][1])]
	if c.has("or") and c["or"] is Array and c["or"].size() == 2:
		return "%s ou %s" % [cond_text(c["or"][0]), cond_text(c["or"][1])]
	if c.has("not"):
		return "não %s" % [cond_text(c["not"])]
	if c.has("sense"):
		return SENSOR_TEXT.get(c["sense"], "?")
	if c.has("var"):
		return "%s %s %d" % [c["var"], c.get("op", "="), int(c.get("value", 0))]
	return "?"


## Linha que fecha o corpo do repita, do se e do enquanto.
static func end_text() -> String:
	return "fim"


## Linha que separa o senão.
static func else_text() -> String:
	return "senão"
# texto técnico: fim
