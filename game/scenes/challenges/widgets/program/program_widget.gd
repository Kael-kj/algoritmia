class_name ProgramWidget
extends ChallengeWidget
## Montar o programa (Módulos 8a a 8c, RF-25): o aluno monta um programa de
## blocos, aperta Rodar e vê o herói executar na grade. Vale qualquer programa
## que cumpra o objetivo em todos os cenários (ProgramValidator).
## - Tocar num bloco da paleta insere depois da linha escolhida (ou no fim). Com a
##   linha de um "repita", "se" ou "enquanto" escolhida, entra no começo do corpo;
##   com "senão", no começo do senão; com "fim", depois do bloco.
## - Arrastar um bloco da paleta até uma linha insere como se ela estivesse escolhida;
##   solto fora das linhas, vai para o fim.
## - Botões na própria linha: número do repita (2..9), "Condição" (abre o painel
##   de condição), "senão" (liga e desliga o senão) e o valor da atribuição.
## - Rodar anima os passos e acende a linha que está rodando; num teste de
##   condição, a linha fica verde (sim) ou vermelha (não). Durante a animação,
##   Rodar vira Pular. No fim, a resposta vai para a tela validar (answered).
## - Procedimentos (8c): cada um já vem definido no topo ("definir contornar / fim"),
##   sem poder ser apagado; o aluno enche o corpo e usa o bloco de chamada. Na
##   animação, a execução entra nas linhas da definição e volta.
## - Listas (8c): "para cada"; o número do repita dentro dele oferece também a
##   variável do laço. A grade mostra "recebido/pedido" em cada NPC da fila.

const GRID := preload("res://scenes/challenges/widgets/program/program_grid.gd")
const INDENT := "    "
## Linhas do programa sempre à vista (a lista rola além disso).
const VISIBLE_LINES := 3
## Mais botões que isto (com Apagar e Rodar): a paleta passa a ter 2 linhas.
const ONE_ROW_MAX := 7
## Valores do botão da atribuição: 0..9, depois +1 e -1.
const ASSIGN_CHOICES := 12
## Paleta em 2 linhas (compacta): botões mais baixos, grade menor e 2 linhas do
## programa à vista, para tudo caber na tela sem rolar.
## 37 px × 1,30 (pior escala medida, Safari com barras: M5A-04) ≈ 48 pt.
const COMPACT_BUTTON := 37
const COMPACT_GRID_H := 96.0
## Com condição ou variável, a linha de estado ("moedas = 2", "sim") fica embaixo da
## grade: a grade encolhe mais.
const COMPACT_GRID_H_VARS := 66.0
## Altura da linha de estado embaixo da grade (texto + separação).
const STATUS_H := 26.0  # rótulo 16 + separação 2 + folga das bordas do quadro 8
## Altura lógica mínima da tela (paisagem 16:9 ou mais larga).
const MIN_VIEW_H := 270.0
const COMPACT_LINES := 2

## Programa em montagem (mesmo formato da "solution").
var program: Array = []
## Linhas mostradas: {"list": Array (lista que contém o bloco), "block": Dictionary,
## "kind": "block" | "else" | "end", "depth": int, "in_for": bool (dentro do para_cada)}.
var lines: Array = []
## Linha escolhida (-1 = nenhuma: insere no fim).
var selected := -1
## Linha acesa durante a animação (-1 = nenhuma) e o resultado do teste nela.
var running := -1
var running_test := ""
## Cenário mostrado na grade (vários cenários: botão Mapa).
var shown := 0
## Linha cujo "se"/"enquanto" está com o painel de condição aberto (-1 = fechado).
var editing := -1

var grid: ProgramGrid
var scenarios: Array = []
var sensors: Array = []
var variables: Array = []
var procedures: Array = []
## Lista do para_cada (8c): nome da lista e da variável do laço ("" = sem lista).
var list_name := ""
var item_name := ""
var count_label: Label
var status_label: Label
var map_button: Button
var run_button: Button
var delete_button: Button
## Ações na linha escolhida (8b): abrir o painel de condição e ligar o senão.
var cond_button: Button
var else_button: Button
var cond_panel: VBoxContainer
var _top: HBoxContainer
var _list: VBoxContainer
## Rolagem própria do programa, ao lado da grade: a grade fica sempre à vista.
var _scroll: ScrollContainer
var _rows: Array[Button] = []
var _dock: VBoxContainer
var _palette: Array[Button] = []
var _last_result: Dictionary = {}
var _pending_answer: Dictionary = {}
## Bloco arrastado da paleta e o botão de onde saiu (M8A-02).
var _drag_from: Dictionary = {}
var _drag_button: Control = null
## Painel de condição: as 2 partes ({"neg": bool, "atom": Dictionary}) e a ligação.
var _parts: Array = []
var _comb := ""
var _cond_label: Label
## Condição antes de abrir o painel (Voltar desfaz).
var _cond_before: Dictionary = {}
## Paleta em 2 linhas (muitos botões).
var compact := false
## Item da lista no passo mostrado (-1 = fora do para_cada).
var _item := -1


