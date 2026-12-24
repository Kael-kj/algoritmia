class_name ContentLinter
extends RefCounted
## Verificador de conteúdo (Módulo 4). Lógica pura: recebe dados e devolve erros
## {"code", "where", "message"}. Regras e formato: docs/CONTENT_GUIDE.md.
##
## Entrada principal: lint_bundle(bundle), em que bundle é um dicionário com
## qualquer uma destas chaves (as ausentes não são verificadas):
##   "manifest":  conteúdo de manifest.json
##   "regions":   nome do arquivo → região (null = JSON inválido)
##   "dialogues": nome do arquivo → arquivo de diálogos
##   "maps":      id → mapa
##   "sources":   caminho → código GDScript (regra text_in_code)
## load_project() monta o bundle a partir dos arquivos reais do jogo.

const SCHEMA_VERSION := 1
const CONTENT_ROOT := "res://content/pt_BR/"
const MAPS_ROOT := "res://scenes/world/"

## Tabela fixa de pontos por dificuldade (ADR-016).
const POINTS := {1: 10, 2: 20, 3: 30}
## Prefixo do id por linguagem.
const LANGUAGES := {"logica": "lg", "python": "py", "csharp": "cs", "kotlin": "kt"}
const TYPES := ["multiple_choice", "predict_output", "fill_blanks", "order_lines", "find_bug", "build_program"]
const CHALLENGE_ID_PATTERN := "^(lg|py|cs|kt)\\.[a-z0-9_]{1,24}\\.[a-z0-9_]{1,24}\\.[0-9]{3}$"
const OPTION_IDS := ["a", "b", "c", "d"]
const BLANK := "[__]"
## Nome de variável do montar o programa (8b): minúsculas sem acento, até 12.
var VARIABLE_NAME := RegEx.create_from_string("^[a-z][a-z0-9_]{0,11}$")

## Limites de tamanho (revistos no Módulo 5a, com a tela de desafio).
const MAX_PROMPT := 240
const MAX_EXPLANATION := 300
const MAX_HINT := DialogueRunner.MAX_TEXT  # dica é falada pelo Gabriel
const MAX_OPTION := 80
## Ficha do banco de lacunas: curta, para caber em botões lado a lado (auditoria M5B-08).
const MAX_TOKEN := 24
const MAX_CODE_LINE := 60
const MAX_CODE_LINES := 12
const MAX_LINES := 12

const COMMON_FIELDS := ["id", "rev", "language", "type", "difficulty", "points", "ranked",
	"concepts", "prompt", "explanation", "hints"]
## Campos próprios de cada tipo: obrigatórios e opcionais.
const TYPE_FIELDS := {
	"multiple_choice": {"required": ["options", "answer"], "optional": ["code"]},
	"predict_output": {"required": ["code", "options", "answer"], "optional": []},
	"fill_blanks": {"required": ["code", "tokens", "answer"], "optional": []},
	"order_lines": {"required": ["lines", "answer"], "optional": []},
	"find_bug": {"required": ["lines", "answer"], "optional": ["fixes"]},
	"build_program": {"required": ["blocks", "scenarios", "solution"], "optional": ["max_blocks", "sensors", "variables", "procedures", "list_name", "item_name"]},
}
## Tipos que já têm tela (start_challenge só para eles; auditoria M5A-02).
const _SERVICE := preload("res://scripts/autoload/challenge_service.gd")
const REGION_FIELDS := ["schema_version", "region", "name", "challenges"]
## Textos obrigatórios de content/pt_BR/ui.json.
const UI_KEYS := ["hint", "continue", "exit", "right", "wrong", "no_more_hints",
	"check", "choose_fix", "blank_hint", "menu", "save", "saved", "save_failed", "to_title",
	"new_game", "confirm_new_game", "yes_new_game", "no", "save_summary", "warn_save_restored",
	"warn_save_lost", "warn_save_too_new", "save_read_only",
	"prog_run", "prog_skip", "prog_delete", "prog_count", "prog_hint", "prog_bump", "prog_nothing",
	"prog_too_many", "prog_not_at_goal", "prog_keys_left", "prog_too_many_blocks", "prog_invalid",
	"prog_wrong_value", "prog_on_map", "prog_map", "prog_condition", "prog_done", "prog_back", "prog_too_big", "prog_no_one", "prog_missing", "prog_wrong_delivery", "prog_call_in_def", "prog_for_in_def", "prog_unused", "prog_yes", "prog_no",
	"duel_program", "duel_hint", "duel_flee", "duel_you", "duel_level", "duel_start", "duel_you_hit", "duel_rival_hit",
	"duel_wrong", "duel_hint_text", "duel_won", "duel_level_up", "duel_seal", "duel_lost", "duel_no_flee",
	"menu_seals", "menu_achievements", "menu_journal", "journey_back", "journey_locked", "seal_number",
	"ach_notice", "journal_notice"]
const MAX_UI_TEXT := 80
const MANIFEST_FIELDS := ["schema_version", "content_version", "regions", "dialogues"]

## Regra text_in_code: chamadas cujas strings são mensagens técnicas, não texto do jogo.
const TECH_CALLS := ["push_error(", "push_warning(", "print(", "printerr(", "print_debug(",
	"_log(", "_fail(", "_err(", "invalid(", "assert("]
const TECH_MARKER := "# texto técnico"
## Bloco inteiro (ex.: JavaScript em várias linhas): entre estas duas linhas de comentário.
const TECH_BLOCK_START := "# texto técnico: início"  # texto técnico
const TECH_BLOCK_END := "# texto técnico: fim"  # texto técnico
const TEXT_MIN_WORDS := 3
## Cópia de texto do conteúdo em .gd/.tscn: textos com 12+ caracteres, pelos 24 primeiros.
const COPY_MIN_LENGTH := 12
const COPY_PREFIX := 24

## Todos os códigos de erro (cada um tem uma fixture em tests/fixtures/content/invalid/).
const CODES := ["bad_json", "bad_manifest", "schema_version", "bad_id", "duplicate_id",
	"unknown_type", "unknown_field", "missing_field", "bad_type", "bad_answer", "blank_count",
	"bad_points", "empty_text", "text_too_long", "bad_code", "missing_challenge",
	"bad_dialogue", "bad_map", "text_in_code", "bad_program", "bad_duel", "bad_event", "bad_journey", "bad_curriculum"]

var errors: Array = []

var _id_regex := RegEx.create_from_string(CHALLENGE_ID_PATTERN)


# ---------------------------------------------------------------- conjunto

