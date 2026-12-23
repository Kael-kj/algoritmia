class_name ProgramSim
## Roda um programa de blocos numa grade pequena (Módulos 8a e 8b, "Montar o
## programa"). Lógica pura: a tela usa a lista de passos para animar, e o
## validador e o verificador de conteúdo usam o resultado.
##
## Programa: lista de blocos
##   {"do": "andar"} | {"do": "virar", "to": "esquerda"|"direita"} | {"do": "pegar"}
##   {"do": "repita", "times": 2..9, "body": [blocos]}
##   {"do": "se", "cond": C, "then": [blocos], "else": [blocos]}   ("else" opcional)
##   {"do": "enquanto", "cond": C, "body": [blocos]}
##   {"do": "atribuir", "var": nome, "value": 0..9} | {"do": "atribuir", "var": nome, "add": 1 | -1}
## Condição C (no máximo 2 partes, cada uma com "não" opcional):
##   C := T | {"and": [T, T]} | {"or": [T, T]};  T := A | {"not": A}
##   A := {"sense": sensor} | {"var": nome, "op": "="|"<"|">", "value": 0..9}
## Cenário: {"rows": ["#####", "#H.K#", ...], "facing": "right", "expect": {nome: valor}}
##   # árvore · . grama · H herói · K chave · G bandeira · M moeda

const WALL := "#"
const GRASS := "."
const HERO := "H"
const KEY := "K"
const GOAL := "G"
const COIN := "M"
const LEGEND := [WALL, GRASS, HERO, KEY, GOAL, COIN]

const MAX_W := 8
const MAX_H := 6
## Passos até o programa ser interrompido: cada bloco executado conta 1, inclusive
## cada teste de condição (8b). Encerra laços que não acabam, mesmo os vazios.
const MAX_STEPS := 500
## Limites da resposta (um programa enorme nunca chega ao simulador).
const MAX_NODES := 60
const MAX_DEPTH := 4
const MIN_TIMES := 2
const MAX_TIMES := 9
const MAX_VALUE := 9
const MAX_EXPECT := 99
const MAX_VARIABLES := 2

const BLOCKS := ["andar", "virar", "pegar", "repita", "se", "enquanto", "atribuir"]
## Blocos que guardam outros (corpo ou ramos).
const CONTAINERS := ["repita", "se", "enquanto"]
const SENSORS := ["frente_livre", "ha_chave", "ha_moeda", "na_bandeira"]
const OPS := ["=", "<", ">"]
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
const WRONG_VALUE := "wrong_value"
const INVALID := "invalid"

const NO_CELL := Vector2i(-1, -1)


# texto técnico: início (motivos de grade e programa inválidos: só para o verificador)
# --- cenário -------------------------------------------------------------------

## Lê um cenário: {"size", "hero", "facing", "keys": [Vector2i], "coins": [Vector2i],
## "goal": Vector2i ou NO_CELL, "walls": {Vector2i: true}, "expect": {nome: valor}}
## ou {"error": motivo}.
static func parse_scenario(s: Variant) -> Dictionary:
	if not s is Dictionary or not s.get("rows") is Array or not s.get("facing") is String:
		return {"error": "cenário sem 'rows' ou 'facing'"}
	var rows: Array = s["rows"]
	if rows.is_empty() or rows.size() > MAX_H:
		return {"error": "grade com 1 a %d linhas" % [MAX_H]}
	if not s["facing"] in FACINGS:
		return {"error": "facing inválido"}
	var expect = s.get("expect", {})
	if not expect is Dictionary or expect.size() > MAX_VARIABLES:
		return {"error": "'expect' deve ser um objeto com até %d variáveis" % [MAX_VARIABLES]}
	for k in expect:
		var v = expect[k]
		if not k is String or not _is_int(v) or v < 0 or v > MAX_EXPECT:
			return {"error": "'expect' com valor fora de 0..%d" % [MAX_EXPECT]}
	var w := -1
	var out := {"hero": NO_CELL, "facing": s["facing"], "keys": [], "coins": [], "goal": NO_CELL,
		"walls": {}, "expect": expect.duplicate()}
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
					if out["hero"] != NO_CELL:
						return {"error": "mais de um herói"}
					out["hero"] = cell
				KEY:
					out["keys"].append(cell)
				COIN:
					out["coins"].append(cell)
				GOAL:
					if out["goal"] != NO_CELL:
						return {"error": "mais de uma bandeira"}
					out["goal"] = cell
				GRASS:
					pass
				_:
					return {"error": "letra desconhecida na grade: '%s'" % [ch]}
	if out["hero"] == NO_CELL:
		return {"error": "grade sem herói"}
	if out["keys"].is_empty() and out["goal"] == NO_CELL and out["expect"].is_empty():
		return {"error": "grade sem objetivo (bandeira, chave ou 'expect')"}
	out["size"] = Vector2i(w, rows.size())
	return out


