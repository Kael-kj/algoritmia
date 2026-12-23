class_name ProgramSim
## Roda um programa de blocos numa grade pequena (Módulo 8a, "Montar o
## programa"). Lógica pura: a tela usa a lista de passos para animar, e o
## validador e o verificador de conteúdo usam o resultado.
##
## Programa: lista de blocos
##   {"do": "andar"} | {"do": "virar", "to": "esquerda"|"direita"} | {"do": "pegar"}
##   {"do": "repita", "times": 2..9, "body": [blocos]}
## Cenário: {"rows": ["#####", "#H.K#", ...], "facing": "right"}
##   # árvore · . grama · H herói · K chave · G bandeira

const WALL := "#"
const GRASS := "."
const HERO := "H"
const KEY := "K"
const GOAL := "G"
const LEGEND := [WALL, GRASS, HERO, KEY, GOAL]

const MAX_W := 8
const MAX_H := 6
## Passos (ações) até o programa ser interrompido: encerra laços que não acabam.
const MAX_STEPS := 200
## Limites da resposta (um programa enorme nunca chega ao simulador).
const MAX_NODES := 60
const MAX_DEPTH := 4
const MIN_TIMES := 2
const MAX_TIMES := 9

const BLOCKS := ["andar", "virar", "pegar", "repita"]
const TURNS := ["esquerda", "direita"]
const FACINGS := ["up", "right", "down", "left"]  # sentido horário
const DIRS := {"up": Vector2i(0, -1), "right": Vector2i(1, 0), "down": Vector2i(0, 1), "left": Vector2i(-1, 0)}

## Motivos do resultado (chaves de texto no ui.json: "prog_" + motivo).
const OK := ""
const BUMP := "bump"
const NOTHING := "nothing"
const TOO_MANY := "too_many"
const NOT_AT_GOAL := "not_at_goal"
const KEYS_LEFT := "keys_left"
const INVALID := "invalid"


# texto técnico: início (motivos de grade e programa inválidos: só para o verificador)
# --- cenário -------------------------------------------------------------------

## Lê um cenário: {"size", "hero", "facing", "keys": [Vector2i], "goal": Vector2i
## ou (-1,-1), "walls": {Vector2i: true}} ou {"error": motivo}.
static func parse_scenario(s: Variant) -> Dictionary:
	if not s is Dictionary or not s.get("rows") is Array or not s.get("facing") is String:
		return {"error": "cenário sem 'rows' ou 'facing'"}
	var rows: Array = s["rows"]
	if rows.is_empty() or rows.size() > MAX_H:
		return {"error": "grade com 1 a %d linhas" % [MAX_H]}
	if not s["facing"] in FACINGS:
		return {"error": "facing inválido"}
	var w := -1
	var out := {"hero": Vector2i(-1, -1), "facing": s["facing"], "keys": [], "goal": Vector2i(-1, -1), "walls": {}}
	for y in rows.size():
		var row = rows[y]
		if not row is String:
			return {"error": "linha da grade não é texto"}
		if w < 0:
			w = row.length()
		if row.length() != w or w == 0 or w > MAX_W:
			return {"error": "grade torta ou maior que %dx%d" % [MAX_W, MAX_H]}
		for x in w:
			var ch: String = row[x]
			var cell := Vector2i(x, y)
			match ch:
				WALL:
					out["walls"][cell] = true
				HERO:
					if out["hero"] != Vector2i(-1, -1):
						return {"error": "mais de um herói"}
					out["hero"] = cell
				KEY:
					out["keys"].append(cell)
				GOAL:
					if out["goal"] != Vector2i(-1, -1):
						return {"error": "mais de uma bandeira"}
					out["goal"] = cell
				GRASS:
					pass
				_:
					return {"error": "letra desconhecida na grade: '%s'" % [ch]}
	if out["hero"] == Vector2i(-1, -1):
		return {"error": "grade sem herói"}
	if out["keys"].is_empty() and out["goal"] == Vector2i(-1, -1):
		return {"error": "grade sem objetivo (bandeira ou chave)"}
	out["size"] = Vector2i(w, rows.size())
	return out


# --- programa ------------------------------------------------------------------

## Confere a forma do programa. Devolve "" ou o motivo. [param allowed]: blocos
## da paleta do desafio (vazio = todos).
static func check_program(program: Variant, allowed: Array = []) -> String:
	if not program is Array:
		return "programa não é lista"
	var count := [0]
	return _check_list(program, allowed, 1, count)


