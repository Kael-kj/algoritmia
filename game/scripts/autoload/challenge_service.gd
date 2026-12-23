extends Node
## Desafios em jogo: diz se um desafio pode abrir, valida respostas (localmente,
## RF-28) e registra a conclusão. O outbox do Módulo 7 vai ouvir
## [signal challenge_completed] para guardar a resposta e enviá-la ao servidor.

## Desafio concluído pela primeira vez, com a resposta certa dada.
signal challenge_completed(id: String, answer: Dictionary)

## Tipos que já têm widget na tela de desafio (os outros entram no Módulo 5b/6).
const SUPPORTED := {
	"multiple_choice": "choice",
	"predict_output": "choice",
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
	match c.get("type", ""):
		"multiple_choice", "predict_output":
			return ChoiceValidator.is_correct(c, answer)
	return false


## Registra a conclusão (só com resposta certa). Na primeira vez marca o
## GameState e emite [signal challenge_completed]; devolve se a resposta valeu.
func complete(id: String, answer: Dictionary) -> bool:
	if not validate(id, answer):
		push_error("ChallengeService: resposta não confere para '%s'" % [id])
		return false
	if GameState.is_done(id):
		return true
	GameState.mark_done(id)
	challenge_completed.emit(id, answer.duplicate(true))
	return true