func _build() -> void:
	program = []
	selected = -1
	running = -1
	running_test = ""
	shown = 0
	editing = -1
	_last_result = {}
	scenarios = challenge["scenarios"]
	sensors = challenge.get("sensors", [])
	variables = challenge.get("variables", [])
	procedures = challenge.get("procedures", [])
	list_name = str(challenge.get("list_name", ""))
	item_name = str(challenge.get("item_name", ""))
	# Cada procedimento já vem definido no topo, vazio (8c).
	for p in procedures:
		program.append({"do": "definir", "name": p, "body": []})
	# Duas linhas também quando a linha única (blocos + ações) não caberia (M8C-02).
	compact = _palette_blocks().size() + _action_count() > ONE_ROW_MAX \
		or _one_row_width() > ProgramSim.MAX_PALETTE_WIDTH
	_top = HBoxContainer.new()
	_top.name = "Top"
	_top.add_theme_constant_override("separation", 6)
	add_child(_top)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 2)
	left.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_top.add_child(left)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", code_box())
	left.add_child(frame)
	grid = GRID.new()
	grid.name = "Grid"
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Os limites valem para 270 de altura (o mínimo, no celular). Numa tela mais
	# alta (tablet 16:10: 300), a sobra vai para a grade.
	var extra := 0.0
	if is_inside_tree():
		extra = maxf(0.0, get_viewport().get_visible_rect().size.y - MIN_VIEW_H)
	if compact:
		grid.max_h = (COMPACT_GRID_H_VARS if _has_status() else COMPACT_GRID_H) + extra
		grid.min_scale = 0.75
	elif _has_status():
		grid.max_h = ProgramGrid.MAX_H - STATUS_H + extra  # a linha de estado embaixo da grade
	grid.setup(_scenario(0))
	grid.step_started.connect(_on_step)
	grid.finished.connect(_on_finished)
	frame.add_child(grid)
	# Embaixo da grade: as variáveis e o sim/não do teste que está rodando.
	status_label = _small_label("Status")
	left.add_child(status_label)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 2)
	_top.add_child(right)
	count_label = _small_label("Count")
	right.add_child(count_label)
	_scroll = ScrollContainer.new()
	_scroll.name = "ProgramScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Pelo menos 3 linhas à vista (2 no compacto), mesmo ao lado de uma grade baixa.
	var n := COMPACT_LINES if compact else VISIBLE_LINES
	_scroll.custom_minimum_size.y = n * BUTTON_HEIGHT + (n - 1) * 2
	right.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.name = "Program"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	_scroll.add_child(_list)
	cond_panel = VBoxContainer.new()
	cond_panel.name = "CondPanel"
	cond_panel.add_theme_constant_override("separation", 2)
	cond_panel.visible = false
	add_child(cond_panel)
	_build_dock()
	_rebuild()
	_show_vars({})


func _small_label(n: String) -> Label:
	var l := Label.new()
	l.name = n
	l.add_theme_font_size_override("font_size", CODE_FONT_SIZE)
	l.add_theme_color_override("font_color", SyntaxTheme.DEFAULT)
	return l


func _scenario(i: int) -> Dictionary:
	return ProgramSim.parse_scenario(scenarios[i])


## Blocos da paleta: [bloco modelo, nome do botão].
func _palette_blocks() -> Array:
	var made := []
	for kind: String in ProgramSim.BLOCKS:
		if not kind in challenge["blocks"] or kind in ProgramSim.PROC_BLOCKS:
			continue
		match kind:
			"virar":
				made.append([{"do": "virar", "to": PseudoLang.LEFT}, "Block_virar_esquerda"])
				made.append([{"do": "virar", "to": PseudoLang.RIGHT}, "Block_virar_direita"])
			"repita":
				made.append([{"do": "repita", "times": 2, "body": []}, "Block_repita"])
			"se":
				made.append([{"do": "se", "cond": _default_atom(), "then": []}, "Block_se"])
			"enquanto":
				made.append([{"do": "enquanto", "cond": _default_atom(), "body": []}, "Block_enquanto"])
			"atribuir":
				if not variables.is_empty():
					made.append([{"do": "atribuir", "var": variables[0], "value": 0}, "Block_atribuir"])
			"para_cada":
				made.append([{"do": "para_cada", "body": []}, "Block_para_cada"])
			_:
				made.append([{"do": kind}, "Block_" + kind])
	for p in procedures:
		made.append([{"do": "chamar", "name": p}, "Block_call_" + str(p)])
	return made


func _has_cond() -> bool:
	return "se" in challenge["blocks"] or "enquanto" in challenge["blocks"]


## Botões de ação: Mapa (vários cenários), Condição e senão (agem na linha
## escolhida), Apagar e Rodar.
func _action_count() -> int:
	return 2 + int(_has_cond()) + int("se" in challenge["blocks"]) + int(challenge["scenarios"].size() > 1)


