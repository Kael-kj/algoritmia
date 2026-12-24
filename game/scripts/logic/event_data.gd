class_name EventData
## Eventos de história (content/pt_BR/events.json, Módulo 10a). Formato:
## {"events": [{
##   "id": "gabriel_rota", "map": "route_1",
##   "trigger": {"enter": true} | {"step": [x, y]},
##   "if": {"flag"|"not_flag": id, "done"|"not_done": id de desafio, "won"|"not_won": id de duelo},
##   "repeat": false,
##   "steps": [
##     {"say": "id do diálogo no arquivo do mapa"},
##     {"move": "npc", "path": ["down", "left", ...]},
##     {"turn": "hero" | "npc", "to": "up"|"down"|"left"|"right"},
##     {"wait": 0.1..3},
##     {"set_flag": id}, {"clear_flag": id}, {"open_door": id},
##     {"duel": "npc com duelo no mapa"}
##   ]
## }]}
## Nenhuma fala fica no evento: o "say" usa os diálogos do mapa.
## Sem "repeat", o evento roda uma vez: no fim liga a flag "event.<id>".
## parse() devolve os eventos válidos (por mapa) e um erro por evento inválido.

# texto técnico: início (mensagens do verificador de conteúdo)

const FIELDS := ["id", "map", "trigger", "if", "repeat", "steps"]
const STEPS := ["say", "move", "turn", "wait", "set_flag", "clear_flag", "open_door", "duel"]
const CONDITIONS := ["flag", "not_flag", "done", "not_done", "won", "not_won"]
const MAX_STEPS := 40
const MAX_PATH := 20
const MIN_WAIT := 0.1
const MAX_WAIT := 3.0
const HERO := "hero"
## Flag do evento que já rodou.
const DONE_PREFIX := "event."


## [param d]: o JSON. [param maps]: id → MapData válido; [param runners]: arquivo de
## diálogos → DialogueRunner válido. Com [param maps] vazio, só confere o formato
## (o jogo carrega assim; o verificador passa tudo). [param duel_ids]: duelos que
## existem (confere "won"/"not_won"; vazio = não confere).
## Devolve {"events": {id_do_mapa: [evento, ...]}, "errors": [{"id", "message"}]}.
static func parse(d: Variant, maps: Dictionary = {}, runners: Dictionary = {}, duel_ids: Array = []) -> Dictionary:
	var out := {"events": {}, "errors": []}
	var list = d.get("events") if d is Dictionary else null
	if not list is Array:
		out["errors"].append({"id": "", "message": "'events' deve ser uma lista"})
		return out
	for k in d:
		if k != "events":
			out["errors"].append({"id": "", "message": "campo desconhecido: %s" % [k]})
	# Tiles que disparam cenas (por mapa): o "move" não pode terminar neles (M10A-02).
	var step_cells := {}
	for item in list:
		if item is Dictionary and item.get("trigger") is Dictionary and item["trigger"].has("step"):
			var c = MapData._cell(item["trigger"]["step"])
			if c != null:
				step_cells[[str(item.get("map", "")), c]] = true
	var seen := {}
	for i in list.size():
		var item = list[i]
		var id: String = str(item.get("id", "")) if item is Dictionary else ""
		var why := _check(item, seen, maps, runners, duel_ids, step_cells)
		if why.is_empty():
			seen[id] = true
			var ev := _normalize(item)
			if not out["events"].has(ev["map"]):
				out["events"][ev["map"]] = []
			out["events"][ev["map"]].append(ev)
		else:
			out["errors"].append({"id": id if not id.is_empty() else "#%d" % [i + 1], "message": why})
	return out


static func done_flag(id: String) -> String:
	return DONE_PREFIX + id


## A condição [param cond] (já validada) vale com as flags de [param has_flag]?
static func matches(cond: Dictionary, has_flag: Callable) -> bool:
	if cond.has("won") and not has_flag.call(DuelData.won_flag(cond["won"])):
		return false
	if cond.has("not_won") and has_flag.call(DuelData.won_flag(cond["not_won"])):
		return false
	return DialogueRunner._matches(cond, has_flag)