## Verifica tudo o que vier no bundle. [param sprite_exists] recebe o id de um
## sprite e devolve bool (padrão: existe a folha em assets/art/characters/).
func lint_bundle(bundle: Dictionary, sprite_exists: Callable = Callable()) -> Array:
	errors = []
	if not sprite_exists.is_valid():
		sprite_exists = func(id: String) -> bool: return ResourceLoader.exists(CharacterFrames.sheet_path(id))
	var regions: Dictionary = bundle.get("regions", {})
	var dialogues: Dictionary = bundle.get("dialogues", {})
	var maps: Dictionary = bundle.get("maps", {})
	var duels := {}  # id → duelo válido (Módulo 9)

	if bundle.has("manifest"):
		_check_manifest(bundle["manifest"], regions, dialogues)

	var seen := {}  # id do desafio → tipo
	var difficulty := {}  # id do desafio → dificuldade (tamanho mínimo do duelo, Módulo 10c)
	var full := {}  # id do desafio → desafio válido (currículo, Módulo 11)
	var texts := []  # textos do conteúdo (para achar cópias em .gd/.tscn)
	for name in regions:
		var where := "regions/%s.json" % [name]
		var region = regions[name]
		if not region is Dictionary:
			_err("bad_json", where, "JSON inválido ou não é um objeto")
			continue
		for c in check_region(region, where, str(name)):
			texts.append(c["prompt"])
			texts.append(c["explanation"])
			texts.append_array(c["hints"])
			var cid := str(c.get("id", ""))
			if seen.has(cid):
				_err("duplicate_id", where, "id '%s' repetido" % [cid])
			else:
				seen[cid] = str(c.get("type", ""))
				difficulty[cid] = int(c.get("difficulty", 1))
				full[cid] = c

	var runners := {}  # arquivo de diálogo → DialogueRunner válido
	for name in dialogues:
		var where := "dialogues/%s.json" % [name]
		var d = dialogues[name]
		if not d is Dictionary:
			_err("bad_json", where, "JSON inválido ou não é um objeto")
			continue
		var r := _check_dialogue_file(d, where, seen, sprite_exists)
		if r != null:
			runners[str(name)] = r
			for variants in r.dialogues.values():
				for v in variants:
					for line in v["lines"]:
						texts.append(line["text"])

	if bundle.has("duels"):
		duels = _check_duels(bundle["duels"], seen, sprite_exists, texts)
		_check_duel_challenges(bundle, duels, difficulty)
	var duel_users := {}  # id do duelo → quantos NPCs usam
	for id in maps:
		var m = maps[id]
		var where := "maps/%s.json" % [id]
		if not m is Dictionary:
			_err("bad_json", where, "JSON inválido ou não é um objeto")
			continue
		_check_map(m, where, maps, runners, bundle.has("dialogues"), sprite_exists, duels if bundle.has("duels") else null, duel_users)
	for id in duels:
		if duel_users.get(id, 0) != 1 and not maps.is_empty():
			_err("bad_duel", "duels.json", "%s: o duelo precisa de exatamente um NPC num mapa (tem %d)" % [id, duel_users.get(id, 0)])

	if bundle.has("events"):
		_check_events(bundle["events"], maps, runners, duels)

	if bundle.has("journey") or bundle.has("achievements") or bundle.has("journal"):
		# Desafios de duelo não contam como feitos (só os dos terminais ligam done.).
		var playable := seen.duplicate()
		for id in duels:
			for c in duels[id]["challenges"]:
				playable.erase(str(c))
		_check_journey(bundle, playable, texts)

	if bundle.has("curriculum"):
		_check_curriculum(bundle["curriculum"], full, duels)

	if bundle.has("ui"):
		check_ui(bundle["ui"], sprite_exists)

	var sources: Dictionary = bundle.get("sources", {})
	for path in sources:
		var code := str(sources[path])
		if str(path).ends_with(".gd"):
			check_source(code, str(path))
		check_copies(code, str(path), texts)
	return errors


## Monta o bundle com os arquivos reais do jogo (manifesto, regiões, diálogos,
## mapas e scripts). Usado pela ferramenta de CI e pelo teste de conteúdo real.
static func load_project() -> Dictionary:
	var bundle := {
		"manifest": _read_json(CONTENT_ROOT + "manifest.json"),
		"regions": _read_dir(CONTENT_ROOT + "regions/"),
		"dialogues": _read_dir(CONTENT_ROOT + "dialogues/"),
		"ui": _read_json(CONTENT_ROOT + "ui.json"),
		"duels": _read_json(CONTENT_ROOT + "duels.json"),
		"events": _read_json(CONTENT_ROOT + "events.json"),
		"journey": _read_json(CONTENT_ROOT + "journey.json"),
		"achievements": _read_json(CONTENT_ROOT + "achievements.json"),
		"journal": _read_json(CONTENT_ROOT + "journal.json"),
		"curriculum": _read_json(CONTENT_ROOT + "curriculum.json"),
		"maps": {},
		"sources": {},
	}
	for sub in DirAccess.get_directories_at(MAPS_ROOT):
		var path := MAPS_ROOT.path_join(sub).path_join(sub + ".json")
		if FileAccess.file_exists(path):
			bundle["maps"][sub] = _read_json(path)
	_collect_sources("res://", bundle["sources"])
	return bundle


## Texto legível de um erro.
static func format(e: Dictionary) -> String:
	return "[%s] %s: %s" % [e["code"], e["where"], e["message"]]


# ---------------------------------------------------------------- regiões

## Verifica uma região; devolve os desafios válidos (ContentDB indexa só esses).
func check_region(region: Dictionary, where: String, file_name: String = "") -> Array:
	var valid := []
	if not region.has("schema_version"):
		_err("schema_version", where, "'schema_version' ausente")
		return valid
	if not is_int(region["schema_version"]) or int(region["schema_version"]) != SCHEMA_VERSION:
		_err("schema_version", where, "'schema_version' %s não suportado (esperado %d)" % [region["schema_version"], SCHEMA_VERSION])
		return valid
	_unknown_fields(region, REGION_FIELDS, where)
	var rid := str(region.get("region", ""))
	if not MapData.is_valid_id(rid):
		_err("bad_id", where, "'region' inválido: '%s'" % [rid])
		return valid
	if not file_name.is_empty() and rid != file_name:
		_err("bad_id", where, "'region' '%s' diferente do nome do arquivo '%s'" % [rid, file_name])
		return valid
	if region.has("name"):
		_text(region["name"], 40, where, "name")
	var list = region.get("challenges")
	if not list is Array or list.is_empty():
		_err("missing_field", where, "'challenges' ausente ou vazio")
		return valid
	for i in list.size():
		var c = list[i]
		var cwhere := "%s #%d" % [where, i]
		if not c is Dictionary:
			_err("bad_type", cwhere, "desafio deve ser um objeto")
			continue
		if check_challenge(c, rid, cwhere):
			valid.append(c)
	return valid