## Largura estimada da paleta numa linha só: os blocos e as ações juntos
## (mesma estimativa do verificador, ProgramSim.palette_width).
func _one_row_width() -> int:
	var labels: Array = PseudoLang.palette_labels(challenge["blocks"], procedures, variables)
	if scenarios.size() > 1:
		labels.append(ContentDB.text("prog_map") % [scenarios.size(), scenarios.size()])
	if _has_cond():
		labels.append(ContentDB.text("prog_condition"))
	if "se" in challenge["blocks"]:
		labels.append(PseudoLang.else_text())
	labels.append_array([ContentDB.text("prog_delete"), ContentDB.text("prog_run")])
	return ProgramSim.palette_width(labels)


func _build_dock() -> void:
	_dock = VBoxContainer.new()
	_dock.name = "ProgramDock"
	_dock.add_theme_constant_override("separation", 3)
	var made := _palette_blocks()
	var has_cond := _has_cond()
	var has_else: bool = "se" in challenge["blocks"]
	# Muitos botões: os blocos numa linha e as ações em outra.
	var two_rows := compact
	var rows: Array[HBoxContainer] = []
	for r in (2 if two_rows else 1):
		var h := HBoxContainer.new()
		h.name = "DockRow_%d" % r
		h.add_theme_constant_override("separation", 3)
		_dock.add_child(h)
		rows.append(h)
	_palette.clear()
	for m in made:
		var b: Dictionary = m[0]
		var btn := make_button(_palette_text(b), mono)
		btn.name = m[1]
		btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_palette.bind(b))
		if compact:
			btn.custom_minimum_size.y = COMPACT_BUTTON
		btn.set_drag_forwarding(_drag_block.bind(b, btn), Callable(), Callable())
		rows[0].add_child(btn)
		_palette.append(btn)
	cond_button = null
	else_button = null
	map_button = _action_button("Map", "", _on_map, rows[-1], two_rows)
	map_button.visible = scenarios.size() > 1
	if has_cond:
		cond_button = _action_button("Condition", ContentDB.text("prog_condition"), _on_cond, rows[-1], two_rows)
	if has_else:
		else_button = _action_button("Else", PseudoLang.else_text(), _on_else, rows[-1], two_rows)
	delete_button = _action_button("Delete", ContentDB.text("prog_delete"), _on_delete, rows[-1], two_rows)
	run_button = _action_button("Run", ContentDB.text("prog_run"), run, rows[-1], two_rows)


func _action_button(n: String, text: String, action: Callable, row: HBoxContainer, fill: bool) -> Button:
	var b := make_button(text)
	b.name = n
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if fill:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if compact:
		b.custom_minimum_size.y = COMPACT_BUTTON
	b.pressed.connect(action)
	row.add_child(b)
	return b


func _palette_text(b: Dictionary) -> String:
	return PseudoLang.palette_text(b)


## Condição inicial de um "se"/"enquanto" novo: o 1º sensor, ou a 1ª variável.
func _default_atom() -> Dictionary:
	var options := _atom_options()
	return options[0].duplicate() if not options.is_empty() else {"sense": "frente_livre"}


## Escolhas de cada parte da condição: os sensores e uma comparação por variável.
## Com o painel de uma linha dentro do para_cada (8c), também a variável do laço.
func _atom_options() -> Array:
	var out := []
	for s in sensors:
		out.append({"sense": s})
	var vars := variables.duplicate()
	if editing >= 0 and editing < lines.size() and lines[editing]["in_for"] and not item_name.is_empty():
		vars.append(item_name)
	for v in vars:
		out.append({"var": v, "op": "=", "value": 0})
	return out


## Nomes da lista e da variável do laço, para o texto do "para cada" (8c).
func _names() -> Dictionary:
	return {"list": list_name, "item": item_name}


func dock() -> Control:
	return _dock


func scroll_area() -> ScrollContainer:
	return _scroll


# --- montar ----------------------------------------------------------------------

func _flatten(list: Array, depth: int, in_for := false) -> void:
	for b: Dictionary in list:
		var line := {"list": list, "block": b, "kind": "block", "depth": depth, "in_for": in_for}
		lines.append(line)
		match b["do"]:
			"repita", "enquanto", "definir", "para_cada":
				_flatten(b["body"], depth + 1, in_for or b["do"] == "para_cada")
				lines.append(line.merged({"kind": "end"}, true))
			"se":
				_flatten(b["then"], depth + 1, in_for)
				if b.has("else"):
					lines.append(line.merged({"kind": "else"}, true))
					_flatten(b["else"], depth + 1, in_for)
				lines.append(line.merged({"kind": "end"}, true))


## Onde entra um bloco novo com a linha [param at] escolhida: [lista, índice].
func _slot(at: int) -> Array:
	if at < 0 or at >= lines.size():
		return [program, program.size()]
	var line: Dictionary = lines[at]
	var b: Dictionary = line["block"]
	match line["kind"]:
		"else":
			return [b["else"], 0]
		"block":
			match b["do"]:
				"repita", "enquanto", "definir", "para_cada":
					return [b["body"], 0]
				"se":
					return [b["then"], 0]
	return [line["list"], _index_in(line["list"], b) + 1]


