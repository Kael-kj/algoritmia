class_name ChoiceValidator
extends RefCounted
## Valida respostas de multiple_choice e predict_output: {"option": "<id>"}.
## Nunca lança erro: resposta ou desafio malformado é simplesmente "errado".
## O servidor (Módulo 8b) faz a mesma conta; os vetores de tests/vectors/answers.json
## garantem que os dois concordam.


static func is_correct(challenge: Dictionary, answer: Variant) -> bool:
	if not answer is Dictionary or answer.size() != 1 or not answer.get("option") is String:
		return false
	var expected = challenge.get("answer")
	if not expected is Dictionary or not expected.get("option") is String:
		return false
	if answer["option"] != expected["option"]:
		return false
	return answer["option"] in option_ids(challenge)


## Ids das opções do desafio (vazio se o campo estiver malformado).
static func option_ids(challenge: Dictionary) -> Array:
	var out := []
	var options = challenge.get("options")
	if not options is Array:
		return out
	for o in options:
		if o is Dictionary and o.get("id") is String:
			out.append(o["id"])
	return out