static func _check_list(list: Array, allowed: Array, depth: int, count: Array) -> String:
	if depth > MAX_DEPTH:
		return "repita dentro de repita demais"
	for b in list:
		count[0] += 1
		if count[0] > MAX_NODES:
			return "programa grande demais"
		if not b is Dictionary or not b.get("do") is String or not b["do"] in BLOCKS:
			return "bloco desconhecido"
		if not allowed.is_empty() and not b["do"] in allowed:
			return "bloco fora da paleta: %s" % [b["do"]]
		var keys := ["do"]
		match b["do"]:
			"virar":
				keys.append("to")
				if not b.get("to") in TURNS:
					return "virar sem lado"
			"repita":
				keys.append_array(["times", "body"])
				var t = b.get("times")
				if not (t is int or t is float) or t != floor(t) or t < MIN_TIMES or t > MAX_TIMES:
					return "repita com número fora de %d..%d" % [MIN_TIMES, MAX_TIMES]
				if not b.get("body") is Array:
					return "repita sem corpo"
				var why := _check_list(b["body"], allowed, depth + 1, count)
				if not why.is_empty():
					return why
		for k in b:
			if not k in keys:
				return "campo estranho no bloco: %s" % [k]
	return ""


# texto técnico: fim


## Quantos blocos o programa usa (um repita conta 1 + o corpo).
static func count_blocks(program: Array) -> int:
	var n := 0
	for b: Dictionary in program:
		n += 1
		if b["do"] == "repita":
			n += count_blocks(b["body"])
	return n


# --- execução ------------------------------------------------------------------

## Roda [param program] (já conferido) no cenário lido por parse_scenario.
## Devolve {"reason": OK ou motivo, "keys_left": n, "steps": [passo]}; cada passo:
## {"path": [índices até o bloco], "cell", "facing", "bump", "picked"}.
static func run(program: Array, scenario: Dictionary) -> Dictionary:
	var st := {
		"cell": scenario["hero"], "facing": scenario["facing"],
		"keys": scenario["keys"].duplicate(), "steps": [], "stop": OK,
	}
	_run_list(program, [], scenario, st)
	var reason: String = st["stop"]
	if reason == OK and not st["keys"].is_empty():
		reason = KEYS_LEFT
	if reason == OK and scenario["goal"] != Vector2i(-1, -1) and st["cell"] != scenario["goal"]:
		reason = NOT_AT_GOAL
	return {"reason": reason, "keys_left": st["keys"].size(), "steps": st["steps"],
		"cell": st["cell"], "facing": st["facing"]}


static func _run_list(list: Array, path: Array, sc: Dictionary, st: Dictionary) -> void:
	for i in list.size():
		if st["stop"] != OK:
			return
		var b: Dictionary = list[i]
		var here := path + [i]
		if b["do"] == "repita":
			for k in int(b["times"]):
				_run_list(b["body"], here, sc, st)
				if st["stop"] != OK:
					return
			continue
		if st["steps"].size() >= MAX_STEPS:
			st["stop"] = TOO_MANY
			return
		var step := {"path": here, "do": b["do"], "bump": false, "picked": false}
		match b["do"]:
			"andar":
				var to: Vector2i = st["cell"] + DIRS[st["facing"]]
				if _blocked(to, sc):
					step["bump"] = true
					st["stop"] = BUMP
				else:
					st["cell"] = to
			"virar":
				var turn := 1 if b["to"] == "direita" else -1
				st["facing"] = FACINGS[(FACINGS.find(st["facing"]) + turn + 4) % 4]
			"pegar":
				var at: int = st["keys"].find(st["cell"])
				if at < 0:
					st["stop"] = NOTHING
				else:
					st["keys"].remove_at(at)
					step["picked"] = true
		step["cell"] = st["cell"]
		step["facing"] = st["facing"]
		st["steps"].append(step)


static func _blocked(cell: Vector2i, sc: Dictionary) -> bool:
	var size: Vector2i = sc["size"]
	if cell.x < 0 or cell.y < 0 or cell.x >= size.x or cell.y >= size.y:
		return true
	return sc["walls"].has(cell)


## Roda em todos os cenários do desafio. Devolve o primeiro resultado com erro,
## ou o do último cenário (todos certos), com "scenario": índice.
static func run_all(program: Array, scenarios: Array) -> Dictionary:
	var last := {}
	for i in scenarios.size():
		var sc := parse_scenario(scenarios[i])
		if sc.has("error"):
			return {"reason": INVALID, "scenario": i, "steps": [], "keys_left": 0}
		last = run(program, sc)
		last["scenario"] = i
		if last["reason"] != OK:
			return last
	return last