# --- programa ------------------------------------------------------------------

## Confere a forma do programa. Devolve "" ou o motivo. [param allowed]: blocos
## da paleta do desafio (vazio = todos); [param sensors]: sensores liberados e
## [param variables]: nomes de variáveis do desafio (vazio = nenhum).
static func check_program(program: Variant, allowed: Array = [], sensors: Array = [], variables: Array = []) -> String:
	if not program is Array:
		return "programa não é lista"
	var ctx := {"allowed": allowed, "sensors": sensors, "variables": variables, "count": 0}
	return _check_list(program, ctx, 1)


static func _check_list(list: Array, ctx: Dictionary, depth: int) -> String:
	if depth > MAX_DEPTH:
		return "blocos aninhados demais"
	for b in list:
		ctx["count"] += 1
		if ctx["count"] > MAX_NODES:
			return "programa grande demais"
		if not b is Dictionary or not b.get("do") is String or not b["do"] in BLOCKS:
			return "bloco desconhecido"
		if not ctx["allowed"].is_empty() and not b["do"] in ctx["allowed"]:
			return "bloco fora da paleta: %s" % [b["do"]]
		var keys := ["do"]
		var why := ""
		match b["do"]:
			"virar":
				keys.append("to")
				if not b.get("to") in TURNS:
					return "virar sem lado"
			"repita":
				keys.append_array(["times", "body"])
				var t = b.get("times")
				if not _is_int(t) or t < MIN_TIMES or t > MAX_TIMES:
					return "repita com número fora de %d..%d" % [MIN_TIMES, MAX_TIMES]
				why = _check_body(b.get("body"), ctx, depth)
			"enquanto":
				keys.append_array(["cond", "body"])
				why = check_cond(b.get("cond"), ctx["sensors"], ctx["variables"])
				if why.is_empty():
					why = _check_body(b.get("body"), ctx, depth)
			"se":
				keys.append_array(["cond", "then", "else"])
				why = check_cond(b.get("cond"), ctx["sensors"], ctx["variables"])
				if why.is_empty():
					why = _check_body(b.get("then"), ctx, depth)
				if why.is_empty() and b.has("else"):
					why = _check_body(b["else"], ctx, depth)
			"atribuir":
				keys.append_array(["var", "value", "add"])
				if not b.get("var") in ctx["variables"]:
					return "variável não declarada: %s" % [b.get("var")]
				if b.has("value") == b.has("add"):
					return "atribuir precisa de 'value' ou de 'add'"
				if b.has("value") and (not _is_int(b["value"]) or b["value"] < 0 or b["value"] > MAX_VALUE):
					return "valor fora de 0..%d" % [MAX_VALUE]
				if b.has("add") and not (_is_int(b["add"]) and absi(int(b["add"])) == 1):
					return "'add' deve ser 1 ou -1"
		if not why.is_empty():
			return why
		for k in b:
			if not k in keys:
				return "campo estranho no bloco: %s" % [k]
	return ""


static func _check_body(body: Variant, ctx: Dictionary, depth: int) -> String:
	if not body is Array:
		return "bloco sem corpo"
	return _check_list(body, ctx, depth + 1)


## Confere uma condição (no máximo 2 partes). Devolve "" ou o motivo.
static func check_cond(c: Variant, sensors: Array = [], variables: Array = []) -> String:
	if c is Dictionary and c.size() == 1 and (c.has("and") or c.has("or")):
		var parts = c.values()[0]
		if not parts is Array or parts.size() != 2:
			return "'e'/'ou' precisam de 2 partes"
		for p in parts:
			var why := _check_term(p, sensors, variables)
			if not why.is_empty():
				return why
		return ""
	return _check_term(c, sensors, variables)


