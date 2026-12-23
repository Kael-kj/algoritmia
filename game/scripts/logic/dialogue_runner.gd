class_name DialogueRunner
extends RefCounted
## Diálogos lidos de JSON (nenhum texto de fala fica no código). Formato:
## {
##   "speakers": {"gabriel": {"name": "Conselheiro Gabriel", "sprite": "mentor"}},
##   "dialogues": {
##     "gabriel_intro": {"variants": [
##       {"if": {"flag": "house_key"}, "lines": [{"who": "gabriel", "text": "..."}]},
##       {"lines": [{"who": "gabriel", "text": "..."}],
##        "actions": [{"set_flag": "house_key"}, {"open_door": "house"}]}
##     ]}
##   }
## }
## - Vale a primeira variante cuja condição for verdadeira: "flag" ligada /
##   "not_flag" desligada, "done" / "not_done" (desafio concluído ou não, por id).
##   A última variante não pode ter condição.
## - Ações: set_flag, clear_flag, open_door e start_challenge (id do desafio,
##   aberto pelo World quando a conversa termina).
## - Fala sem "who" é do narrador (sem nome nem retrato).
## Uso: parse()/load_file() → start(id, has_flag) → next() até {} → actions().

const ACTIONS := ["set_flag", "clear_flag", "open_door", "start_challenge"]
## Reservadas para módulos futuros: dão erro claro se usadas antes.
const RESERVED_ACTIONS := {}
## Condições e ações cujo valor é id de desafio (com pontos), não id simples.
const CHALLENGE_KEYS := ["done", "not_done", "start_challenge"]
const CHALLENGE_ID_PATTERN := "^[a-z0-9_]{1,32}(\\.[a-z0-9_]{1,32}){1,4}$"
## Prefixo da flag interna de desafio concluído (GameState.mark_done).
const DONE_PREFIX := "done."
## Cabe em 3 linhas da caixa de diálogo (medido: ~200 caracteres; margem de segurança).
const MAX_TEXT := 180

var error: String = ""
## id → {"name": String, "sprite": String}
var speakers: Dictionary = {}
## id → Array de variantes {"if": Dictionary, "lines": Array, "actions": Array}
var dialogues: Dictionary = {}

var _lines: Array = []
var _actions: Array = []
var _index: int = -1


static func load_file(path: String) -> DialogueRunner:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return _fail("arquivo de diálogo vazio ou inexistente: %s" % path)
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		return _fail("JSON inválido em %s" % path)
	var r := parse(parsed)
	if not r.error.is_empty():
		r.error = "%s: %s" % [path.get_file(), r.error]
	return r