## Verifica um desafio; devolve true se não houve erro.
func check_challenge(c: Dictionary, region_id: String, where: String) -> bool:
	var before := errors.size()
	var cid := str(c.get("id", ""))
	if not cid.is_empty():
		where = "%s (%s)" % [where, cid]

	for f in COMMON_FIELDS:
		if not c.has(f):
			_err("missing_field", where, "campo obrigatório '%s' ausente" % [f])
	if errors.size() > before:
		return false

	var type := str(c["type"])
	if not type in TYPES:
		_err("unknown_type", where, "tipo desconhecido '%s'" % [type])
		return false

	# id e linguagem
	var language := str(c["language"])
	if not LANGUAGES.has(language):
		_err("bad_type", where, "'language' desconhecida '%s'" % [language])
	if _id_regex.search(cid) == null:
		_err("bad_id", where, "id fora do padrão <lingua>.<regiao>.<conceito>.<nnn>: '%s'" % [cid])
	else:
		var parts := cid.split(".")
		if LANGUAGES.has(language) and parts[0] != LANGUAGES[language]:
			_err("bad_id", where, "prefixo '%s' não combina com a linguagem '%s' (esperado '%s')" % [parts[0], language, LANGUAGES[language]])
		if not region_id.is_empty() and parts[1] != region_id:
			_err("bad_id", where, "o id deve começar com '<lingua>.%s.'" % [region_id])

	# números e booleanos
	if not is_int(c["rev"]) or int(c["rev"]) < 1:
		_err("bad_type", where, "'rev' deve ser inteiro ≥ 1")
	if not is_int(c["difficulty"]) or not POINTS.has(int(c["difficulty"])):
		_err("bad_type", where, "'difficulty' deve ser 1, 2 ou 3")
	elif not is_int(c["points"]) or int(c["points"]) != POINTS[int(c["difficulty"])]:
		_err("bad_points", where, "dificuldade %d vale %d pontos (veio %s)" % [int(c["difficulty"]), POINTS[int(c["difficulty"])], str(int(c["points"])) if is_int(c["points"]) else str(c["points"])])
	if not c["ranked"] is bool:
		_err("bad_type", where, "'ranked' deve ser true ou false")

	# textos
	var concepts = c["concepts"]
	if not concepts is Array or concepts.is_empty():
		_err("bad_type", where, "'concepts' deve ser uma lista não vazia")
	else:
		var seen := {}
		for k in concepts:
			if not k is String or not MapData.is_valid_id(k) or seen.has(k):
				_err("bad_type", where, "conceito inválido ou repetido: '%s'" % [k])
			seen[str(k)] = true
	_text(c["prompt"], MAX_PROMPT, where, "prompt")
	_text(c["explanation"], MAX_EXPLANATION, where, "explanation")
	var hints = c["hints"]
	if not hints is Array or hints.size() < 1 or hints.size() > 3:
		_err("bad_type", where, "'hints' deve ter de 1 a 3 dicas")
	else:
		for h in hints:
			_text(h, MAX_HINT, where, "hints")

	# campos do tipo
	var spec: Dictionary = TYPE_FIELDS[type]
	_unknown_fields(c, COMMON_FIELDS + spec["required"] + spec["optional"], where)
	var missing := false
	for f in spec["required"]:
		if not c.has(f):
			_err("missing_field", where, "'%s' exige o campo '%s'" % [type, f])
			missing = true
	if missing:
		return false
	if type == "build_program":
		_check_program(c, language, where)
		return errors.size() == before
	if not c["answer"] is Dictionary:
		_err("bad_type", where, "'answer' deve ser um objeto")
		return false
	match type:
		"multiple_choice", "predict_output":
			_check_choice(c, language, where)
		"fill_blanks":
			_check_fill_blanks(c, language, where)
		"order_lines":
			_check_order_lines(c, language, where)
		"find_bug":
			_check_find_bug(c, language, where)
	return errors.size() == before


func _check_choice(c: Dictionary, language: String, where: String) -> void:
	var answer: Dictionary = c["answer"]
	_unknown_fields(answer, ["option"], where + " answer")
	var ids := _items(c["options"], "options", 2, OPTION_IDS.size(), MAX_OPTION, where, true)
	if c.has("code"):
		_code(c["code"], language, where, true)
	if ids.is_empty():
		return
	if not answer.has("option"):
		_err("missing_field", where, "'answer.option' ausente")
	elif not str(answer["option"]) in ids:
		_err("bad_answer", where, "resposta '%s' não está entre as opções" % [answer["option"]])


func _check_fill_blanks(c: Dictionary, language: String, where: String) -> void:
	var answer: Dictionary = c["answer"]
	_unknown_fields(answer, ["blanks"], where + " answer")
	var code = c["code"]
	_code(code, language, where, true, true)
	var tokens := _items(c["tokens"], "tokens", 2, 12, MAX_TOKEN, where, false)
	var blanks = answer.get("blanks")
	if not blanks is Array or blanks.is_empty():
		_err("missing_field", where, "'answer.blanks' deve ser uma lista não vazia")
		return
	var holes := str(code).count(BLANK)
	if holes != blanks.size():
		_err("blank_count", where, "%d lacuna(s) %s no código e %d resposta(s)" % [holes, BLANK, blanks.size()])
	if tokens.is_empty():
		return
	var used := {}
	for b in blanks:
		if not str(b) in tokens:
			_err("bad_answer", where, "resposta '%s' não está entre os tokens" % [b])
		used[str(b)] = true
	if tokens.size() <= used.size():
		_err("bad_answer", where, "falta pelo menos um token a mais (distrator)")


func _check_order_lines(c: Dictionary, language: String, where: String) -> void:
	var answer: Dictionary = c["answer"]
	_unknown_fields(answer, ["order", "alternatives"], where + " answer")
	var ids := _code_lines(c["lines"], language, where)
	if ids.is_empty():
		return
	var order = answer.get("order")
	if not _is_permutation(order, ids):
		_err("bad_answer", where, "'answer.order' deve usar cada linha uma única vez")
		return
	var lines_by_id := {}
	for l in c["lines"]:
		lines_by_id[str(l["id"])] = str(l.get("text", ""))
	var program := PackedStringArray()
	for id in order:
		program.append(lines_by_id[str(id)])
	_balanced("\n".join(program), language, where)
	if answer.has("alternatives") and not answer["alternatives"] is Array:
		_err("bad_type", where, "'answer.alternatives' deve ser uma lista")
		return
	var seen := [order]
	for alt in answer.get("alternatives", []):
		if not _is_permutation(alt, ids):
			_err("bad_answer", where, "alternativa deve usar cada linha uma única vez")
		elif alt in seen:
			_err("bad_answer", where, "alternativa repetida")
		else:
			seen.append(alt)
	# Toda ordem possível sendo certa, o jogo começaria resolvido (auditoria M5B-05).
	var total := 1
	for i in range(2, ids.size() + 1):
		total *= i
	if seen.size() >= total:
		_err("bad_answer", where, "todas as ordens possíveis estão entre as certas: não há o que ordenar")