static func _index_in(list: Array, b: Dictionary) -> int:
	for i in list.size():
		if is_same(list[i], b):
			return i
	return -1


## Insere uma cópia de [param b] com a linha [param at] escolhida (público para testes).
## Um "se"/"enquanto" novo já abre o painel de condição.
func insert(b: Dictionary, at: int = selected) -> void:
	if not _editable():
		return
	var slot := _slot(at)
	var block := b.duplicate(true)
	slot[0].insert(slot[1], block)
	_rebuild()
	selected = _line_of(block)
	_changed()
	_show_selected()
	if block["do"] in ["se", "enquanto"]:
		open_condition(selected)


## Escolhe a linha [param index]; tocar de novo desfaz (público para testes).
func select(index: int) -> void:
	if not _editable() or index < 0 or index >= lines.size():
		return
	selected = -1 if selected == index else index
	_refresh()


## Apaga a linha escolhida: o bloco sai com o que guarda ("fim" apaga o bloco);
## "senão" tira só o senão.
## A definição de um procedimento (8c) não sai: vem do desafio.
func delete_selected() -> void:
	if not _editable() or selected < 0 or selected >= lines.size():
		return
	var line: Dictionary = lines[selected]
	if line["block"]["do"] == "definir":
		return
	if line["kind"] == "else":
		line["block"].erase("else")
	else:
		var list: Array = line["list"]
		list.remove_at(_index_in(list, line["block"]))
	var keep := selected - 1
	_rebuild()
	selected = clampi(keep, -1, lines.size() - 1)
	_changed()


## Troca o número do repita da linha [param index]: 2 → 3 → … → 9 → 2; dentro do
## para_cada (8c), depois do 9 vem a variável do laço ("repita pedido vezes").
func cycle_times(index: int) -> void:
	var b := _block_of_line(index, "repita")
	if b.is_empty():
		return
	var choices := range(ProgramSim.MIN_TIMES, ProgramSim.MAX_TIMES + 1)
	if lines[index]["in_for"] and not item_name.is_empty():
		choices.append(item_name)
	b["times"] = choices[(choices.find(b["times"]) + 1) % choices.size()]
	_rebuild()
	_changed()


## Liga e desliga o senão do "se" da linha [param index].
## Na linha do se ou na linha senão (que então desliga o senão).
func toggle_else(index: int) -> void:
	var b := _if_of_line(index)
	if b.is_empty():
		return
	if b.has("else"):
		b.erase("else")
	else:
		b["else"] = []
	_rebuild()
	if b.has("else"):
		# Ligou: a linha "senão" fica escolhida e à vista (o próximo bloco entra nela).
		for i in lines.size():
			if is_same(lines[i]["block"], b) and lines[i]["kind"] == "else":
				selected = i
		_show_selected()
	_changed()


## Valor da atribuição da linha [param index]: 0 → 1 → … → 9 → +1 → -1 → 0.
func cycle_assign(index: int) -> void:
	var b := _block_of_line(index, "atribuir")
	if b.is_empty():
		return
	var k := _assign_choice(b)
	k = (k + 1) % ASSIGN_CHOICES
	b.erase("value")
	b.erase("add")
	if k <= ProgramSim.MAX_VALUE:
		b["value"] = k
	else:
		b["add"] = 1 if k == ProgramSim.MAX_VALUE + 1 else -1
	_rebuild()
	_changed()


## Troca a variável da atribuição da linha [param index] (desafio com 2 variáveis).
func cycle_assign_var(index: int) -> void:
	var b := _block_of_line(index, "atribuir")
	if b.is_empty() or variables.size() < 2:
		return
	b["var"] = variables[(variables.find(b["var"]) + 1) % variables.size()]
	_rebuild()
	_changed()


static func _assign_choice(b: Dictionary) -> int:
	if b.has("add"):
		return ProgramSim.MAX_VALUE + (1 if int(b["add"]) > 0 else 2)
	return int(b.get("value", 0))


func _block_of_line(index: int, kind: String) -> Dictionary:
	if not _editable() or index < 0 or index >= lines.size() or lines[index]["kind"] != "block":
		return {}
	var b: Dictionary = lines[index]["block"]
	return b if b["do"] == kind else {}


## O se da linha [param index], se ela for a linha do se ou a linha senão.
func _if_of_line(index: int) -> Dictionary:
	if not _editable() or index < 0 or index >= lines.size() or lines[index]["kind"] == "end":
		return {}
	var b: Dictionary = lines[index]["block"]
	return b if b["do"] == "se" else {}


## Bloco da linha escolhida, se ela for a primeira linha dele (não "senão" nem "fim").
func _selected_block() -> Dictionary:
	if selected < 0 or selected >= lines.size() or lines[selected]["kind"] != "block":
		return {}
	return lines[selected]["block"]


