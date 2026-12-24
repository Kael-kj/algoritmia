class_name PseudoLang
## Palavras do pseudocódigo pt-BR (Módulo 5c). Lista única: o realce de sintaxe
## usa hoje, e os Módulos 8a–8c (montar e rodar o programa) vão usar a mesma,
## para a cor e o simulador nunca divergirem.

## Estrutura do programa (cor de palavra-chave).
const KEYWORDS := [
	"se", "senão", "então", "repita", "vezes", "enquanto", "faça", "fim",
	"e", "ou", "não", "verdadeiro", "falso", "procedimento", "retorne",
	"para", "cada", "em", "definir",
]

## Comandos do herói que podem aparecer sem parênteses (cor de comando). Qualquer
## nome seguido de "(" também é comando.
const COMMANDS := ["andar", "virar", "pegar", "abrir", "falar", "mostrar", "entregar"]

## Comentário até o fim da linha: o mesmo do Python, que vem depois da 1.0.
const COMMENT := "#"

## Lados do "virar" (Módulo 8a).
const LEFT := "esquerda"
const RIGHT := "direita"


# texto técnico: início (sintaxe do pseudocódigo: são palavras da linguagem, não frases da interface)
## Linha de pseudocódigo de um bloco do "montar o programa" (Módulo 8a).
static func block_text(b: Dictionary, names: Dictionary = {}) -> String:
	match b.get("do", ""):
		"virar":
			return "virar à %s" % [b.get("to", RIGHT)]
		"repita":
			var t = b.get("times", 2)
			return "repita %s vezes" % [t if t is String else str(int(t))]
		"definir":
			return "definir %s" % [b.get("name", "")]
		"chamar":
			return str(b.get("name", ""))
		"para_cada":
			return "para cada %s em %s faça" % [names.get("item", ""), names.get("list", "")]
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


## Rótulo do botão de um bloco na paleta (pseudocódigo curto).
static func palette_text(b: Dictionary) -> String:
	match b.get("do", ""):
		"virar":
			return "virar ←" if b.get("to") == LEFT else "virar →"
		"atribuir":
			return "%s ←" % [b.get("var", "")]
		"chamar":
			return str(b.get("name", ""))
		"para_cada":
			return "para cada"
	return str(b.get("do", ""))


## Rótulos de todos os botões de bloco da paleta de um desafio (a tela mostra um por
## item; o verificador mede a largura com eles, 8c).
static func palette_labels(blocks: Array, procedures: Array = [], variables: Array = []) -> Array:
	var out := []
	for b in blocks:
		match b:
			"definir", "chamar":
				pass
			"virar":
				out.append_array([palette_text({"do": "virar", "to": LEFT}), palette_text({"do": "virar", "to": RIGHT})])
			"atribuir":
				if not variables.is_empty():
					out.append(palette_text({"do": "atribuir", "var": variables[0]}))
			_:
				out.append(palette_text({"do": b}))
	for p in procedures:
		out.append(palette_text({"do": "chamar", "name": p}))
	return out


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