func _check_find_bug(c: Dictionary, language: String, where: String) -> void:
	var answer: Dictionary = c["answer"]
	_unknown_fields(answer, ["line", "fix"], where + " answer")
	var ids := _code_lines(c["lines"], language, where)
	if ids.is_empty():
		return
	if not answer.has("line"):
		_err("missing_field", where, "'answer.line' ausente")
	elif not str(answer["line"]) in ids:
		_err("bad_answer", where, "linha '%s' não existe" % [answer["line"]])
	if c.has("fixes"):
		var fixes := _items(c["fixes"], "fixes", 2, OPTION_IDS.size(), MAX_OPTION, where, true)
		if c["fixes"] is Array:
			for fx in c["fixes"]:
				if fx is Dictionary and fx.get("text") is String:
					_code(fx["text"], language, where, false)
		if not answer.has("fix"):
			_err("missing_field", where, "com 'fixes', 'answer.fix' é obrigatório")
		elif not fixes.is_empty() and not str(answer["fix"]) in fixes:
			_err("bad_answer", where, "conserto '%s' não está entre os 'fixes'" % [answer["fix"]])
	elif answer.has("fix"):
		_err("bad_answer", where, "'answer.fix' sem a lista 'fixes'")


## Montar o programa (Módulos 8a a 8c): paleta, limite, cenários e uma solução que
## o verificador RODA em todos os cenários: nunca sai um desafio impossível.
func _check_program(c: Dictionary, language: String, where: String) -> void:
	if language != "logica":
		_err("bad_type", where, "'build_program' só existe em lógica (pseudocódigo)")
		return
	if c["ranked"] is bool and c["ranked"]:
		_err("bad_type", where, "'build_program' usa ranked: false (não há ranking, ADR-018)")
	var blocks = c["blocks"]
	if not blocks is Array or blocks.is_empty():
		_err("bad_type", where, "'blocks' deve ser uma lista não vazia")
		return
	var seen := {}
	for b in blocks:
		if not b is String or not b in ProgramSim.BLOCKS or b in ProgramSim.PROC_BLOCKS or seen.has(b):
			_err("bad_type", where, "bloco desconhecido ou repetido em 'blocks': %s" % [b])
			return
		seen[b] = true
	var limit := 0
	if c.has("max_blocks"):
		if not is_int(c["max_blocks"]) or int(c["max_blocks"]) < 1 or int(c["max_blocks"]) > ProgramSim.MAX_NODES:
			_err("bad_type", where, "'max_blocks' deve ser inteiro de 1 a %d" % [ProgramSim.MAX_NODES])
			return
		limit = int(c["max_blocks"])
	# 8b: sensores e variáveis que o desafio libera.
	var sensors := _names(c.get("sensors", []), ProgramSim.SENSORS, ProgramSim.SENSORS.size(), "sensors", where)
	var variables := _names(c.get("variables", []), [], ProgramSim.MAX_VARIABLES, "variables", where)
	if sensors.has(null) or variables.has(null):
		return
	if ("se" in blocks or "enquanto" in blocks) and sensors.is_empty() and variables.is_empty():
		_err("bad_type", where, "'se' e 'enquanto' precisam de 'sensors' ou 'variables'")
		return
	if "atribuir" in blocks and variables.is_empty():
		_err("bad_type", where, "'atribuir' precisa de 'variables'")
		return
	# 8c: procedimentos (os nomes vêm do desafio) e a lista do para_cada.
	var procedures := _names(c.get("procedures", []), [], ProgramSim.MAX_PROCEDURES, "procedures", where)
	if procedures.has(null):
		return
	var loop: bool = "para_cada" in blocks
	if loop != c.has("list_name") or loop != c.has("item_name"):
		_err("bad_type", where, "'para_cada', 'list_name' e 'item_name' vêm juntos")
		return
	var item := ""
	if loop:
		var names := _names([c["list_name"], c["item_name"]], [], 2, "list_name/item_name", where)
		if names.has(null):
			return
		item = names[1]
	var all_names: Array = variables + procedures + ([c["list_name"], item] if loop else [])
	for n in all_names:
		if all_names.count(n) > 1:
			_err("bad_type", where, "nome usado duas vezes (variável, procedimento ou lista): %s" % [n])
			return
	var opts := {"procedures": procedures, "item": item}
	var width := ProgramSim.palette_width(PseudoLang.palette_labels(blocks, procedures, variables))
	if width > ProgramSim.MAX_PALETTE_WIDTH:
		_err("bad_type", where, "a paleta não cabe na tela: %d de %d px (menos blocos ou nomes mais curtos)" % [width, ProgramSim.MAX_PALETTE_WIDTH])
		return
	var scenarios = c["scenarios"]
	if not scenarios is Array or scenarios.is_empty() or scenarios.size() > 4:
		_err("bad_type", where, "'scenarios' deve ter de 1 a 4 cenários")
		return
	for i in scenarios.size():
		var s = scenarios[i]
		if s is Dictionary:
			_unknown_fields(s, ["rows", "facing", "expect", "list"], "%s cenário %d" % [where, i + 1])
		var parsed := ProgramSim.parse_scenario(s)
		if parsed.has("error"):
			_err("bad_program", where, "cenário %d: %s" % [i + 1, parsed["error"]])
			return
		for k in parsed["expect"]:
			if not k in variables:
				_err("bad_program", where, "cenário %d: 'expect' com variável não declarada: %s" % [i + 1, k])
				return
		if loop and not s.has("list"):
			_err("bad_program", where, "cenário %d: 'para_cada' precisa de 'list' em todos os cenários" % [i + 1])
			return
	var solution = c["solution"]
	var why := ProgramSim.check_program(solution, blocks, sensors, variables, opts)
	if not why.is_empty():
		_err("bad_program", where, "'solution' inválida: %s" % [why])
		return
	if limit > 0 and ProgramSim.count_blocks(solution) > limit:
		_err("bad_program", where, "a solução usa %d blocos (máximo %d)" % [ProgramSim.count_blocks(solution), limit])
		return
	var r := ProgramSim.run_all(solution, scenarios, variables, item)
	if r["reason"] != ProgramSim.OK:
		_err("bad_program", where, "a solução não cumpre o objetivo no cenário %d (%s)" % [int(r["scenario"]) + 1, r["reason"]])

# ---------------------------------------------------------------- partes