func _line_of(block: Dictionary) -> int:
	for i in lines.size():
		if is_same(lines[i]["block"], block) and lines[i]["kind"] == "block":
			return i
	return -1


func _editable() -> bool:
	return not locked and not grid.is_playing()


func _changed() -> void:
	grid.setup(_scenario(shown))  # editou: o herói volta ao começo
	running = -1
	running_test = ""
	_item = -1
	_refresh()
	_show_vars({})  # editou: as variáveis voltam a 0
	changed.emit()


func _on_palette(b: Dictionary) -> void:
	if tap_allowed():
		insert(b)


func _on_line(index: int) -> void:
	if tap_allowed():
		select(index)


func _on_times(index: int) -> void:
	if tap_allowed():
		cycle_times(index)


func _on_else() -> void:
	if tap_allowed():
		toggle_else(selected)


func _on_assign(index: int) -> void:
	if tap_allowed():
		cycle_assign(index)


func _on_assign_var(index: int) -> void:
	if tap_allowed():
		cycle_assign_var(index)


func _on_cond() -> void:
	if tap_allowed():
		open_condition(selected)


func _on_delete() -> void:
	if tap_allowed():
		delete_selected()


## Mostra o próximo cenário na grade (desafio com vários).
func next_map() -> void:
	if not _editable() or scenarios.size() < 2:
		return
	shown = (shown + 1) % scenarios.size()
	_changed()


func _on_map() -> void:
	if tap_allowed():
		next_map()


# --- painel de condição ------------------------------------------------------------

## Abre o painel de condição do "se"/"enquanto" da linha [param index].
func open_condition(index: int) -> void:
	if not _editable() or index < 0 or index >= lines.size():
		return
	var b: Dictionary = lines[index]["block"]
	if lines[index]["kind"] != "block" or not b["do"] in ["se", "enquanto"]:
		return
	editing = index
	var c: Dictionary = b["cond"]
	_cond_before = c.duplicate(true)
	_comb = ""
	var terms := [c]
	for k in ["and", "or"]:
		if c.has(k):
			_comb = k
			terms = c[k]
	_parts = []
	for t: Dictionary in terms:
		_parts.append({"neg": t.has("not"), "atom": (t["not"] if t.has("not") else t).duplicate()})
	if _parts.size() < 2:
		_parts.append({"neg": false, "atom": _default_atom()})
	_build_cond_panel()
	_top.visible = false
	cond_panel.visible = true
	_show_palette(false)
	_refresh()


## Fecha o painel e desfaz o que mudou nele (Voltar).
func cancel_condition() -> void:
	if editing < 0:
		return
	lines[editing]["block"]["cond"] = _cond_before.duplicate(true)
	close_condition()


## Fecha o painel e guarda a condição (Pronto).
func close_condition() -> void:
	if editing < 0:
		return
	editing = -1
	cond_panel.visible = false
	_top.visible = true
	_show_palette(true)
	_rebuild()
	_changed()


func is_editing() -> bool:
	return editing >= 0


## Voltar com o painel de condição aberto: fecha só o painel, desfazendo (M8B-01).
func handle_back() -> bool:
	if is_editing():
		cancel_condition()
		return true
	return false


## Durante o painel, a paleta (parada) some: o painel ganha a altura de uma linha.
func _show_palette(on: bool) -> void:
	for b in _palette:
		b.visible = on


## A condição montada no painel.
func _panel_cond() -> Dictionary:
	var terms := []
	for p: Dictionary in _parts:
		terms.append({"not": p["atom"].duplicate()} if p["neg"] else p["atom"].duplicate())
	return terms[0] if _comb.is_empty() else {_comb: [terms[0], terms[1]]}


func _apply_panel() -> void:
	if editing < 0:
		return
	lines[editing]["block"]["cond"] = _panel_cond()
	_build_cond_panel()


func _build_cond_panel() -> void:
	for c in cond_panel.get_children():
		cond_panel.remove_child(c)
		c.queue_free()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 3)
	cond_panel.add_child(head)
	_cond_label = Label.new()
	_cond_label.name = "CondText"
	var text: String = PseudoLang.cond_text(_panel_cond())
	_cond_label.text = text
	_cond_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cond_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cond_label.add_theme_font_override("font", mono)
	_cond_label.add_theme_font_size_override("font_size", CODE_FONT_SIZE)
	head.add_child(_cond_label)
	colorize(_cond_label, syntax_tokens(text))
	head.add_child(_cond_button("Back", ContentDB.text("prog_back"), cancel_condition))
	var done := _cond_button("Done", ContentDB.text("prog_done"), close_condition)
	head.add_child(done)
	for i in 2:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		cond_panel.add_child(row)
		if i == 1:
			# texto técnico: início (e, ou e o traço são do pseudocódigo)
			var comb_text: String = {"": "—", "and": "e", "or": "ou"}[_comb]
			# texto técnico: fim
			var comb := _cond_button("Comb", comb_text, _cycle_comb)
			# Uma só escolha de parte: "frente livre ou frente livre" não faz sentido (M8B-04).
			comb.disabled = _atom_options().size() < 2
			row.add_child(comb)
			if _comb.is_empty():
				continue
		var p: Dictionary = _parts[i]
		var neg := _cond_button("Not_%d" % i, "não", _toggle_not.bind(i))
		if p["neg"]:
			mark(neg, "selected")
		row.add_child(neg)
		var a: Dictionary = p["atom"]
		var atom_text: String = PseudoLang.SENSOR_TEXT.get(a.get("sense", ""), str(a.get("var", "")))
		var atom := _cond_button("Atom_%d" % i, atom_text, _cycle_atom.bind(i))
		atom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(atom)
		if a.has("var"):
			row.add_child(_cond_button("Op_%d" % i, str(a["op"]), _cycle_op.bind(i)))
			row.add_child(_cond_button("Value_%d" % i, str(int(a["value"])), _cycle_value.bind(i)))


