class_name CurriculumData
## Currículo (content/pt_BR/curriculum.json, Módulo 11, ADR-019). Formato:
## {"seals": [8 × {"seal": 1..8, "concepts": [ids; o primeiro é o principal],
##    "blocks": [blocos do montar o programa liberados], "conditions": ["var"|"and"|"or"],
##    "words": [palavras-chave do pseudocódigo liberadas], "max_size": 1..40}],
##  "journey_order": [{"challenge": id, "seal": 1..8}]}
## A ordem da jornada é a sequência em que o aluno encontra os desafios (terminais e
## duelos). Só ela passa pelas regras pedagógicas (check): pré-requisito, uma ideia
## nova por desafio, tamanho por Selo e queda de dificuldade.
## Puro: não lê arquivo nem ContentDB.

# texto técnico: início (mensagens do verificador de conteúdo)

const SEAL_COUNT := 8
const FIELDS := ["seals", "journey_order"]
const SEAL_FIELDS := ["seal", "concepts", "blocks", "conditions", "words", "max_size"]
const ORDER_FIELDS := ["challenge", "seal"]
const CONDITIONS := ["var", "and", "or"]
const MAX_SIZE := 40
## A dificuldade pode cair no máximo isto entre dois desafios seguidos.
const MAX_DROP := 1
## Palavras-chave sem Selo: o "fim" fecha todos os blocos. Toda outra palavra do
## PseudoLang precisa de um Selo (M11-01), para nenhuma escapar em silêncio.
const NEUTRAL_WORDS := ["fim"]


## Confere o formato. Devolve {"seals": [8 Selos] ou [], "order": [{"challenge", "seal"}],
## "errors": [{"where", "message"}]}.
static func parse(d: Variant) -> Dictionary:
	var out := {"seals": [], "order": [], "errors": []}
	var err := func(where: String, msg: String) -> void: out["errors"].append({"where": where, "message": msg})
	if not d is Dictionary:
		err.call("curriculum.json", "deve ser um objeto")
		return out
	for k in d:
		if not k in FIELDS:
			err.call("curriculum.json", "campo desconhecido: %s" % [k])
	var seals = d.get("seals")
	if not seals is Array or seals.size() != SEAL_COUNT:
		err.call("curriculum.json", "'seals' deve ter os %d Selos" % [SEAL_COUNT])
		return out
	var concepts := {}
	var blocks := {}
	var conds := {}
	var words := {}
	for i in seals.size():
		var s = seals[i]
		var where := "curriculum.json Selo %d" % [i + 1]
		var why := _seal_error(s, i + 1, concepts, blocks, conds, words)
		if not why.is_empty():
			err.call(where, why)
	for w in PseudoLang.KEYWORDS:
		if not words.has(w) and not w in NEUTRAL_WORDS:
			err.call("curriculum.json", "a palavra-chave '%s' não tem Selo" % [w])
	if not out["errors"].is_empty():
		return out
	out["seals"] = seals
	var order = d.get("journey_order", [])
	if not order is Array:
		err.call("curriculum.json", "'journey_order' deve ser uma lista")
		return out
	var seen := {}
	var last := 1
	for i in order.size():
		var o = order[i]
		var where := "curriculum.json journey_order #%d" % [i + 1]
		if not o is Dictionary:
			err.call(where, "item deve ser um objeto")
			continue
		var bad := false
		for k in o:
			if not k in ORDER_FIELDS:
				err.call(where, "campo desconhecido: %s" % [k])
				bad = true
		var id := str(o.get("challenge", ""))
		if id.is_empty():
			err.call(where, "falta 'challenge'")
			continue
		if seen.has(id):
			err.call(where, "%s aparece mais de uma vez" % [id])
			continue
		seen[id] = true
		var n = o.get("seal")
		if not ContentLinter.is_int(n) or int(n) < 1 or int(n) > SEAL_COUNT:
			err.call(where, "%s: 'seal' deve ser de 1 a %d" % [id, SEAL_COUNT])
			continue
		if int(n) < last:
			err.call(where, "%s: o Selo não pode voltar (%d depois de %d)" % [id, int(n), last])
			continue
		last = int(n)
		if not bad:
			out["order"].append({"challenge": id, "seal": int(n)})
	return out


## Selo (1..8) que apresenta cada conceito, bloco, condição e palavra.
static func seal_maps(seals: Array) -> Dictionary:
	var m := {"concepts": {}, "blocks": {}, "conditions": {}, "words": {}, "main": {}}
	for s in seals:
		var n := int(s["seal"])
		m["main"][n] = str(s["concepts"][0])
		for k in ["concepts", "blocks", "conditions", "words"]:
			for x in s.get(k, []):
				m[k][str(x)] = n
	return m