## Lista de {id, text}; devolve os ids (vazio se a lista for inválida).
func _items(list, field: String, min_n: int, max_n: int, max_len: int, where: String, letters: bool) -> Array:
	var ids := []
	var texts := {}
	if not list is Array or list.size() < min_n or list.size() > max_n:
		_err("bad_type", where, "'%s' deve ter de %d a %d itens" % [field, min_n, max_n])
		return []
	for item in list:
		if not item is Dictionary:
			_err("bad_type", where, "item de '%s' deve ser um objeto {id, text}" % [field])
			return []
		_unknown_fields(item, ["id", "text"], "%s %s" % [where, field])
		var id := str(item.get("id", ""))
		var ok := id in OPTION_IDS if letters else MapData.is_valid_id(id)
		if not ok or id in ids:
			_err("bad_id", where, "id '%s' inválido ou repetido em '%s'" % [id, field])
			return []
		ids.append(id)
		var text = item.get("text")
		_text(text, max_len, where, field)
		if text is String:
			# Compara o texto inteiro: em código, a indentação faz diferença (M4-R1).
			var key: String = text.strip_edges(false, true)
			if texts.has(key):
				_err("bad_answer", where, "texto repetido em '%s': '%s'" % [field, text])
			texts[key] = true
	return ids


## Linhas de código {id, text} (order_lines, find_bug); devolve os ids.
func _code_lines(list, language: String, where: String) -> Array:
	var ids := []
	if not list is Array or list.size() < 2 or list.size() > MAX_LINES:
		_err("bad_type", where, "'lines' deve ter de 2 a %d linhas" % [MAX_LINES])
		return []
	for item in list:
		if not item is Dictionary:
			_err("bad_type", where, "linha deve ser um objeto {id, text}")
			return []
		_unknown_fields(item, ["id", "text"], where + " lines")
		var id := str(item.get("id", ""))
		if not MapData.is_valid_id(id) or id in ids:
			_err("bad_id", where, "id de linha '%s' inválido ou repetido" % [id])
			return []
		ids.append(id)
		var text = item.get("text")
		if not text is String or text.strip_edges().is_empty():
			_err("empty_text", where, "linha '%s' vazia" % [id])
		else:
			_code(text, language, where, false)
	return ids


## Regras de código: sem tabulação, \r nem espaço no fim; indentação de 4 em 4;
## linhas curtas; com [param balance], parênteses/colchetes/chaves balanceados.
func _code(code, language: String, where: String, balance: bool, blanks_allowed := false) -> void:
	if not code is String:
		_err("bad_type", where, "código deve ser texto")
		return
	if code.strip_edges().is_empty():
		_err("empty_text", where, "'code' vazio")
		return
	if BLANK in code and not blanks_allowed:
		_err("bad_code", where, "lacuna %s só existe em 'fill_blanks'" % [BLANK])
	if "\t" in code:
		_err("bad_code", where, "código com tabulação (use 4 espaços)")
	if "\r" in code:
		_err("bad_code", where, "código com \\r (use só \\n)")
	var lines: PackedStringArray = code.split("\n")
	if lines.size() > MAX_CODE_LINES:
		_err("text_too_long", where, "código com mais de %d linhas" % [MAX_CODE_LINES])
	for line in lines:
		if line.length() > MAX_CODE_LINE:
			_err("text_too_long", where, "linha de código com mais de %d caracteres: '%s'" % [MAX_CODE_LINE, line.substr(0, 20)])
		if line != line.rstrip(" "):
			_err("bad_code", where, "espaço no fim da linha: '%s'" % [line.strip_edges()])
		var indent := line.length() - line.lstrip(" ").length()
		if indent % 4 != 0:
			_err("bad_code", where, "indentação de %d espaços (use múltiplos de 4): '%s'" % [indent, line.strip_edges()])
	if language == "logica":
		# Vale para toda linha de lógica, inclusive as do achar o bug (M5C-03, M5C-R1).
		for t: Dictionary in SyntaxTokenizer.tokenize(code, language)["tokens"]:
			if t["kind"] == SyntaxTokenizer.PUNCT and t["text"] == "'":
				_err("bad_code", where, "no pseudocódigo o texto vai entre aspas duplas (M5C-03)")
				break
	if balance:
		_balanced(code.replace(BLANK, "_"), language, where)


func _balanced(code: String, language: String, where: String) -> void:
	# O tokenizador do realce (Módulo 5c) entende comentário de bloco e texto de
	# várias linhas (M4-B4, M4-R4): parênteses dentro deles não contam.
	var r := SyntaxTokenizer.tokenize(code, language)
	if r["error"] == SyntaxTokenizer.ERR_STRING:
		var line: String = code.split("\n")[r["error_line"] - 1]
		_err("bad_code", where, "texto entre aspas sem fechar: '%s'" % [line.strip_edges()])
		return
	if r["error"] == SyntaxTokenizer.ERR_COMMENT:
		_err("bad_code", where, "comentário de bloco sem fechar")
		return
	var why := SyntaxTokenizer.check_balance(r["tokens"])
	if not why.is_empty():
		_err("bad_code", where, why)


func _text(value, max_len: int, where: String, field: String) -> void:
	if not value is String:
		_err("bad_type", where, "'%s' deve ser texto" % [field])
	elif value.strip_edges().is_empty():
		_err("empty_text", where, "'%s' vazio" % [field])
	elif value.length() > max_len:
		_err("text_too_long", where, "'%s' com %d caracteres (máximo %d)" % [field, value.length(), max_len])


func _unknown_fields(d: Dictionary, allowed: Array, where: String) -> void:
	for k in d:
		if not k in allowed:
			_err("unknown_field", where, "campo desconhecido '%s'" % [k])


# ---------------------------------------------------------------- manifesto

func _check_manifest(m, regions: Dictionary, dialogues: Dictionary) -> void:
	var where := "manifest.json"
	if not m is Dictionary:
		_err("bad_json", where, "JSON inválido ou não é um objeto")
		return
	if not m.has("schema_version"):
		_err("schema_version", where, "'schema_version' ausente")
	elif not is_int(m["schema_version"]) or int(m["schema_version"]) != SCHEMA_VERSION:
		_err("schema_version", where, "'schema_version' %s não suportado" % [m["schema_version"]])
	_unknown_fields(m, MANIFEST_FIELDS, where)
	if not is_int(m.get("content_version")) or int(m["content_version"]) < 1:
		_err("bad_manifest", where, "'content_version' deve ser inteiro ≥ 1")
	for key in ["regions", "dialogues"]:
		var listed = m.get(key)
		var present: Dictionary = regions if key == "regions" else dialogues
		if not listed is Array:
			_err("bad_manifest", where, "'%s' deve ser uma lista" % [key])
			continue
		for name in listed:
			if not present.has(str(name)):
				_err("bad_manifest", where, "'%s' lista '%s', que não existe" % [key, name])
		for name in present:
			if not name in listed:
				_err("bad_manifest", where, "%s/%s.json existe mas não está no manifesto" % [key, name])