func _cond_button(n: String, text: String, action: Callable) -> Button:
	var b := make_button(text, mono)
	b.name = n
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.pressed.connect(func() -> void:
		if tap_allowed():
			action.call())
	return b


## Ligação entre as partes: nenhuma → e → ou → nenhuma (público para testes).
func _cycle_comb() -> void:
	_comb = {"": "and", "and": "or", "or": ""}[_comb]
	_apply_panel()


func _toggle_not(i: int) -> void:
	_parts[i]["neg"] = not _parts[i]["neg"]
	_apply_panel()


func _cycle_atom(i: int) -> void:
	var options := _atom_options()
	var a: Dictionary = _parts[i]["atom"]
	var at := 0
	for k in options.size():
		var o: Dictionary = options[k]
		if o.get("sense", "") == a.get("sense", "-") or o.get("var", "") == a.get("var", "-"):
			at = k
	_parts[i]["atom"] = options[(at + 1) % options.size()].duplicate()
	_apply_panel()


func _cycle_op(i: int) -> void:
	var a: Dictionary = _parts[i]["atom"]
	a["op"] = ProgramSim.OPS[(ProgramSim.OPS.find(a["op"]) + 1) % ProgramSim.OPS.size()]
	_apply_panel()


func _cycle_value(i: int) -> void:
	var a: Dictionary = _parts[i]["atom"]
	a["value"] = (int(a["value"]) + 1) % (ProgramSim.MAX_VALUE + 1)
	_apply_panel()


# --- arrastar da paleta ----------------------------------------------------------

func _drag_block(_at: Vector2, b: Dictionary, button: Control = null) -> Variant:
	if not _editable() or _multi_touch or is_editing():
		return null
	_drag_from = b
	_drag_button = button
	if get_viewport().gui_is_dragging():
		var preview := Label.new()
		preview.text = PseudoLang.block_text(b, _names())
		preview.add_theme_font_override("font", mono)
		preview.add_theme_font_size_override("font_size", CODE_FONT_SIZE + 2)
		set_drag_preview(preview)
	return {"block": b}


func _can_drop(_at: Vector2, data: Variant) -> bool:
	return _editable() and not is_editing() and data is Dictionary and data.get("block") is Dictionary


## Solto numa linha: entra como se ela estivesse escolhida.
func _drop_on_line(_at: Vector2, data: Variant, index: int) -> void:
	if _can_drop(_at, data):
		insert(data["block"], index)


## Solto fora das linhas (no espaço do programa): vai para o fim.
func _can_drop_data(at: Vector2, data: Variant) -> bool:
	return _can_drop(at, data)


func _drop_data(_at: Vector2, data: Variant) -> void:
	if _can_drop(_at, data):
		insert(data["block"], -1)


# --- rodar -----------------------------------------------------------------------

func current_answer() -> Dictionary:
	return {"program": program.duplicate(true)}


## Rodar: anima e, no fim, entrega a resposta; durante a animação, pula para o fim.
## Anima o cenário que falhou; se todos passaram, o que está na grade.
func run() -> void:
	if locked or not tap_allowed() or is_editing():
		return
	if grid.is_playing():
		grid.skip()
		return
	# Sem nenhum bloco (só definições vazias, 8c): nada para rodar, como o programa vazio.
	if ProgramSim.count_blocks(program) == 0:
		return
	selected = -1
	_pending_answer = current_answer()
	_last_result = ProgramValidator.result(challenge, _pending_answer)
	if not _last_result.has("scenario"):
		answered.emit(_pending_answer)  # nada para animar (ex.: blocos demais)
		return
	if _last_result["reason"] == ProgramSim.OK and int(_last_result["scenario"]) != shown:
		var mine := ProgramSim.run(_pending_answer["program"], _scenario(shown), variables, item_name)
		mine["scenario"] = shown
		_last_result = mine
	shown = int(_last_result["scenario"])
	grid.setup(_scenario(shown))
	var scroll := scroll_parent()
	if scroll:
		scroll.scroll_vertical = 0  # a grade à vista
	if _last_result["steps"].is_empty():
		_on_finished()
		return
	grid.play(_last_result["steps"])
	_refresh()