static func _check_term(t: Variant, sensors: Array, variables: Array) -> String:
	if t is Dictionary and t.size() == 1 and t.has("not"):
		return _check_atom(t["not"], sensors, variables)
	return _check_atom(t, sensors, variables)


static func _check_atom(a: Variant, sensors: Array, variables: Array) -> String:
	if not a is Dictionary:
		return "condição malformada"
	if a.has("sense"):
		if a.size() != 1 or not a["sense"] in SENSORS:
			return "sensor desconhecido"
		if not a["sense"] in sensors:
			return "sensor fora do desafio: %s" % [a["sense"]]
		return ""
	if a.has("var"):
		if a.size() != 3 or not a.get("op") in OPS:
			return "comparação malformada"
		if not a["var"] in variables:
			return "variável não declarada: %s" % [a["var"]]
		if not _is_int(a.get("value")) or a["value"] < 0 or a["value"] > MAX_VALUE:
			return "valor fora de 0..%d" % [MAX_VALUE]
		return ""
	return "condição malformada"


# texto técnico: fim


## Programa que passa do tamanho ou da profundidade da tela (M8B-03): o aluno vê uma
## mensagem própria, e não "esse programa não dá para rodar".
static func too_big(program: Variant) -> bool:
	if not program is Array:
		return false
	return _size(program) > MAX_NODES or _depth(program) > MAX_DEPTH


static func _size(list: Array) -> int:
	var n := 0
	for b in list:
		n += 1
		if b is Dictionary:
			for k in ["body", "then", "else"]:
				if b.get(k) is Array:
					n += _size(b[k])
	return n


## Níveis de listas (o programa sozinho = 1), como no check_program.
static func _depth(list: Array) -> int:
	var d := 1
	for b in list:
		if b is Dictionary:
			for k in ["body", "then", "else"]:
				if b.get(k) is Array:
					d = maxi(d, 1 + _depth(b[k]))
	return d


static func _is_int(v: Variant) -> bool:
	return (v is int or v is float) and v == floor(v)


## Quantos blocos o programa usa (um bloco que guarda outros conta 1 + o que guarda).
static func count_blocks(program: Array) -> int:
	var n := 0
	for b: Dictionary in program:
		n += 1
		for k in ["body", "then", "else"]:
			if b.has(k):
				n += count_blocks(b[k])
	return n


# --- execução ------------------------------------------------------------------

## Roda [param program] (já conferido) no cenário lido por parse_scenario, com as
## [param variables] do desafio começando em 0. Devolve {"reason": OK ou motivo,
## "keys_left", "vars", "steps": [passo], "cell", "facing"}; cada passo:
## {"path": [índices e ramos até o bloco], "do", "cell", "facing", "bump", "picked",
## "test": bool (teste de condição), "result": bool, "vars": {nome: valor}}.
static func run(program: Array, scenario: Dictionary, variables: Array = []) -> Dictionary:
	var vars := {}
	for v in variables:
		vars[v] = 0
	var st := {
		"cell": scenario["hero"], "facing": scenario["facing"], "vars": vars,
		"keys": scenario["keys"].duplicate(), "steps": [], "stop": OK,
	}
	_run_list(program, [], scenario, st)
	var reason: String = st["stop"]
	if reason == OK and not st["keys"].is_empty():
		reason = KEYS_LEFT
	if reason == OK and scenario["goal"] != NO_CELL and st["cell"] != scenario["goal"]:
		reason = NOT_AT_GOAL
	if reason == OK:
		for k in scenario["expect"]:
			if st["vars"].get(k, 0) != int(scenario["expect"][k]):
				reason = WRONG_VALUE
				break
	return {"reason": reason, "keys_left": st["keys"].size(), "steps": st["steps"],
		"cell": st["cell"], "facing": st["facing"], "vars": st["vars"]}