# ---------------------------------------------------------------- textos da interface

## content/pt_BR/ui.json: rótulos e frases da interface (RNF-06) e quem fala as
## dicas. Chaves obrigatórias em UI_KEYS; textos curtos.
func check_ui(ui: Variant, sprite_exists: Callable) -> void:
	var where := "ui.json"
	if not ui is Dictionary:
		_err("bad_json", where, "JSON inválido ou não é um objeto")
		return
	_unknown_fields(ui, UI_KEYS + ["mentor"], where)
	for key in UI_KEYS:
		if not ui.has(key):
			_err("missing_field", where, "texto '%s' ausente" % [key])
		else:
			_text(ui[key], MAX_UI_TEXT, where, key)
	var mentor = ui.get("mentor")
	if not mentor is Dictionary or not mentor.get("name") is String or not mentor.get("sprite") is String:
		_err("missing_field", where, "'mentor' precisa de {name, sprite}")
		return
	_unknown_fields(mentor, ["name", "sprite"], where + " mentor")
	_text(mentor["name"], 40, where, "mentor.name")
	if not sprite_exists.call(mentor["sprite"]):
		_err("bad_dialogue", where, "sprite do mentor '%s' não existe" % [mentor["sprite"]])


# ---------------------------------------------------------------- diálogos

func _check_dialogue_file(d: Dictionary, where: String, challenges: Dictionary, sprite_exists: Callable) -> DialogueRunner:
	var r := DialogueRunner.parse(d)
	if not r.error.is_empty():
		_err("bad_dialogue", where, r.error)
		return null
	# Desafios citados (start_challenge, done, not_done) precisam existir.
	for id in r.dialogues:
		for v in r.dialogues[id]:
			var refs := []
			for key in ["done", "not_done"]:
				if v["if"].has(key):
					refs.append([key, v["if"][key]])
			for a in v["actions"]:
				if a.has("start_challenge"):
					refs.append(["start_challenge", a["start_challenge"]])
			for ref in refs:
				if not challenges.has(ref[1]):
					_err("missing_challenge", where, "diálogo '%s': %s aponta para '%s', que não existe" % [id, ref[0], ref[1]])
				elif ref[0] == "start_challenge" and not _SERVICE.SUPPORTED.has(challenges[ref[1]]):
					_err("missing_challenge", where, "diálogo '%s': start_challenge de '%s' (tipo %s), que ainda não tem tela no jogo" % [id, ref[1], challenges[ref[1]]])
	for id in r.speakers:
		var sprite: String = r.speakers[id]["sprite"]
		if not sprite.is_empty() and not sprite_exists.call(sprite):
			_err("bad_dialogue", where, "falante '%s' usa o sprite '%s', que não existe" % [id, sprite])
	return r


# ---------------------------------------------------------------- mapas

func _check_map(d: Dictionary, where: String, maps: Dictionary, runners: Dictionary, check_refs: bool,
		sprite_exists: Callable, duels: Variant = null, duel_users: Dictionary = {}) -> void:
	var m := MapData.parse(d)
	if not m.error.is_empty():
		_err("bad_map", where, m.error)
		return
	for npc in m.npcs:
		if npc["duel"].is_empty() or duels == null:
			continue
		var duel_id: String = npc["duel"]
		duel_users[duel_id] = duel_users.get(duel_id, 0) + 1
		if not duels.has(duel_id):
			_err("bad_map", where, "NPC '%s' usa o duelo '%s', que não existe" % [npc["id"], duel_id])
			continue
		if duels[duel_id]["sprite"] != npc["sprite"]:
			_err("bad_map", where, "NPC '%s': o sprite deve ser o do duelo (%s)" % [npc["id"], duels[duel_id]["sprite"]])
		if duels[duel_id]["kind"] == "rival" and not npc["facing_given"]:
			_err("bad_map", where, "NPC '%s': rival precisa de 'facing' (para onde ele olha)" % [npc["id"]])
	for door in m.doors:
		if maps.has(door["to"]):
			var target = maps[door["to"]]
			var spawns = target.get("spawns") if target is Dictionary else null
			if spawns is Dictionary and not spawns.has(door["spawn"]):
				_err("bad_map", where, "porta para '%s' usa o spawn '%s', que não existe lá" % [door["to"], door["spawn"]])
		else:
			_err("bad_map", where, "porta para o mapa '%s', que não existe" % [door["to"]])
	for npc in m.npcs:
		if not sprite_exists.call(npc["sprite"]):
			_err("bad_map", where, "NPC '%s' usa o sprite '%s', que não existe" % [npc["id"], npc["sprite"]])
	if m.dialogue_file.is_empty() or not check_refs:
		return
	if not runners.has(m.dialogue_file):
		_err("bad_map", where, "arquivo de diálogos '%s' inexistente ou inválido" % [m.dialogue_file])
		return
	var r: DialogueRunner = runners[m.dialogue_file]
	for npc in m.npcs:
		if npc["dialogue"].is_empty():
			continue
		if not r.has_dialogue(npc["dialogue"]):
			_err("bad_map", where, "NPC '%s' usa o diálogo '%s', que não existe" % [npc["id"], npc["dialogue"]])
	for door in m.doors:
		if not door["locked_dialogue"].is_empty() and not r.has_dialogue(door["locked_dialogue"]):
			_err("bad_map", where, "porta '%s' usa o diálogo '%s', que não existe" % [door["id"], door["locked_dialogue"]])
	for prop in m.props:
		if not r.has_dialogue(prop["dialogue"]):
			_err("bad_map", where, "objeto '%s' usa o diálogo '%s', que não existe" % [prop["id"], prop["dialogue"]])


# ---------------------------------------------------------------- código