func _on_step(i: int) -> void:
	var step: Dictionary = _last_result["steps"][i]
	running = _line_of(_block_at(step["path"]))
	running_test = ("yes" if step["result"] else "no") if step["test"] else ""
	_item = int(step.get("item", -1))
	_refresh()
	_show_vars(step["vars"])
	if running >= 0:
		_scroll.ensure_control_visible(_rows[running])  # a linha que roda à vista


## Bloco do caminho de um passo: índices intercalados com o ramo ("body",
## "then" ou "else") do bloco anterior.
func _block_at(path: Array) -> Dictionary:
	var list := program
	var b: Dictionary = {}
	for k in path:
		if k is String:
			list = b[k]
		else:
			b = list[k]
	return b


func answer_pending() -> bool:
	return not _pending_answer.is_empty()


func finish_pending() -> void:
	grid.skip()
	if not _pending_answer.is_empty():
		_on_finished()


func _on_finished() -> void:
	running_test = ""
	_refresh()
	if not _last_result.is_empty():
		_show_vars(_last_result.get("vars", {}))
	if not _pending_answer.is_empty():
		var a := _pending_answer
		_pending_answer = {}
		answered.emit(a)


## Motivo do erro em português (a tela mostra no lugar do "tente outra"). Com
## vários cenários, diz em qual mapa falhou.
func wrong_text(answer: Dictionary) -> String:
	var r := ProgramValidator.result(challenge, answer)
	var text := ""
	match r["reason"]:
		ProgramSim.OK:
			return ""
		"too_many_blocks":
			return ContentDB.text("prog_too_many_blocks") % [int(challenge.get("max_blocks", 0))]
		"too_big":
			return ContentDB.text("prog_too_big") % [ProgramSim.MAX_NODES, ProgramSim.MAX_DEPTH - 1]
		ProgramSim.KEYS_LEFT:
			text = ContentDB.text("prog_keys_left") % [int(r["keys_left"])]
		ProgramSim.TOO_MANY:
			text = ContentDB.text("prog_too_many") % [ProgramSim.MAX_STEPS]
		"call_in_def":
			return ContentDB.text("prog_call_in_def")
		ProgramSim.WRONG_DELIVERY:
			var who := int(r["npc"]) + 1
			if int(r["got"]) == 0:
				text = ContentDB.text("prog_missing") % [who]
			else:
				text = ContentDB.text("prog_wrong_delivery") % [who, int(r["got"]), int(r["want"])]
		ProgramSim.WRONG_VALUE:
			var expect: Dictionary = _scenario(int(r["scenario"]))["expect"]
			for k in expect:
				if int(r["vars"].get(k, 0)) != int(expect[k]):
					text = ContentDB.text("prog_wrong_value") % [k, int(r["vars"].get(k, 0)), int(expect[k])]
					break
		_:
			text = ContentDB.text("prog_" + str(r["reason"]))
	# Um procedimento com corpo que nunca foi chamado: o motivo mais comum (8c).
	if not r.get("unused", []).is_empty():
		text += " " + ContentDB.text("prog_unused") % [r["unused"][0]]
	if scenarios.size() > 1 and r.has("scenario"):
		text = ContentDB.text("prog_on_map") % [int(r["scenario"]) + 1, text]
	return text


func show_wrong(_answer: Dictionary) -> void:
	running = -1
	_refresh()


func show_right(answer: Dictionary) -> void:
	super.show_right(answer)
	running = -1
	_refresh()


# --- desenho ---------------------------------------------------------------------

func _rebuild() -> void:
	lines.clear()
	_flatten(program, 0)
	_rows.clear()
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for i in lines.size():
		var line: Dictionary = lines[i]
		var b: Dictionary = line["block"]
		var body: String
		match line["kind"]:
			"end":
				body = PseudoLang.end_text()
			"else":
				body = PseudoLang.else_text()
			_:
				body = PseudoLang.block_text(b, _names())
		var text: String = INDENT.repeat(line["depth"]) + body
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 2)
		_list.add_child(h)
		var btn := make_button(text, mono)
		btn.name = "Line_%d" % i
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.clip_text = true
		btn.clip_contents = true  # o texto colorido não passa por cima dos botões ao lado
		btn.add_theme_font_size_override("font_size", CODE_FONT_SIZE)
		btn.pressed.connect(_on_line.bind(i))
		btn.set_drag_forwarding(Callable(), _can_drop, _drop_on_line.bind(i))
		colorize(btn, syntax_tokens(text))
		h.add_child(btn)
		_rows.append(btn)
		if line["kind"] != "block":
			continue
		match b["do"]:
			"repita":
				h.add_child(_line_button("Times_%d" % i, str(b["times"]) if b["times"] is String else str(int(b["times"])), _on_times.bind(i)))
			"atribuir":
				if variables.size() > 1:
					h.add_child(_line_button("Var_%d" % i, str(b["var"]), _on_assign_var.bind(i)))
				var k := _assign_choice(b)
				# texto técnico: início (+1 e -1 são do pseudocódigo)
				var label := str(k) if k <= ProgramSim.MAX_VALUE else ("+1" if b["add"] > 0 else "-1")
				# texto técnico: fim
				h.add_child(_line_button("Assign_%d" % i, label, _on_assign.bind(i)))
	if lines.is_empty():
		var hint := Label.new()
		hint.text = ContentDB.text("prog_hint")
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_font_size_override("font_size", font_size)
		_list.add_child(hint)
	_refresh()