## Conceitos do desafio [param c]: os declarados mais os que saem do que ele usa
## (blocos da paleta, condições da solução e palavras-chave do código). Um bloco,
## condição ou palavra conta como o conceito principal do Selo que o libera.
static func concepts_of(c: Dictionary, maps: Dictionary) -> Array:
	var out := []
	for k in c.get("concepts", []):
		_add(out, str(k))
	var used := {"blocks": {}, "conditions": {}, "words": {}}
	if c.get("type") == "build_program":
		for b in c.get("blocks", []):
			used["blocks"][str(b)] = true
		_walk_program(c.get("solution", []), used)
	for code in code_texts(c):
		for t in SyntaxTokenizer.tokenize(code, "logica")["tokens"]:
			if t["kind"] == SyntaxTokenizer.KEYWORD:
				used["words"][str(t["text"])] = true
	for k in used:
		for x in used[k]:
			if maps[k].has(x):
				_add(out, maps["main"][maps[k][x]])
	return out


## Textos de código do desafio (para as palavras-chave): o código (no completar,
## com as fichas da resposta no lugar das lacunas; M11-01), as linhas, os consertos
## e a opção certa da escolha quando ela é código (tem comando e palavra-chave).
static func code_texts(c: Dictionary) -> Array:
	var out := []
	if c.get("code") is String:
		out.append(_filled(c) if c.get("type") == "fill_blanks" else c["code"])
	var right := _right_option(c)
	if not right.is_empty() and _looks_like_code(right):
		out.append(right)
	for key in ["lines", "fixes"]:
		if c.get(key) is Array:
			for l in c[key]:
				if l is Dictionary and l.get("text") is String:
					out.append(l["text"])
	return out


## Tamanho da solução: blocos no montar o programa, linhas de código nos outros.
static func size_of(c: Dictionary) -> int:
	if c.get("type") == "build_program":
		return ProgramSim.count_blocks(c.get("solution", []))
	if c.get("code") is String:
		return str(c["code"]).split("\n").size()
	if c.get("lines") is Array:
		return c["lines"].size()
	return 0


## Regras pedagógicas na ordem da jornada. [param challenges]: id → desafio;
## [param guardians]: id do duelo de guardião → {"seal": n, "challenges": [...]}.
## Devolve [{"where", "message"}].
static func check(parsed: Dictionary, challenges: Dictionary, guardians: Dictionary = {}) -> Array:
	var errors := []
	if parsed["seals"].is_empty():
		return errors
	var maps := seal_maps(parsed["seals"])
	var seen := {}
	var prev_diff := -1
	var prev_seal := 0
	var order_seal := {}
	for o in parsed["order"]:
		var id: String = o["challenge"]
		var where := "curriculum.json %s" % [id]
		var n: int = o["seal"]
		order_seal[id] = n
		if not challenges.has(id):
			errors.append({"where": where, "message": "desafio inexistente"})
			continue
		var c: Dictionary = challenges[id]
		if c.get("language") != "logica":
			errors.append({"where": where, "message": "na jornada da 1.0 só há desafios de lógica (%s)" % [c.get("language")]})
			continue
		var concepts := concepts_of(c, maps)
		var fresh := []
		for k in concepts:
			if not maps["concepts"].has(k):
				errors.append({"where": where, "message": "conceito fora do currículo: %s" % [k]})
			elif maps["concepts"][k] > n:
				errors.append({"where": where, "message": "usa '%s', do Selo %d, antes de ser apresentado (desafio do Selo %d)" % [k, maps["concepts"][k], n]})
			if not seen.has(k):
				fresh.append(k)
		if fresh.size() > 1:
			errors.append({"where": where, "message": "mais de uma ideia nova: %s" % [", ".join(fresh)]})
		for k in concepts:
			seen[k] = true
		var size := size_of(c)
		var limit := int(parsed["seals"][n - 1]["max_size"])
		if size > limit:
			errors.append({"where": where, "message": "tamanho %d passa do limite do Selo %d (%d)" % [size, n, limit]})
		var diff := int(c.get("difficulty", 1))
		# Um Selo novo pode recomeçar fácil (M11-03): a queda só conta dentro do Selo.
		if prev_seal != n:
			prev_diff = -1
		prev_seal = n
		if prev_diff >= 0 and prev_diff - diff > MAX_DROP:
			errors.append({"where": where, "message": "a dificuldade cai de %d para %d (no máximo %d por vez)" % [prev_diff, diff, MAX_DROP]})
		prev_diff = diff
	for gid in guardians:
		var g: Dictionary = guardians[gid]
		for cid in g["challenges"]:
			if order_seal.has(str(cid)) and order_seal[str(cid)] > int(g["seal"]):
				errors.append({"where": "curriculum.json %s" % [cid], "message": "o guardião %s (Selo %d) usa um desafio do Selo %d" % [gid, int(g["seal"]), order_seal[str(cid)]]})
	return errors