## Regra text_in_code (M3-02): frase em string literal de um .gd. Texto do jogo
## mora em content/. Passam: comentários, strings de linhas que chamam uma das
## TECH_CALLS (mensagens técnicas, a chamada precisa estar no código, não num
## comentário nem dentro de string), linhas com TECH_MARKER e blocos entre
## TECH_BLOCK_START e TECH_BLOCK_END. Strings """multilinha""" também contam.
func check_source(code: String, where: String) -> void:
	var lines := code.split("\n")
	var in_block := 0       # linha onde o bloco técnico abriu (0 = fora)
	var triple_start := 0   # linha onde a string """ abriu (0 = fora)
	var triple_text := ""
	var triple_exempt := false
	for idx in lines.size():
		var n := idx + 1
		var line: String = lines[idx]
		if triple_start > 0:
			var close := line.find("\"\"\"")
			if close < 0:
				triple_text += " " + line
				continue
			triple_text += " " + line.substr(0, close)
			if not triple_exempt and _word_count(triple_text) >= TEXT_MIN_WORDS:
				_text_error(where, triple_start, triple_text)
			triple_start = 0
			line = line.substr(close + 3)
		var stripped := line.strip_edges()
		if stripped.begins_with(TECH_BLOCK_START):
			in_block = n
		elif stripped.begins_with(TECH_BLOCK_END):
			in_block = 0
		if in_block > 0:
			continue
		var parts := _split_line(line)
		var exempt: bool = TECH_MARKER in parts["comment"] or _tech_regex().search(parts["code"]) != null
		if parts["open_triple"] != null:
			triple_start = n
			triple_text = parts["open_triple"]
			triple_exempt = exempt
		if exempt:
			continue
		for s in parts["literals"]:
			if _word_count(s) >= TEXT_MIN_WORDS:
				_text_error(where, n, s)
	if in_block > 0:
		_err("text_in_code", "%s:%d" % [where, in_block], "'%s' sem '%s' (o resto do arquivo ficaria sem verificação)" % [TECH_BLOCK_START, TECH_BLOCK_END])
	if triple_start > 0:
		_err("text_in_code", "%s:%d" % [where, triple_start], "string com três aspas sem fechar")


## Cópia de texto do conteúdo (fala, enunciado, dica...) dentro de .gd ou .tscn.
func check_copies(code: String, where: String, texts: Array) -> void:
	for t: String in texts:
		if t.length() >= COPY_MIN_LENGTH and code.contains(t.substr(0, COPY_PREFIX)):
			_err("text_in_code", where, "cópia de texto do conteúdo: \"%s\"" % [t.substr(0, COPY_PREFIX)])


func _text_error(where: String, n: int, s: String) -> void:
	_err("text_in_code", "%s:%d" % [where, n], "frase no código (mova para content/): \"%s\"" % [s.strip_edges().substr(0, 40)])


## Separa uma linha de GDScript em: "literals" (strings de aspas simples ou
## duplas), "code" (o resto, sem strings nem comentário), "comment" e
## "open_triple" (texto depois de um """ que não fecha na linha, ou null).
static func _split_line(line: String) -> Dictionary:
	var out := {"literals": [], "code": "", "comment": "", "open_triple": null}
	var quote := ""
	var current := ""
	var i := 0
	while i < line.length():
		var ch := line[i]
		if quote.is_empty():
			if line.substr(i, 3) == "\"\"\"":
				var close := line.find("\"\"\"", i + 3)
				if close < 0:
					out["open_triple"] = line.substr(i + 3)
					return out
				out["literals"].append(line.substr(i + 3, close - i - 3))
				i = close + 3
				continue
			if ch == "#":
				out["comment"] = line.substr(i)
				break
			if ch == "\"" or ch == "'":
				quote = ch
				current = ""
			else:
				out["code"] += ch
		elif ch == "\\" and i + 1 < line.length():
			current += line[i + 1]
			i += 1
		elif ch == quote:
			out["literals"].append(current)
			quote = ""
		else:
			current += ch
		i += 1
	return out


static var _tech_re: RegEx
static var _letter_re: RegEx


static func _tech_regex() -> RegEx:
	if _tech_re == null:
		var names := PackedStringArray(TECH_CALLS.map(func(c: String) -> String: return c.trim_suffix("(")))
		_tech_re = RegEx.create_from_string("(?<![A-Za-z0-9_])(%s)\\s*\\(" % ["|".join(names)])
	return _tech_re


## Palavras com pelo menos 2 letras ("%s" e "%d" não contam).
static func _word_count(s: String) -> int:
	if _letter_re == null:
		_letter_re = RegEx.create_from_string("\\p{L}")
	var n := 0
	for w in s.split(" ", false):
		if _letter_re.search_all(w).size() >= 2:
			n += 1
	return n


# ---------------------------------------------------------------- auxiliares

func _err(code: String, where: String, message: String) -> void:
	assert(code in CODES, "código de erro sem cadastro: " + code)
	errors.append({"code": code, "where": where, "message": message})


static func is_int(v) -> bool:
	if v is int:
		return true
	return v is float and is_finite(v) and v == floorf(v)


static func _is_permutation(list, ids: Array) -> bool:
	if not list is Array or list.size() != ids.size():
		return false
	var seen := {}
	for x in list:
		var s := str(x)
		if not s in ids or seen.has(s):
			return false
		seen[s] = true
	return true


static func _read_json(path: String) -> Variant:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return null
	return JSON.parse_string(text)


static func _read_dir(dir: String) -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			out[f.get_basename()] = _read_json(dir + f)
	return out


static func _collect_sources(dir: String, out: Dictionary) -> void:
	for sub in DirAccess.get_directories_at(dir):
		if sub in ["addons", "tests", "build"] or sub.begins_with("."):
			continue
		_collect_sources(dir.path_join(sub), out)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") or f.ends_with(".tscn"):
			var path := dir.path_join(f)
			out[path] = FileAccess.get_file_as_string(path)


## Lista de nomes sem repetir (sensores ou variáveis). Devolve a lista, ou [null]
## com o erro já registrado. [param known] vazio = nome de variável livre.
func _names(list: Variant, known: Array, max_n: int, field: String, where: String) -> Array:
	if not list is Array or list.size() > max_n:
		_err("bad_type", where, "'%s' deve ser uma lista com até %d nomes" % [field, max_n])
		return [null]
	var out := []
	for n in list:
		var ok: bool = n is String and not n in out
		if ok and not known.is_empty():
			ok = n in known
		elif ok:
			ok = VARIABLE_NAME.search(n) != null and not n in PseudoLang.KEYWORDS and not n in PseudoLang.COMMANDS
		if not ok:
			_err("bad_type", where, "nome inválido ou repetido em '%s': %s" % [field, n])
			return [null]
		out.append(n)
	return out


# ---------------------------------------------------------------- duelos

## Confere events.json (Módulo 10a) contra os mapas e os diálogos.
func _check_events(data: Variant, maps: Dictionary, runners: Dictionary, duels: Dictionary) -> void:
	var parsed_maps := {}
	for id in maps:
		if maps[id] is Dictionary:
			var m := MapData.parse(maps[id])
			if m.error.is_empty():
				parsed_maps[str(id)] = m
	var parsed := EventData.parse(data, parsed_maps, runners, duels.keys())
	for e in parsed["errors"]:
		_err("bad_event", "events.json", "%s: %s" % [e["id"], e["message"]])



