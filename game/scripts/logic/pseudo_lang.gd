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