## Confere uma condição ("" = válida). Também usada pelo NPC com "if" (MapData).
static func check_condition(cond: Variant) -> String:
	if not cond is Dictionary:
		return "'if' deve ser um objeto"
	for key in cond:
		if not key in CONDITIONS:
			return "condição desconhecida: %s" % [key]
		var dkey: String = "flag" if key in ["won", "not_won"] else key
		if not DialogueRunner._valid_value(dkey, cond[key]):
			return "valor inválido na condição '%s'" % [key]
	return ""


## O evento [param ev] deve rodar agora? (gatilho já conferido por quem chama)
static func should_run(ev: Dictionary, has_flag: Callable) -> bool:
	if not ev["repeat"] and has_flag.call(done_flag(ev["id"])):
		return false
	return matches(ev["if"], has_flag)


static func _normalize(item: Dictionary) -> Dictionary:
	var trigger: Dictionary = item["trigger"]
	var t := {"enter": true} if trigger.has("enter") else {"step": MapData._cell(trigger["step"])}
	return {"id": str(item["id"]), "map": str(item["map"]), "trigger": t,
		"if": item.get("if", {}), "repeat": item.get("repeat", false) == true,
		"steps": item["steps"].duplicate(true)}


static func _check(item: Variant, seen: Dictionary, maps: Dictionary, runners: Dictionary,
		duel_ids: Array = [], step_cells: Dictionary = {}) -> String:
	if not item is Dictionary:
		return "evento deve ser um objeto"
	for k in item:
		if not k in FIELDS:
			return "campo desconhecido: %s" % [k]
	var id := str(item.get("id", ""))
	if not MapData.is_valid_id(id):
		return "id inválido"
	if seen.has(id):
		return "id repetido"
	var map_id := str(item.get("map", ""))
	if not MapData.is_valid_id(map_id):
		return "'map' inválido"
	var m: MapData = maps.get(map_id)
	if not maps.is_empty() and m == null:
		return "mapa inexistente: %s" % [map_id]
	var trigger = item.get("trigger")
	if not trigger is Dictionary or trigger.size() != 1:
		return "'trigger' deve ter um gatilho: enter ou step"
	if trigger.has("enter"):
		if trigger["enter"] != true:
			return "'enter' deve ser true"
	elif trigger.has("step"):
		var cell = MapData._cell(trigger["step"])
		if cell == null:
			return "'step' deve ser [x, y]"
		if m != null and not _walkable(m, cell):
			return "'step' fora do mapa ou num tile que não se pisa"
	else:
		return "gatilho desconhecido: %s" % [trigger.keys()[0]]
	var why := check_condition(item.get("if", {}))
	if not why.is_empty():
		return why
	if not duel_ids.is_empty():
		for k in ["won", "not_won"]:
			if item.get("if", {}).has(k) and not item["if"][k] in duel_ids:
				return "duelo inexistente na condição '%s': %s" % [k, item["if"][k]]
	if item.has("repeat") and not item["repeat"] is bool:
		return "'repeat' deve ser true ou false"
	var steps = item.get("steps")
	if not steps is Array or steps.is_empty() or steps.size() > MAX_STEPS:
		return "'steps' deve ter de 1 a %d passos" % [MAX_STEPS]
	# Onde cada NPC está, passo a passo (o "move" muda).
	var at := {}
	if m != null:
		for npc in m.npcs:
			at[npc["id"]] = npc["cell"]
	for i in steps.size():
		why = _check_step(steps[i], m, runners, at)
		if why.is_empty() and m != null and steps[i] is Dictionary and steps[i].has("move"):
			why = _check_stop(m, map_id, at.get(str(steps[i]["move"])), step_cells)
		if not why.is_empty():
			return "passo %d: %s" % [i + 1, why]
	return ""


