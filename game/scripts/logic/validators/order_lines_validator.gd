class_name OrderLinesValidator
extends RefCounted
## Valida order_lines: {"order": ["<id da linha>", ...]}, todas as linhas uma vez.
## Aceita answer.order ou qualquer ordem de answer.alternatives.
## Nunca lança erro: resposta ou desafio malformado é "errado".


static func is_correct(challenge: Dictionary, answer: Variant) -> bool:
	if not answer is Dictionary or answer.size() != 1 or not answer.get("order") is Array:
		return false
	var expected = challenge.get("answer")
	if not expected is Dictionary or not expected.get("order") is Array:
		return false
	var given: Array = answer["order"]
	if not is_permutation(challenge, given):
		return false
	if given == expected["order"]:
		return true
	var alternatives = expected.get("alternatives", [])
	if not alternatives is Array:
		return false
	for alt in alternatives:
		if alt is Array and alt == given:
			return true
	return false


## [param order] usa cada linha do desafio exatamente uma vez.
static func is_permutation(challenge: Dictionary, order: Array) -> bool:
	var ids := line_ids(challenge)
	if ids.is_empty() or order.size() != ids.size():
		return false
	var seen := {}
	for id in order:
		if not id is String or not id in ids or seen.has(id):
			return false
		seen[id] = true
	return true


static func line_ids(challenge: Dictionary) -> Array:
	return ValidatorUtil.ids(challenge.get("lines"))
