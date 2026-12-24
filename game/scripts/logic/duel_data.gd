class_name DuelData
## Duelos do conteúdo (content/pt_BR/duels.json, Módulo 9). Formato:
## {"duels": [{
##   "id": "rival_vila_1", "kind": "rival" | "guardian", "name": "Lia", "sprite": "npc_girl",
##   "energy": 8..30, "attack": 2..5, "sight": 1..5 (só rival),
##   "seal": 1..8 (só guardião), "on_win": [ações do diálogo, sem start_challenge],
##   "challenges": [2 a 8 ids, só do duelo: nenhum terminal nem outro duelo usa (Módulo 10c)], "intro", "win", "lose", "after": falas (≤ 180)
## }]}
## parse() devolve os duelos válidos e um erro por duelo inválido.

# texto técnico: início (mensagens do verificador de conteúdo)

const FIELDS := ["id", "kind", "name", "sprite", "energy", "attack", "sight", "seal", "on_win",
	"challenges", "intro", "win", "lose", "after"]
const TEXTS := ["intro", "win", "lose", "after"]
const MAX_NAME := 16
const MAX_SEAL := 8
## Ações aceitas no on_win (as do diálogo, menos abrir desafio).
const WIN_ACTIONS := ["set_flag", "clear_flag", "open_door"]
## Flags que o duelo liga.
const WON_PREFIX := "duel.won."
const SEAL_PREFIX := "seal."


## [param d]: o JSON. [param challenge_type]: Callable(id) -> tipo do desafio ("" se
## não existe). [param supported]: tipos que têm tela.
## Devolve {"duels": {id: duelo}, "errors": [{"id", "message"}]}.
static func parse(d: Variant, challenge_type: Callable, supported: Array) -> Dictionary:
	var out := {"duels": {}, "errors": []}
	var list = d.get("duels") if d is Dictionary else null
	if not list is Array:
		out["errors"].append({"id": "", "message": "'duels' deve ser uma lista"})
		return out
	if d is Dictionary:
		for k in d:
			if k != "duels":
				out["errors"].append({"id": "", "message": "campo desconhecido: %s" % [k]})
	var seals := {}
	for i in list.size():
		var item = list[i]
		var id: String = str(item.get("id", "")) if item is Dictionary else ""
		var why := _check(item, out["duels"], seals, challenge_type, supported)
		if why.is_empty():
			out["duels"][id] = item
			if item.has("seal"):
				seals[int(item["seal"])] = id
		else:
			out["errors"].append({"id": id if not id.is_empty() else "#%d" % [i + 1], "message": why})
	return out


static func won_flag(id: String) -> String:
	return WON_PREFIX + id


static func seal_flag(n: int) -> String:
	return SEAL_PREFIX + str(n)


## Diálogo montado com as falas do duelo: ids "intro", "win", "lose" e "after",
## falados pelo próprio rival.
static func runner(duel: Dictionary) -> DialogueRunner:
	var dl := {}
	for k in TEXTS:
		dl[k] = {"variants": [{"lines": [{"who": duel["id"], "text": duel[k]}]}]}
	return DialogueRunner.parse({"speakers": {duel["id"]: {"name": duel["name"], "sprite": duel["sprite"]}}, "dialogues": dl})


static func _check(item: Variant, duels: Dictionary, seals: Dictionary, challenge_type: Callable, supported: Array) -> String:
	if not item is Dictionary:
		return "duelo deve ser um objeto"
	for k in item:
		if not k in FIELDS:
			return "campo desconhecido: %s" % [k]
	var id := str(item.get("id", ""))
	if not MapData.is_valid_id(id):
		return "id inválido"
	if duels.has(id):
		return "id repetido"
	var kind = item.get("kind")
	if not kind in DuelRules.KINDS:
		return "'kind' deve ser rival ou guardian"
	var name := str(item.get("name", "")).strip_edges()
	if name.is_empty() or name.length() > MAX_NAME:
		return "'name' vazio ou com mais de %d letras" % [MAX_NAME]
	if not MapData.is_valid_id(str(item.get("sprite", ""))):
		return "'sprite' inválido"
	if not _int_in(item.get("energy"), DuelRules.MIN_ENERGY, DuelRules.MAX_ENERGY):
		return "'energy' fora de %d..%d" % [DuelRules.MIN_ENERGY, DuelRules.MAX_ENERGY]
	if not _int_in(item.get("attack"), DuelRules.MIN_ATTACK, DuelRules.MAX_ATTACK):
		return "'attack' fora de %d..%d" % [DuelRules.MIN_ATTACK, DuelRules.MAX_ATTACK]
	if int(item["attack"]) * DuelRules.ERRORS_SURVIVED >= Progression.max_energy(1):
		return "o herói de nível 1 precisa aguentar %d erros (ataque alto demais)" % [DuelRules.ERRORS_SURVIVED]
	if kind == "rival":
		if not _int_in(item.get("sight"), SightMath.MIN_SIGHT, SightMath.MAX_SIGHT):
			return "rival precisa de 'sight' de %d a %d" % [SightMath.MIN_SIGHT, SightMath.MAX_SIGHT]
		if item.has("seal"):
			return "só o guardião dá Selo"
	else:
		if item.has("sight"):
			return "guardião não tem 'sight' (o herói fala com ele)"
		if not _int_in(item.get("seal"), 1, MAX_SEAL):
			return "guardião precisa de 'seal' de 1 a %d" % [MAX_SEAL]
		if seals.has(int(item["seal"])):
			return "Selo %d já é dado por %s" % [int(item["seal"]), seals[int(item["seal"])]]
	var list = item.get("challenges")
	if not list is Array or list.size() < DuelRules.MIN_CHALLENGES or list.size() > DuelRules.MAX_CHALLENGES:
		return "'challenges' deve ter de %d a %d desafios" % [DuelRules.MIN_CHALLENGES, DuelRules.MAX_CHALLENGES]
	for c in list:
		if list.count(c) > 1:
			return "desafio repetido: %s" % [c]
		var t := str(challenge_type.call(str(c)))
		if t.is_empty():
			return "desafio inexistente: %s" % [c]
		if not t in supported:
			return "desafio sem tela: %s (%s)" % [c, t]
	for k in TEXTS:
		var text := str(item.get(k, "")).strip_edges()
		if text.is_empty() or text.length() > DialogueRunner.MAX_TEXT:
			return "fala '%s' vazia ou com mais de %d caracteres" % [k, DialogueRunner.MAX_TEXT]
	var acts = item.get("on_win", [])
	if not acts is Array:
		return "'on_win' deve ser uma lista"
	for a in acts:
		if not a is Dictionary or a.size() != 1 or not str(a.keys()[0]) in WIN_ACTIONS:
			return "ação inválida no 'on_win': %s" % [a]
	# O valor da ação segue a mesma regra do diálogo.
	var probe := DialogueRunner.parse({"dialogues": {"x": {"variants": [{"lines": [{"text": "x"}], "actions": acts}]}}})
	if not probe.error.is_empty():
		return "ação inválida no 'on_win': %s" % [probe.error]
	return ""


static func _int_in(v: Variant, lo: int, hi: int) -> bool:
	return ContentLinter.is_int(v) and int(v) >= lo and int(v) <= hi
# texto técnico: fim