static func _check_step(s: Variant, m: MapData, runners: Dictionary, at: Dictionary) -> String:
	if not s is Dictionary or s.is_empty():
		return "passo deve ser um objeto"
	var kind := ""
	for k in s:
		if k in STEPS:
			if not kind.is_empty():
				return "um passo faz uma coisa só"
			kind = k
	if kind.is_empty():
		return "passo desconhecido: %s" % [s.keys()[0]]
	var allowed := {"move": ["move", "path"], "turn": ["turn", "to"]}
	for k in s:
		if not k in allowed.get(kind, [kind]):
			return "campo desconhecido no '%s': %s" % [kind, k]
	match kind:
		"say":
			if not MapData.is_valid_id(str(s["say"])):
				return "'say' inválido"
			if m != null:
				var r: DialogueRunner = runners.get(m.dialogue_file)
				if r == null or not r.has_dialogue(str(s["say"])):
					return "diálogo inexistente no mapa: %s" % [s["say"]]
				for v in r.dialogues[str(s["say"])]:
					for a in v["actions"]:
						if a.has("start_challenge"):
							return "o diálogo %s abre um desafio (não vale numa cena)" % [s["say"]]
		"move":
			var who := str(s["move"])
			if m != null and not at.has(who):
				return "NPC inexistente no mapa: %s" % [who]
			var path = s.get("path")
			if not path is Array or path.is_empty() or path.size() > MAX_PATH:
				return "'path' deve ter de 1 a %d direções" % [MAX_PATH]
			for dir in path:
				if not dir in MovementMath.FACING_NAMES:
					return "direção inválida: %s" % [dir]
				if m != null:
					var next: Vector2i = at[who] + MovementMath.vector_of(MovementMath.FACING_NAMES.find(dir))
					if not _walkable(m, next):
						return "o caminho de %s sai do mapa ou atravessa um obstáculo em %s" % [who, next]
					at[who] = next
		"turn":
			var who := str(s["turn"])
			if who != HERO and m != null and not at.has(who):
				return "NPC inexistente no mapa: %s" % [who]
			if not s.get("to") in MovementMath.FACING_NAMES:
				return "'to' deve ser up, down, left ou right"
		"wait":
			var w = s["wait"]
			if not (w is float or w is int) or float(w) < MIN_WAIT or float(w) > MAX_WAIT:
				return "'wait' fora de %.1f..%.1f segundos" % [MIN_WAIT, MAX_WAIT]
		"duel":
			var who := str(s["duel"])
			if m != null:
				var npc = m.npcs.filter(func(n): return n["id"] == who)
				if npc.is_empty():
					return "NPC inexistente no mapa: %s" % [who]
				if npc[0]["duel"].is_empty():
					return "o NPC %s não tem duelo" % [who]
		_:
			var probe := DialogueRunner.parse({"dialogues": {"x": {"variants": [{"lines": [{"text": "x"}], "actions": [s]}]}}})
			if not probe.error.is_empty():
				return "ação inválida: %s" % [probe.error]
	return ""


## Tile que se pisa: sem terreno sólido nem objeto examinável (M10A-03). Os NPCs
## não contam, porque podem andar ou não estar no mapa.
static func _walkable(m: MapData, cell: Vector2i) -> bool:
	return not m.blocks_terrain(cell) and not m.props.any(func(p): return p["cell"] == cell)


## Onde um NPC pode parar depois de andar: nunca numa porta, num ponto de chegada
## nem num tile que dispara uma cena (o herói ficaria preso; M10A-02).
static func _check_stop(m: MapData, map_id: String, cell: Variant, step_cells: Dictionary) -> String:
	if cell == null:
		return ""
	if m.doors.any(func(o): return o["cell"] == cell):
		return "o caminho termina numa porta em %s" % [cell]
	if m.spawns.values().has(cell):
		return "o caminho termina num ponto de chegada em %s" % [cell]
	if step_cells.has([map_id, cell]):
		return "o caminho termina no tile de uma cena em %s" % [cell]
	return ""
# texto técnico: fim