## Conta um passo; false se o limite estourou (o programa para).
static func _tick(st: Dictionary) -> bool:
	if st["steps"].size() >= MAX_STEPS:
		st["stop"] = TOO_MANY
		return false
	return true


static func _step(st: Dictionary, path: Array, what: String) -> Dictionary:
	var step := {"path": path, "do": what, "bump": false, "picked": false, "test": false,
		"result": false, "cell": st["cell"], "facing": st["facing"], "vars": st["vars"].duplicate()}
	st["steps"].append(step)
	return step


static func _run_list(list: Array, path: Array, sc: Dictionary, st: Dictionary) -> void:
	for i in list.size():
		if st["stop"] != OK:
			return
		var b: Dictionary = list[i]
		var here := path + [i]
		match b["do"]:
			"repita":
				for k in int(b["times"]):
					_run_list(b["body"], here + ["body"], sc, st)
					if st["stop"] != OK:
						return
			"enquanto":
				while st["stop"] == OK:
					if not _test(b, here, sc, st):
						break
					_run_list(b["body"], here + ["body"], sc, st)
			"se":
				if _test(b, here, sc, st):
					_run_list(b["then"], here + ["then"], sc, st)
				elif st["stop"] == OK and b.has("else"):
					_run_list(b["else"], here + ["else"], sc, st)
			_:
				if not _tick(st):
					return
				_act(b, here, sc, st)


## Testa a condição de [param b] como um passo. false também se o limite estourou.
static func _test(b: Dictionary, path: Array, sc: Dictionary, st: Dictionary) -> bool:
	if not _tick(st):
		return false
	var r := eval_cond(b["cond"], sc, st)
	var step := _step(st, path, b["do"])
	step["test"] = true
	step["result"] = r
	return r


static func _act(b: Dictionary, path: Array, sc: Dictionary, st: Dictionary) -> void:
	var bump := false
	var picked := false
	match b["do"]:
		"andar":
			var to: Vector2i = st["cell"] + DIRS[st["facing"]]
			if _blocked(to, sc):
				bump = true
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
				picked = true
		"atribuir":
			var v: String = b["var"]
			st["vars"][v] = int(b["value"]) if b.has("value") else int(st["vars"].get(v, 0)) + int(b["add"])
	var step := _step(st, path, b["do"])
	step["bump"] = bump
	step["picked"] = picked


## Valor de uma condição (já conferida) no estado [param st].
static func eval_cond(c: Dictionary, sc: Dictionary, st: Dictionary) -> bool:
	if c.has("and"):
		return eval_cond(c["and"][0], sc, st) and eval_cond(c["and"][1], sc, st)
	if c.has("or"):
		return eval_cond(c["or"][0], sc, st) or eval_cond(c["or"][1], sc, st)
	if c.has("not"):
		return not eval_cond(c["not"], sc, st)
	if c.has("sense"):
		match c["sense"]:
			"frente_livre":
				return not _blocked(st["cell"] + DIRS[st["facing"]], sc)
			"ha_chave":
				return st["cell"] in st["keys"]
			"ha_moeda":
				return st["cell"] in sc["coins"]
			"na_bandeira":
				return st["cell"] == sc["goal"]
		return false
	var x := int(st["vars"].get(c["var"], 0))
	var n := int(c["value"])
	match c["op"]:
		"=":
			return x == n
		"<":
			return x < n
		">":
			return x > n
	return false


static func _blocked(cell: Vector2i, sc: Dictionary) -> bool:
	var size: Vector2i = sc["size"]
	if cell.x < 0 or cell.y < 0 or cell.x >= size.x or cell.y >= size.y:
		return true
	return sc["walls"].has(cell)


## Roda em todos os cenários do desafio. Devolve o primeiro resultado com erro,
## ou o do último cenário (todos certos), com "scenario": índice.
static func run_all(program: Array, scenarios: Array, variables: Array = []) -> Dictionary:
	var last := {}
	for i in scenarios.size():
		var sc := parse_scenario(scenarios[i])
		if sc.has("error"):
			return {"reason": INVALID, "scenario": i, "steps": [], "keys_left": 0, "vars": {}}
		last = run(program, sc, variables)
		last["scenario"] = i
		if last["reason"] != OK:
			return last
	return last
