class_name JourneyData
## Conteúdo do menu da jornada (Módulo 10b): os 8 Selos (journey.json), as
## conquistas (achievements.json) e o diário de conceitos (journal.json).
## Puro: o ContentDB carrega (só o formato) e o ContentLinter confere também as
## referências (desafio do diário que existe, exemplo que passa no realce).

const SEAL_COUNT := 8
const ID_PATTERN := "^[a-z0-9_]{1,24}$"
const MAX_SEAL_NAME := 20
const MAX_CONCEPT := 18
const MAX_ACH_NAME := 32
const MAX_ACH_DESC := 80
const MAX_TITLE := 28
const MAX_JOURNAL_TEXT := 240
const MAX_EXAMPLE_LINES := 8
const MAX_COUNT := 999
## Condições de uma conquista (uma só por conquista).
const WHEN := ["flag", "seals", "level", "challenges", "duels"]
## Condições para liberar uma entrada do diário (uma só).
const JOURNAL_IF := ["flag", "done"]
const SEAL_FIELDS := ["n", "name", "concept"]
const ACH_FIELDS := ["id", "name", "description", "when"]
const JOURNAL_FIELDS := ["id", "title", "text", "example", "if"]

static var _id_re: RegEx


static func is_valid_id(id: Variant) -> bool:
	if not id is String:
		return false
	if _id_re == null:
		_id_re = RegEx.create_from_string(ID_PATTERN)
	return _id_re.search(id) != null


# texto técnico: início (mensagens do verificador, para quem escreve o conteúdo)
## Lê os três arquivos. Devolve {"seals", "achievements", "journal", "errors"};
## só os itens válidos entram nas listas. [param challenge_exists] (id → bool)
## confere o "done" do diário; sem ele, só o formato.
static func parse(journey: Variant, achievements: Variant, journal: Variant,
		challenge_exists: Callable = Callable()) -> Dictionary:
	var out := {"seals": [], "achievements": [], "journal": [], "errors": []}
	_parse_seals(journey, out)
	_parse_achievements(achievements, out)
	_parse_journal(journal, out, challenge_exists)
	return out


static func _err(out: Dictionary, where: String, message: String) -> void:
	out["errors"].append({"where": where, "message": message})


static func _text_error(v: Variant, max_len: int, field: String) -> String:
	if not v is String or v.strip_edges().is_empty():
		return "'%s' precisa de texto" % [field]
	if v.length() > max_len:
		return "'%s' com mais de %d caracteres" % [field, max_len]
	return ""


static func _unknown(d: Dictionary, allowed: Array) -> String:
	for k in d:
		if not k in allowed:
			return "campo desconhecido '%s'" % [k]
	return ""


static func _parse_seals(d: Variant, out: Dictionary) -> void:
	var where := "journey.json"
	if not d is Dictionary or not d.get("seals") is Array:
		_err(out, where, "precisa de {\"seals\": [...]}")
		return
	var list: Array = d["seals"]
	if list.size() != SEAL_COUNT:
		_err(out, where, "precisa de exatamente %d Selos (tem %d)" % [SEAL_COUNT, list.size()])
	for i in list.size():
		var s = list[i]
		var why := ""
		if not s is Dictionary:
			why = "Selo não é um objeto"
		else:
			why = _unknown(s, SEAL_FIELDS)
			if why.is_empty() and (not ContentLinter.is_int(s.get("n")) or int(s["n"]) != i + 1):
				why = "o %dº Selo precisa de \"n\": %d (em ordem)" % [i + 1, i + 1]
			if why.is_empty():
				why = _text_error(s.get("name"), MAX_SEAL_NAME, "name")
			if why.is_empty():
				why = _text_error(s.get("concept"), MAX_CONCEPT, "concept")
		if not why.is_empty():
			_err(out, where, "Selo %d: %s" % [i + 1, why])
			continue
		out["seals"].append({"n": i + 1, "name": s["name"], "concept": s["concept"]})


