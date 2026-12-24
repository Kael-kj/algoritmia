class_name ProgramValidator
extends RefCounted
## Montar o programa (Módulos 8a a 8c, RF-25): a resposta {"program": [...]} está
## certa se o programa é válido, usa só blocos da paleta, respeita max_blocks e
## cumpre o objetivo em TODOS os cenários. Qualquer solução que funciona vale.


static func is_correct(challenge: Dictionary, answer: Variant) -> bool:
	return result(challenge, answer)["reason"] == ProgramSim.OK


## Resultado do simulador para a resposta (a tela mostra o motivo do erro).
## Motivos além dos do ProgramSim: "too_many_blocks", "too_big" (M8B-03) e
## "call_in_def" (8c: um procedimento chamando outro) e "for_in_def" (M8C-03).
static func result(challenge: Dictionary, answer: Variant) -> Dictionary:
	if not answer is Dictionary:
		return {"reason": ProgramSim.INVALID, "steps": []}
	var program = answer.get("program")
	var allowed: Array = _list(challenge.get("blocks"))
	var sensors: Array = _list(challenge.get("sensors"))
	var variables: Array = _list(challenge.get("variables"))
	var why := ProgramSim.check_program(program, allowed, sensors, variables, opts(challenge))
	if not why.is_empty():
		var reason := ProgramSim.INVALID
		if ProgramSim.too_big(program):
			reason = "too_big"
		elif why == ProgramSim.CALL_IN_DEF:
			reason = "call_in_def"
		elif why == ProgramSim.FOR_IN_DEF:
			reason = "for_in_def"
		return {"reason": reason, "steps": []}
	var limit = challenge.get("max_blocks", 0)
	if (limit is int or limit is float) and limit > 0 and ProgramSim.count_blocks(program) > limit:
		return {"reason": "too_many_blocks", "steps": []}
	var scenarios = challenge.get("scenarios")
	if not scenarios is Array or scenarios.is_empty():
		return {"reason": ProgramSim.INVALID, "steps": []}
	return ProgramSim.run_all(program, scenarios, variables, item_name(challenge))


## Opções do check_program tiradas do desafio (8c).
static func opts(challenge: Dictionary) -> Dictionary:
	return {"procedures": _list(challenge.get("procedures")), "item": item_name(challenge)}


static func item_name(challenge: Dictionary) -> String:
	var v = challenge.get("item_name", "")
	return v if v is String else ""


static func _list(v: Variant) -> Array:
	return v if v is Array else []
