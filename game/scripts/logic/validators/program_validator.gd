class_name ProgramValidator
extends RefCounted
## Montar o programa (Módulo 8a, RF-25) e 8b: a resposta {"program": [...]} está
## certa se o programa é válido, usa só blocos da paleta, respeita max_blocks e
## cumpre o objetivo em TODOS os cenários. Qualquer solução que funciona vale.


static func is_correct(challenge: Dictionary, answer: Variant) -> bool:
	return result(challenge, answer)["reason"] == ProgramSim.OK


## Resultado do simulador para a resposta (a tela mostra o motivo do erro).
## Motivos além dos do ProgramSim: "too_many_blocks" e "too_big" (M8B-03).
static func result(challenge: Dictionary, answer: Variant) -> Dictionary:
	if not answer is Dictionary:
		return {"reason": ProgramSim.INVALID, "steps": []}
	var program = answer.get("program")
	var allowed: Array = _list(challenge.get("blocks"))
	var sensors: Array = _list(challenge.get("sensors"))
	var variables: Array = _list(challenge.get("variables"))
	if not ProgramSim.check_program(program, allowed, sensors, variables).is_empty():
		return {"reason": "too_big" if ProgramSim.too_big(program) else ProgramSim.INVALID, "steps": []}
	var limit = challenge.get("max_blocks", 0)
	if (limit is int or limit is float) and limit > 0 and ProgramSim.count_blocks(program) > limit:
		return {"reason": "too_many_blocks", "steps": []}
	var scenarios = challenge.get("scenarios")
	if not scenarios is Array or scenarios.is_empty():
		return {"reason": ProgramSim.INVALID, "steps": []}
	return ProgramSim.run_all(program, scenarios, variables)


static func _list(v: Variant) -> Array:
	return v if v is Array else []