static func _seal_error(s: Variant, n: int, concepts: Dictionary, blocks: Dictionary, conds: Dictionary, words: Dictionary) -> String:
	if not s is Dictionary:
		return "deve ser um objeto"
	for k in s:
		if not k in SEAL_FIELDS:
			return "campo desconhecido: %s" % [k]
	if not ContentLinter.is_int(s.get("seal")) or int(s["seal"]) != n:
		return "'seal' deve ser %d (em ordem)" % [n]
	var list = s.get("concepts")
	if not list is Array or list.is_empty():
		return "'concepts' deve ser uma lista não vazia"
	for k in list:
		if not MapData.is_valid_id(str(k)):
			return "conceito inválido: %s" % [k]
		if concepts.has(str(k)):
			return "conceito '%s' já é do Selo %d" % [k, concepts[str(k)]]
		concepts[str(k)] = n
	for spec in [["blocks", ProgramSim.BLOCKS, blocks], ["conditions", CONDITIONS, conds], ["words", PseudoLang.KEYWORDS, words]]:
		var v = s.get(spec[0], [])
		if not v is Array:
			return "'%s' deve ser uma lista" % [spec[0]]
		for x in v:
			if not x in spec[1]:
				return "'%s': %s não existe" % [spec[0], x]
			if spec[2].has(str(x)):
				return "'%s': %s já é do Selo %d" % [spec[0], x, spec[2][str(x)]]
			spec[2][str(x)] = n
	if not ContentLinter.is_int(s.get("max_size")) or int(s["max_size"]) < 1 or int(s["max_size"]) > MAX_SIZE:
		return "'max_size' deve ser de 1 a %d" % [MAX_SIZE]
	return ""


static func _walk_program(program: Variant, used: Dictionary) -> void:
	if not program is Array:
		return
	for b in program:
		if not b is Dictionary:
			continue
		used["blocks"][str(b.get("do", ""))] = true
		if b.has("cond"):
			_walk_cond(b["cond"], used)
		for k in ["body", "then", "else"]:
			_walk_program(b.get(k), used)


static func _walk_cond(c: Variant, used: Dictionary) -> void:
	if not c is Dictionary:
		return
	for k in ["and", "or"]:
		if c.has(k):
			used["conditions"][k] = true
			if c[k] is Array:
				for t in c[k]:
					_walk_cond(t, used)
	if c.has("not"):
		_walk_cond(c["not"], used)
	if c.has("var"):
		used["conditions"]["var"] = true



## Código do completar com as fichas da resposta nas lacunas (nunca as distratoras).
static func _filled(c: Dictionary) -> String:
	var text := {}
	if c.get("tokens") is Array:
		for t in c["tokens"]:
			if t is Dictionary:
				text[str(t.get("id", ""))] = str(t.get("text", ""))
	var blanks = c.get("answer", {}).get("blanks", []) if c.get("answer") is Dictionary else []
	var parts: PackedStringArray = str(c["code"]).split("[__]")
	var out := parts[0]
	for i in range(1, parts.size()):
		var id := str(blanks[i - 1]) if blanks is Array and i - 1 < blanks.size() else ""
		out += text.get(id, "") + parts[i]
	return out


static func _right_option(c: Dictionary) -> String:
	if not c.get("answer") is Dictionary or not c.get("options") is Array:
		return ""
	for o in c["options"]:
		if o is Dictionary and str(o.get("id", "")) == str(c["answer"].get("option", "")):
			return str(o.get("text", ""))
	return ""


## Opção que é código: o realce não dá erro e há comando e palavra-chave.
static func _looks_like_code(text: String) -> bool:
	var r := SyntaxTokenizer.tokenize(text, "logica")
	if not str(r["error"]).is_empty():
		return false
	var kinds := {}
	for t in r["tokens"]:
		kinds[t["kind"]] = true
	return kinds.has(SyntaxTokenizer.COMMAND) and kinds.has(SyntaxTokenizer.KEYWORD)

static func _add(list: Array, x: String) -> void:
	if not x in list:
		list.append(x)
# texto técnico: fim
