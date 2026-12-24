extends Node
## Desafios em jogo: diz se um desafio pode abrir, valida respostas (localmente,
## RF-28) e registra a conclusão. O mundo ouve [signal challenge_completed] e salva o
## jogo na hora, com a tela de desafio ainda aberta (Módulo 7; M8B-02).

## Desafio concluído pela primeira vez, com a resposta certa dada.
signal challenge_completed(id: String, answer: Dictionary)

## Tipos que já têm widget na tela de desafio.
const SUPPORTED := {
	"multiple_choice": "choice",
	"predict_output": "choice",
	"fill_blanks": "fill_blanks",
	"order_lines": "order_lines",
	"find_bug": "find_bug",
	"build_program": "program",
}


## O desafio existe, é válido e o seu tipo já tem tela.
func can_open(id: String) -> bool:
	return SUPPORTED.has(ContentDB.get_challenge(id).get("type", ""))


## Nome do widget do desafio ("" se não houver).
func widget_of(id: String) -> String:
	return SUPPORTED.get(ContentDB.get_challenge(id).get("type", ""), "")


## A resposta está certa? Desafio inexistente ou tipo sem validador: false.
func validate(id: String, answer: Variant) -> bool:
	var c := ContentDB.get_challenge(id)
	if not SUPPORTED.has(c.get("type", "")):
		return false
	return AnswerValidator.is_correct(c, answer)


## Etapa intermediária: achar o bug com conserto confere a linha antes do conserto.
func check_step(id: String, partial: Variant) -> bool:
	var c := ContentDB.get_challenge(id)
	if c.get("type", "") != "find_bug" or not partial is Dictionary:
		return false
	return FindBugValidator.check_line(c, partial.get("line"))


## Registra a conclusão (só com resposta certa). Na primeira vez marca o
## GameState e emite [signal challenge_completed]; devolve se a resposta valeu.
func complete(id: String, answer: Dictionary) -> bool:
	if not validate(id, answer):
		push_error("ChallengeService: resposta não confere para '%s'" % [id])
		return false
	if GameState.is_done(id):
		return true
	GameState.mark_done(id)
	# Experiência só na primeira vez (Módulo 9, RF-85): ninguém farma repetindo.
	GameState.add_xp(int(ContentDB.get_challenge(id).get("points", 0)))
	challenge_completed.emit(id, answer.duplicate(true))
	return true
