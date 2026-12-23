class_name FillBlanksValidator
extends RefCounted
## Valida fill_blanks: {"blanks": ["<id do token>", ...]}, uma ficha por lacuna,
## na ordem do código. A mesma ficha pode aparecer em mais de uma lacuna.
## Nunca lança erro: resposta ou desafio malformado é "errado".


static func is_correct(challenge: Dictionary, answer: Variant) -> bool:
	if not answer is Dictionary or answer.size() != 1 or not answer.get("blanks") is Array:
		return false
	var expected = challenge.get("answer")
	if not expected is Dictionary or not expected.get("blanks") is Array:
		return false
	var given: Array = answer["blanks"]
	var want: Array = expected["blanks"]
	if want.is_empty() or given.size() != want.size():
		return false
	var ids := token_ids(challenge)
	for i in given.size():
		if not given[i] is String or not want[i] is String or not given[i] in ids or given[i] != want[i]:
			return false
	return true


## Ids das fichas do desafio (vazio se o campo estiver malformado).
static func token_ids(challenge: Dictionary) -> Array:
	return ValidatorUtil.ids(challenge.get("tokens"))


## Quantas lacunas o código tem.
static func blank_count(challenge: Dictionary) -> int:
	var code = challenge.get("code")
	return code.count(ContentLinter.BLANK) if code is String else 0