## Confere journey.json, achievements.json e journal.json (Módulo 10b). O exemplo
## do diário passa pelas mesmas regras do código de um desafio de lógica.
func _check_journey(bundle: Dictionary, seen: Dictionary, texts: Array) -> void:
	var parsed := JourneyData.parse(bundle.get("journey"), bundle.get("achievements"),
		bundle.get("journal"), func(id: String) -> bool: return seen.has(id))
	for e in parsed["errors"]:
		_err("bad_journey", e["where"], e["message"])
	var produced := _produced_flags(bundle, seen)
	var check_flag := func(where: String, f: String) -> void:
		if not produced.has(f):
			_err("bad_journey", where, "nenhum conteúdo liga a flag '%s' (a condição nunca vale)" % [f])
	for a in parsed["achievements"]:
		if a["when"].has("flag"):
			check_flag.call("achievements.json %s" % [a["id"]], str(a["when"]["flag"]))
		if a["when"].has("challenges") and not seen.is_empty() and int(a["when"]["challenges"]) > seen.size():
			_err("bad_journey", "achievements.json %s" % [a["id"]], "pede %d desafios, mas o conteúdo tem %d" % [int(a["when"]["challenges"]), seen.size()])
	for e in parsed["journal"]:
		if e["if"].has("flag"):
			check_flag.call("journal.json %s" % [e["id"]], str(e["if"]["flag"]))
	for s in parsed["seals"]:
		texts.append(s["name"])  # o conceito é uma palavra solta (aparece em comentários)
	for a in parsed["achievements"]:
		texts.append_array([a["name"], a["description"]])
	for e in parsed["journal"]:
		texts.append(e["text"])  # o título é o nome do conceito
		var before := errors.size()
		_code(e["example"], "logica", "journal.json %s" % [e["id"]], true)
		var tok := SyntaxTokenizer.tokenize(e["example"], "logica")
		if not str(tok["error"]).is_empty():
			_err("bad_journey", "journal.json %s" % [e["id"]], "o exemplo não passa no realce: %s" % [tok["error"]])
		for i in range(before, errors.size()):
			errors[i]["code"] = "bad_journey"

## Confere duels.json (Módulo 9); devolve os duelos válidos.
func _check_duels(data: Variant, seen: Dictionary, sprite_exists: Callable, texts: Array) -> Dictionary:
	var type_of := func(id: String) -> String: return str(seen.get(id, ""))
	var parsed := DuelData.parse(data, type_of, _SERVICE.SUPPORTED.keys())
	for e in parsed["errors"]:
		_err("bad_duel", "duels.json", "%s: %s" % [e["id"], e["message"]])
	var ok := {}
	for id in parsed["duels"]:
		var d: Dictionary = parsed["duels"][id]
		if not sprite_exists.call(str(d["sprite"])):
			_err("bad_duel", "duels.json", "%s: o sprite '%s' não existe" % [id, d["sprite"]])
			continue
		for k in DuelData.TEXTS:
			texts.append(d[k])
		ok[id] = d
	return ok


## Flags que algum conteúdo liga (Módulo 10b, M10B-02): os "set_flag" de diálogos,
## eventos, duelos e mapas, mais as que o jogo liga sozinho (cena feita, duelo
## vencido, Selo, porta aberta, desafio feito).
static func _produced_flags(bundle: Dictionary, challenges: Dictionary) -> Dictionary:
	var out := {}
	for key in ["dialogues", "events", "duels", "maps"]:
		_collect_key(bundle.get(key), "set_flag", out)
	var events = bundle.get("events")
	if events is Dictionary and events.get("events") is Array:
		for ev in events["events"]:
			if ev is Dictionary:
				out[EventData.DONE_PREFIX + str(ev.get("id", ""))] = true
	var duels = bundle.get("duels")
	if duels is Dictionary and duels.get("duels") is Array:
		for d in duels["duels"]:
			if d is Dictionary:
				out[DuelData.won_flag(str(d.get("id", "")))] = true
	for n in range(1, JourneyData.SEAL_COUNT + 1):
		out[DuelData.seal_flag(n)] = true
	var maps: Dictionary = bundle.get("maps", {})
	for id in maps:
		var m = maps[id]
		if m is Dictionary and m.get("doors") is Array:
			for door in m["doors"]:
				if door is Dictionary and door.has("id"):
					out[GameState.DOOR_PREFIX + str(door["id"])] = true
	for cid in challenges:
		out[DialogueRunner.DONE_PREFIX + str(cid)] = true
	return out


## Desafios próprios por duelo (Módulo 10c): um desafio de duelo não pode estar
## num terminal (start_challenge de diálogo; cena não abre desafio) nem em outro duelo, e cada
## duelo tem desafios suficientes para uma luta não repetir nenhum.
func _check_duel_challenges(bundle: Dictionary, duels: Dictionary, difficulty: Dictionary) -> void:
	var terminals := {}
	_collect_key(bundle.get("dialogues"), "start_challenge", terminals)
	var owner := {}  # desafio → duelo
	for id in duels:
		var d: Dictionary = duels[id]
		var lowest := 99
		for c in d["challenges"]:
			var cid := str(c)
			lowest = mini(lowest, int(difficulty.get(cid, 1)))
			if terminals.has(cid):
				_err("bad_duel", "duels.json", "%s: o desafio '%s' também está num terminal (o desafio de duelo é só do duelo)" % [id, cid])
			if owner.has(cid):
				_err("bad_duel", "duels.json", "%s: o desafio '%s' já é do duelo %s" % [id, cid, owner[cid]])
			else:
				owner[cid] = id
		var need := DuelRules.min_challenges(int(d["energy"]), lowest)
		if d["challenges"].size() < need:
			_err("bad_duel", "duels.json", "%s: precisa de pelo menos %d desafios para a luta não repetir (tem %d)" % [id, need, d["challenges"].size()])


static func _collect_key(v: Variant, key: String, out: Dictionary) -> void:
	if v is Dictionary:
		for k in v:
			if k == key and v[k] is String:
				out[v[k]] = true
			else:
				_collect_key(v[k], key, out)
	elif v is Array:
		for x in v:
			_collect_key(x, key, out)


## Currículo (Módulo 11, ADR-019): formato do curriculum.json e as regras
## pedagógicas na ordem da jornada (código bad_curriculum).
func _check_curriculum(data: Variant, challenges: Dictionary, duels: Dictionary) -> void:
	var parsed := CurriculumData.parse(data)
	var guardians := {}
	for id in duels:
		if duels[id]["kind"] == "guardian":
			guardians[id] = {"seal": int(duels[id]["seal"]), "challenges": duels[id]["challenges"]}
	for e in parsed["errors"] + CurriculumData.check(parsed, challenges, guardians):
		_err("bad_curriculum", e["where"], e["message"])