static func parse(d: Dictionary) -> DialogueRunner:
	var r := DialogueRunner.new()
	var sp = d.get("speakers", {})
	if not sp is Dictionary:
		return _fail("'speakers' deve ser um objeto")
	for id in sp:
		var s = sp[id]
		if not MapData.is_valid_id(str(id)) or not s is Dictionary or str(s.get("name", "")).is_empty():
			return _fail("falante '%s' inválido (precisa de 'name')" % id)
		var sprite := str(s.get("sprite", ""))
		if not sprite.is_empty() and not MapData.is_valid_id(sprite):
			return _fail("falante '%s' com sprite inválido" % id)
		r.speakers[str(id)] = {"name": str(s["name"]), "sprite": sprite}

	var dl = d.get("dialogues")
	if not dl is Dictionary or dl.is_empty():
		return _fail("'dialogues' ausente")
	for id in dl:
		if not MapData.is_valid_id(str(id)):
			return _fail("id de diálogo inválido: '%s'" % id)
		var where := "diálogo '%s'" % id
		var entry = dl[id]
		var variants = entry.get("variants") if entry is Dictionary else null
		if not variants is Array or variants.is_empty():
			return _fail("%s sem 'variants'" % where)
		var parsed_variants := []
		for i in variants.size():
			var v = variants[i]
			var vwhere := "%s, variante %d" % [where, i]
			if not v is Dictionary:
				return _fail("%s não é um objeto" % vwhere)
			var cond = v.get("if", {})
			if not cond is Dictionary:
				return _fail("%s: 'if' deve ser um objeto" % vwhere)
			for key in cond:
				if not key in ["flag", "not_flag", "done", "not_done"] or not _valid_value(key, cond[key]):
					return _fail("%s: condição inválida '%s'" % [vwhere, key])
			if i == variants.size() - 1 and not cond.is_empty():
				return _fail("%s: a última variante não pode ter condição" % where)
			var lines = v.get("lines")
			if not lines is Array or lines.is_empty():
				return _fail("%s sem falas" % vwhere)
			var parsed_lines := []
			for line in lines:
				if not line is Dictionary:
					return _fail("%s: fala deve ser um objeto" % vwhere)
				var text := str(line.get("text", "")).strip_edges()
				if text.is_empty() or text.length() > MAX_TEXT:
					return _fail("%s: fala vazia ou com mais de %d caracteres" % [vwhere, MAX_TEXT])
				var who := str(line.get("who", ""))
				if not who.is_empty() and not r.speakers.has(who):
					return _fail("%s: falante desconhecido '%s'" % [vwhere, who])
				parsed_lines.append({"who": who, "text": text})
			var acts = v.get("actions", [])
			if not acts is Array:
				return _fail("%s: 'actions' deve ser uma lista" % vwhere)
			var parsed_actions := []
			for a in acts:
				if not a is Dictionary or a.size() != 1:
					return _fail("%s: ação deve ter uma única chave" % vwhere)
				var kind: String = str(a.keys()[0])
				if RESERVED_ACTIONS.has(kind):
					return _fail("%s: ação '%s' só existe a partir do %s" % [vwhere, kind, RESERVED_ACTIONS[kind]])
				if not kind in ACTIONS:
					return _fail("%s: ação desconhecida '%s'" % [vwhere, kind])
				if not _valid_value(kind, a[kind]):
					return _fail("%s: valor inválido na ação '%s'" % [vwhere, kind])
				parsed_actions.append({kind: str(a[kind])})
			parsed_variants.append({"if": cond, "lines": parsed_lines, "actions": parsed_actions})
		r.dialogues[str(id)] = parsed_variants
	return r


func has_dialogue(id: String) -> bool:
	return dialogues.has(id)


## Começa o diálogo [param id]. [param has_flag] recebe o nome da flag e devolve
## bool (ex.: GameState.has_flag). Devolve false e preenche [member error] se o
## id não existir.
func start(id: String, has_flag: Callable) -> bool:
	_lines = []
	_actions = []
	_index = -1
	if not dialogues.has(id):
		error = "diálogo inexistente: '%s'" % id
		return false
	for v in dialogues[id]:
		if _matches(v["if"], has_flag):
			_lines = v["lines"]
			_actions = v["actions"]
			return true
	return false  # inalcançável: a última variante não tem condição


## Próxima fala: {"who", "name", "sprite", "text"}; {} quando acabou.
func next() -> Dictionary:
	if _index >= _lines.size():
		return {}
	_index += 1
	if _index >= _lines.size():
		return {}
	var line: Dictionary = _lines[_index]
	var speaker: Dictionary = speakers.get(line["who"], {"name": "", "sprite": ""})
	return {"who": line["who"], "name": speaker["name"], "sprite": speaker["sprite"], "text": line["text"]}


func is_finished() -> bool:
	return _index >= _lines.size()


## Ações da variante escolhida (para executar no fim do diálogo).
func actions() -> Array:
	return _actions.duplicate(true)


static func _matches(cond: Dictionary, has_flag: Callable) -> bool:
	if cond.has("flag") and not has_flag.call(cond["flag"]):
		return false
	if cond.has("not_flag") and has_flag.call(cond["not_flag"]):
		return false
	if cond.has("done") and not has_flag.call(DONE_PREFIX + cond["done"]):
		return false
	if cond.has("not_done") and has_flag.call(DONE_PREFIX + cond["not_done"]):
		return false
	return true


static var _challenge_re: RegEx


## Valor de condição/ação: id simples, ou id de desafio para done/not_done/start_challenge.
static func _valid_value(key: String, value: Variant) -> bool:
	if not value is String:
		return false
	if key in CHALLENGE_KEYS:
		if _challenge_re == null:
			_challenge_re = RegEx.create_from_string(CHALLENGE_ID_PATTERN)
		return value.length() <= 80 and _challenge_re.search(value) != null
	return MapData.is_valid_id(value)


static func _fail(message: String) -> DialogueRunner:
	var r := DialogueRunner.new()
	r.error = message
	return r
