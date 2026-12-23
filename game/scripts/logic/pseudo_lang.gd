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
	return str(b.get("do", ""))


## Linha que fecha o corpo do repita.
static func end_text() -> String:
	return "fim"
# texto técnico: fim
