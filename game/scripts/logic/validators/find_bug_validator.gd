class_name FindBugValidator
extends RefCounted
## Valida find_bug: {"line": "<id>"} ou, quando o desafio tem `fixes`,
## {"line": "<id>", "fix": "<id>"} (as duas precisam estar certas).
## Nunca lança erro: resposta ou desafio malformado é "errado".


static func is_correct(challenge: Dictionary, answer: Variant) -> bool:
	if not answer is Dictionary:
		return false
	var keys := ["line", "fix"] if has_fixes(challenge) else ["line"]
	if answer.size() != keys.size():
		return false
	for k in keys:
		if not answer.get(k) is String:
			return false
	if not check_line(challenge, answer["line"]):
		return false
	if not has_fixes(challenge):
		return true
	var expected: Dictionary = challenge["answer"]
	return expected.get("fix") is String and answer["fix"] == expected["fix"] \
		and answer["fix"] in fix_ids(challenge)


## 1º passo: a linha tocada é a do erro?
static func check_line(challenge: Dictionary, line: Variant) -> bool:
	var expected = challenge.get("answer")
	if not line is String or not expected is Dictionary or not expected.get("line") is String:
		return false
	return line == expected["line"] and line in line_ids(challenge)


## O desafio pede também o conserto.
static func has_fixes(challenge: Dictionary) -> bool:
	return challenge.get("fixes") is Array and not fix_ids(challenge).is_empty()


static func line_ids(challenge: Dictionary) -> Array:
	return ValidatorUtil.ids(challenge.get("lines"))


static func fix_ids(challenge: Dictionary) -> Array:
	return ValidatorUtil.ids(challenge.get("fixes"))