func _line_button(n: String, text: String, action: Callable) -> Button:
	var t := make_button(text, mono)
	t.name = n
	t.alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.pressed.connect(action)
	return t


## Variáveis e seus valores ("moedas = 2"), na linha de estado; com lista (8c),
## "pedidos = [2, «1», 3]" com o item da vez marcado.
func _has_status() -> bool:
	return not variables.is_empty() or _has_cond() or not item_name.is_empty()


func _show_vars(vars: Dictionary) -> void:
	var parts := []
	for v in variables:
		parts.append("%s = %d" % [v, int(vars.get(v, 0))])  # texto técnico
	if not item_name.is_empty():
		parts.push_front(_list_text())
	var test := ""
	if not running_test.is_empty():
		test = ContentDB.text("prog_" + running_test)
	status_label.text = "  ·  ".join(PackedStringArray(parts + ([test] if not test.is_empty() else [])))
	# Desafio com condição ou variável: a linha fica sempre (vazia = espaço), para
	# a tela não pular quando o sim/não aparece.
	status_label.visible = _has_status()
	if status_label.text.is_empty():
		status_label.text = " "


## A lista do cenário mostrado, com o item da vez entre « » (8c).
func _list_text() -> String:
	var list: Array = _scenario(shown).get("list", [])
	var items := []
	for k in list.size():
		items.append(("«%d»" if k == _item else "%d") % [int(list[k])])  # texto técnico
	return "%s = [%s]" % [list_name, ", ".join(PackedStringArray(items))]  # texto técnico


func _refresh() -> void:
	var limit := int(challenge.get("max_blocks", 0))
	var used := ProgramSim.count_blocks(program)
	count_label.visible = limit > 0
	count_label.text = ContentDB.text("prog_count") % [used, limit]
	count_label.add_theme_color_override("font_color", WRONG_COLOR.lightened(0.3) if used > limit and limit > 0 else SyntaxTheme.DEFAULT)
	map_button.text = ContentDB.text("prog_map") % [shown + 1, scenarios.size()]
	for i in _rows.size():
		var state := ""
		if i == running:
			state = "wrong" if running_test == "no" else "right"
		elif i == selected:
			state = "selected"
		if _rows[i].get_meta("state", "") != state or i == running:
			mark(_rows[i], state)
			if i == running:
				_rows[i].icon = null  # aceso, sem ✓ nem ✗ (o resultado é só no fim)
				_place_syntax(_rows[i])
	var playing := grid.is_playing()
	var busy := locked or playing or is_editing()
	run_button.text = ContentDB.text("prog_skip") if playing else ContentDB.text("prog_run")
	run_button.disabled = locked or is_editing() or (ProgramSim.count_blocks(program) == 0 and not playing)
	delete_button.disabled = busy or selected < 0 or _line_is_definition(selected)
	map_button.disabled = busy
	var sel := _selected_block()
	if cond_button:
		cond_button.disabled = busy or not sel.get("do", "") in ["se", "enquanto"]
	if else_button:
		var if_block := _if_of_line(selected) if not busy else {}
		else_button.disabled = if_block.is_empty()
		mark(else_button, "selected" if if_block.has("else") else "")
	for b in _palette:
		b.disabled = busy


func _line_is_definition(index: int) -> bool:
	return index >= 0 and index < lines.size() and lines[index]["block"]["do"] == "definir"


## Rola a lista até a linha escolhida (o bloco novo pode cair fora da vista).
func _show_selected() -> void:
	if selected < 0 or selected >= _rows.size():
		return
	await get_tree().process_frame  # depois do layout das linhas novas
	if is_instance_valid(_scroll) and selected >= 0 and selected < _rows.size():
		_scroll.ensure_control_visible(_rows[selected])


## Um toque que escorregou vira arrasto (M8A-02): se foi solto no próprio botão
## da paleta, sem cair em lugar nenhum, vale como toque nesse bloco.
func _on_drag_end() -> void:
	var b := _drag_from
	var button := _drag_button
	_drag_from = {}
	_drag_button = null
	if b.is_empty() or not is_instance_valid(button) or get_viewport().gui_is_drag_successful():
		return
	if button.get_global_rect().has_point(_pointer) and not _multi_touch:
		insert(b)