static func _parse_achievements(d: Variant, out: Dictionary) -> void:
	var where := "achievements.json"
	if not d is Dictionary or not d.get("achievements") is Array:
		_err(out, where, "precisa de {\"achievements\": [...]}")
		return
	var seen := {}
	for a in d["achievements"]:
		var id: String = str(a.get("id", "")) if a is Dictionary else ""
		var why := ""
		if not a is Dictionary:
			why = "conquista não é um objeto"
		else:
			why = _unknown(a, ACH_FIELDS)
			if why.is_empty() and not is_valid_id(a.get("id")):
				why = "id inválido"
			if why.is_empty() and seen.has(id):
				why = "id repetido"
			if why.is_empty():
				why = _text_error(a.get("name"), MAX_ACH_NAME, "name")
			if why.is_empty():
				why = _text_error(a.get("description"), MAX_ACH_DESC, "description")
			if why.is_empty():
				why = _when_error(a.get("when"))
		if not why.is_empty():
			_err(out, where, "%s: %s" % [id, why])
			continue
		seen[id] = true
		out["achievements"].append(a.duplicate(true))


## Erro de uma condição de conquista ("" se valer).
static func _when_error(w: Variant) -> String:
	if not w is Dictionary or w.size() != 1:
		return "'when' precisa de uma condição só: %s" % [", ".join(WHEN)]
	var k: String = w.keys()[0]
	if not k in WHEN:
		return "condição desconhecida '%s'" % [k]
	var v = w[k]
	if k == "flag":
		return "" if SaveData.is_valid_flag(v) else "flag inválida: %s" % [v]
	if not ContentLinter.is_int(v):
		return "'%s' precisa de um número inteiro" % [k]
	var lo := 2 if k == "level" else 1
	var hi := {"seals": SEAL_COUNT, "level": Progression.max_level()}.get(k, MAX_COUNT) as int
	if int(v) < lo or int(v) > hi:
		return "'%s' precisa ficar entre %d e %d" % [k, lo, hi]
	return ""


static func _parse_journal(d: Variant, out: Dictionary, challenge_exists: Callable) -> void:
	var where := "journal.json"
	if not d is Dictionary or not d.get("entries") is Array:
		_err(out, where, "precisa de {\"entries\": [...]}")
		return
	var seen := {}
	for e in d["entries"]:
		var id: String = str(e.get("id", "")) if e is Dictionary else ""
		var why := ""
		if not e is Dictionary:
			why = "entrada não é um objeto"
		else:
			why = _unknown(e, JOURNAL_FIELDS)
			if why.is_empty() and not is_valid_id(e.get("id")):
				why = "id inválido"
			if why.is_empty() and seen.has(id):
				why = "id repetido"
			if why.is_empty():
				why = _text_error(e.get("title"), MAX_TITLE, "title")
			if why.is_empty():
				why = _text_error(e.get("text"), MAX_JOURNAL_TEXT, "text")
			if why.is_empty():
				why = _text_error(e.get("example"), 9999, "example")
			if why.is_empty() and str(e["example"]).split("\n").size() > MAX_EXAMPLE_LINES:
				why = "exemplo com mais de %d linhas" % [MAX_EXAMPLE_LINES]
			if why.is_empty():
				why = _journal_if_error(e.get("if"), challenge_exists)
		if not why.is_empty():
			_err(out, where, "%s: %s" % [id, why])
			continue
		seen[id] = true
		out["journal"].append(e.duplicate(true))


static func _journal_if_error(c: Variant, challenge_exists: Callable) -> String:
	if not c is Dictionary or c.size() != 1 or not c.keys()[0] in JOURNAL_IF:
		return "'if' precisa de uma condição só: flag ou done"
	var v = c.values()[0]
	if c.has("flag"):
		return "" if SaveData.is_valid_flag(v) else "flag inválida: %s" % [v]
	if not v is String or v.is_empty():
		return "'done' precisa do id de um desafio"
	if challenge_exists.is_valid() and not challenge_exists.call(v):
		return "desafio '%s' não existe" % [v]
	return ""
# texto técnico: fim
