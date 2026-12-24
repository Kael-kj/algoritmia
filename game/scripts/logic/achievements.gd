class_name Achievements
## Regras puras das conquistas e do diário (Módulo 10b). O estado vem das flags
## do save: Selos (seal.*), desafios feitos (done.*), duelos vencidos
## (duel.won.*) e as próprias conquistas e entradas já ganhas (ach.*, journal.*).

const ACH_PREFIX := "ach."
const JOURNAL_PREFIX := "journal."


static func ach_flag(id: String) -> String:
	return ACH_PREFIX + id


static func journal_flag(id: String) -> String:
	return JOURNAL_PREFIX + id


## Estado para as regras: {"flags": {flag: true}, "level", "seals", "challenges", "duels"}.
static func state(flags: Array, level: int) -> Dictionary:
	var s := {"flags": {}, "level": level, "seals": 0, "challenges": 0, "duels": 0}
	for f in flags:
		var flag := str(f)
		s["flags"][flag] = true
		if flag.begins_with(DuelData.SEAL_PREFIX):
			s["seals"] += 1
		elif flag.begins_with(DialogueRunner.DONE_PREFIX):
			s["challenges"] += 1
		elif flag.begins_with(DuelData.WON_PREFIX):
			s["duels"] += 1
	return s


## A condição [param when] de uma conquista vale no estado [param s]?
static func met(when: Dictionary, s: Dictionary) -> bool:
	if when.has("flag"):
		return s["flags"].has(str(when["flag"]))
	for k in ["seals", "level", "challenges", "duels"]:
		if when.has(k):
			return int(s[k]) >= int(when[k])
	return false


## A condição "if" de uma entrada do diário vale?
static func journal_open(cond: Dictionary, s: Dictionary) -> bool:
	if cond.has("flag"):
		return s["flags"].has(str(cond["flag"]))
	if cond.has("done"):
		return s["flags"].has(DialogueRunner.DONE_PREFIX + str(cond["done"]))
	return false


## Conquistas de [param list] que valem agora e ainda não foram ganhas.
static func newly_earned(list: Array, s: Dictionary) -> Array:
	return list.filter(func(a): return not s["flags"].has(ach_flag(a["id"])) and met(a["when"], s))


## Entradas do diário de [param list] que valem agora e ainda não foram liberadas.
static func newly_unlocked(list: Array, s: Dictionary) -> Array:
	return list.filter(func(e): return not s["flags"].has(journal_flag(e["id"])) and journal_open(e["if"], s))
