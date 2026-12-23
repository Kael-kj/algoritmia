class_name ProgramWidget
extends ChallengeWidget
## Montar o programa (Módulo 8a, RF-25): o aluno monta um programa de blocos,
## aperta Rodar e vê o herói executar na grade. Vale qualquer programa que
## cumpra o objetivo em todos os cenários (ProgramValidator).
## - Tocar num bloco da paleta insere depois da linha escolhida (ou no fim);
##   com o "repita" escolhido, entra no começo do corpo; com o "fim", depois do repita.
## - Arrastar um bloco da paleta até uma linha insere como se ela estivesse escolhida;
##   solto fora das linhas, vai para o fim.
## - O número do repita é um botão: cada toque soma 1 (de 2 a 9, depois volta a 2).
## - Rodar anima os passos e acende a linha que está rodando; durante a animação
##   vira Pular. No fim, a resposta vai para a tela validar (answered).

const GRID := preload("res://scenes/challenges/widgets/program/program_grid.gd")
const LINE_COLOR := Color("e8c170")
const INDENT := "    "
## Linhas do programa sempre à vista (a lista rola além disso).
const VISIBLE_LINES := 3

## Programa em montagem (mesmo formato da "solution").
var program: Array = []
## Linhas mostradas: {"list": Array (lista que contém o bloco), "block": Dictionary,
## "end": bool (linha "fim" do repita)}.
var lines: Array = []
## Linha escolhida (-1 = nenhuma: insere no fim).
var selected := -1
## Linha acesa durante a animação (-1 = nenhuma).
var running := -1

var grid: ProgramGrid
var scenarios: Array = []
var count_label: Label
var run_button: Button
var delete_button: Button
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


func _build() -> void:
	program = []
	selected = -1
	running = -1
	_last_result = {}
	scenarios = challenge["scenarios"]
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	add_child(top)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", code_box())
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(frame)
	grid = GRID.new()
	grid.name = "Grid"
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.setup(ProgramSim.parse_scenario(scenarios[0]))
	grid.step_started.connect(_on_step)
	grid.finished.connect(_on_finished)
	frame.add_child(grid)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 2)
	top.add_child(right)
	count_label = Label.new()
	count_label.name = "Count"
	count_label.add_theme_font_size_override("font_size", CODE_FONT_SIZE)
	count_label.add_theme_color_override("font_color", SyntaxTheme.DEFAULT)
	right.add_child(count_label)
	_scroll = ScrollContainer.new()
	_scroll.name = "ProgramScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Pelo menos 3 linhas à vista, mesmo ao lado de uma grade baixa (corredor).
	_scroll.custom_minimum_size.y = VISIBLE_LINES * BUTTON_HEIGHT + (VISIBLE_LINES - 1) * 2
	right.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.name = "Program"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	_scroll.add_child(_list)
	_build_dock()
	_rebuild()


func _build_dock() -> void:
	_dock = VBoxContainer.new()
	_dock.name = "ProgramDock"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	_dock.add_child(row)
	_palette.clear()
	for kind: String in ProgramSim.BLOCKS:
		if not kind in challenge["blocks"]:
			continue
		var made := [{"do": kind}]
		if kind == "virar":
			made = [{"do": "virar", "to": PseudoLang.LEFT}, {"do": "virar", "to": PseudoLang.RIGHT}]
		elif kind == "repita":
			made = [{"do": "repita", "times": 2, "body": []}]
		for b: Dictionary in made:
			var btn := make_button(_palette_text(b), mono)
			btn.name = "Block_%s%s" % [kind, "_" + b["to"] if b.has("to") else ""]
			btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.pressed.connect(_on_palette.bind(b))
			btn.set_drag_forwarding(_drag_block.bind(b, btn), Callable(), Callable())
			row.add_child(btn)
			_palette.append(btn)
	delete_button = make_button(ContentDB.text("prog_delete"))
	delete_button.name = "Delete"
	delete_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	delete_button.pressed.connect(_on_delete)
	row.add_child(delete_button)
	run_button = make_button(ContentDB.text("prog_run"))
	run_button.name = "Run"
	run_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	run_button.pressed.connect(run)
	row.add_child(run_button)


func _palette_text(b: Dictionary) -> String:
	if b["do"] == "virar":
		return "virar ←" if b["to"] == PseudoLang.LEFT else "virar →"  # texto técnico
	return str(b["do"])


func dock() -> Control:
	return _dock


func scroll_area() -> ScrollContainer:
	return _scroll


# --- montar ----------------------------------------------------------------------

func _flatten(list: Array, depth: int) -> void:
	for b: Dictionary in list:
		lines.append({"list": list, "block": b, "end": false, "depth": depth})
		if b["do"] == "repita":
			_flatten(b["body"], depth + 1)
			lines.append({"list": list, "block": b, "end": true, "depth": depth})


## Onde entra um bloco novo com a linha [param at] escolhida: [lista, índice].
func _slot(at: int) -> Array:
	if at < 0 or at >= lines.size():
		return [program, program.size()]
	var line: Dictionary = lines[at]
	var b: Dictionary = line["block"]
	if b["do"] == "repita" and not line["end"]:
		return [b["body"], 0]
	return [line["list"], _index_in(line["list"], b) + 1]


static func _index_in(list: Array, b: Dictionary) -> int:
	for i in list.size():
		if is_same(list[i], b):
			return i
	return -1


## Insere uma cópia de [param b] com a linha [param at] escolhida (público para testes).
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


## Escolhe a linha [param index]; tocar de novo desfaz (público para testes).
func select(index: int) -> void:
	if not _editable() or index < 0 or index >= lines.size():
		return
	selected = -1 if selected == index else index
	_refresh()


## Apaga a linha escolhida (o repita sai com o corpo; "fim" apaga o repita).
func delete_selected() -> void:
	if not _editable() or selected < 0 or selected >= lines.size():
		return
	var line: Dictionary = lines[selected]
	var list: Array = line["list"]
	list.remove_at(_index_in(list, line["block"]))
	var keep := selected - 1
	_rebuild()
	selected = clampi(keep, -1, lines.size() - 1)
	_changed()


## Troca o número do repita da linha [param index]: 2 → 3 → … → 9 → 2.
func cycle_times(index: int) -> void:
	if not _editable() or index < 0 or index >= lines.size():
		return
	var b: Dictionary = lines[index]["block"]
	if b["do"] != "repita":
		return
	b["times"] = ProgramSim.MIN_TIMES + (int(b["times"]) - ProgramSim.MIN_TIMES + 1) % (ProgramSim.MAX_TIMES - ProgramSim.MIN_TIMES + 1)
	_rebuild()
	_changed()


func _line_of(block: Dictionary) -> int:
	for i in lines.size():
		if is_same(lines[i]["block"], block) and not lines[i]["end"]:
			return i
	return -1


func _editable() -> bool:
	return not locked and not grid.is_playing()


func _changed() -> void:
	grid.setup(ProgramSim.parse_scenario(scenarios[0]))  # editou: o herói volta ao começo
	running = -1
	_refresh()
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


func _on_delete() -> void:
	if tap_allowed():
		delete_selected()


# --- arrastar da paleta ----------------------------------------------------------

func _drag_block(_at: Vector2, b: Dictionary, button: Control = null) -> Variant:
	if not _editable() or _multi_touch:
		return null
	_drag_from = b
	_drag_button = button
	if get_viewport().gui_is_dragging():
		var preview := Label.new()
		preview.text = PseudoLang.block_text(b)
		preview.add_theme_font_override("font", mono)
		preview.add_theme_font_size_override("font_size", CODE_FONT_SIZE + 2)
		set_drag_preview(preview)
	return {"block": b}


func _can_drop(_at: Vector2, data: Variant) -> bool:
	return _editable() and data is Dictionary and data.get("block") is Dictionary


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
func run() -> void:
	if locked or not tap_allowed():
		return
	if grid.is_playing():
		grid.skip()
		return
	if program.is_empty():
		return
	selected = -1
	_pending_answer = current_answer()
	_last_result = ProgramValidator.result(challenge, _pending_answer)
	var steps: Array = _last_result.get("steps", [])
	if steps.is_empty():
		answered.emit(_pending_answer)  # nada para animar (ex.: blocos demais)
		return
	grid.setup(ProgramSim.parse_scenario(scenarios[int(_last_result.get("scenario", 0))]))
	var scroll := scroll_parent()
	if scroll:
		scroll.scroll_vertical = 0  # a grade à vista
	grid.play(steps)
	_refresh()


func _on_step(i: int) -> void:
	var path: Array = _last_result["steps"][i]["path"]
	running = _line_of(_block_at(path))
	_refresh()
	if running >= 0:
		_scroll.ensure_control_visible(_rows[running])  # a linha que roda à vista


func _block_at(path: Array) -> Dictionary:
	var list := program
	var b: Dictionary = {}
	for k in path:
		b = list[k]
		list = b.get("body", [])
	return b


func _on_finished() -> void:
	_refresh()
	if not _pending_answer.is_empty():
		var a := _pending_answer
		_pending_answer = {}
		answered.emit(a)


## Motivo do erro em português (a tela mostra no lugar do "tente outra").
func wrong_text(answer: Dictionary) -> String:
	var r := ProgramValidator.result(challenge, answer)
	match r["reason"]:
		"too_many_blocks":
			return ContentDB.text("prog_too_many_blocks") % [int(challenge.get("max_blocks", 0))]
		ProgramSim.KEYS_LEFT:
			return ContentDB.text("prog_keys_left") % [int(r["keys_left"])]
		ProgramSim.TOO_MANY:
			return ContentDB.text("prog_too_many") % [ProgramSim.MAX_STEPS]
		ProgramSim.OK:
			return ""
	return ContentDB.text("prog_" + str(r["reason"]))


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
	for r in _rows:
		r.get_parent().remove_child(r)
		r.queue_free()
	_rows.clear()
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for i in lines.size():
		var line: Dictionary = lines[i]
		var b: Dictionary = line["block"]
		var text: String = INDENT.repeat(line["depth"]) + (PseudoLang.end_text() if line["end"] else PseudoLang.block_text(b))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 2)
		_list.add_child(h)
		var btn := make_button(text, mono)
		btn.name = "Line_%d" % i
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", CODE_FONT_SIZE)
		btn.pressed.connect(_on_line.bind(i))
		btn.set_drag_forwarding(Callable(), _can_drop, _drop_on_line.bind(i))
		colorize(btn, syntax_tokens(text))
		h.add_child(btn)
		_rows.append(btn)
		if b["do"] == "repita" and not line["end"]:
			var t := make_button(str(int(b["times"])), mono)
			t.name = "Times_%d" % i
			t.alignment = HORIZONTAL_ALIGNMENT_CENTER
			t.pressed.connect(_on_times.bind(i))
			h.add_child(t)
	if lines.is_empty():
		var hint := Label.new()
		hint.text = ContentDB.text("prog_hint")
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_font_size_override("font_size", font_size)
		_list.add_child(hint)
	_refresh()


func _refresh() -> void:
	var limit := int(challenge.get("max_blocks", 0))
	var used := ProgramSim.count_blocks(program)
	count_label.visible = limit > 0
	count_label.text = ContentDB.text("prog_count") % [used, limit]
	count_label.add_theme_color_override("font_color", WRONG_COLOR.lightened(0.3) if used > limit and limit > 0 else SyntaxTheme.DEFAULT)
	for i in _rows.size():
		var state := ""
		if i == running:
			state = "right"
		elif i == selected:
			state = "selected"
		if _rows[i].get_meta("state", "") != state:
			mark(_rows[i], state)
			if i == running:
				_rows[i].icon = null  # aceso, sem o ✓ (o certo é só no fim)
				_place_syntax(_rows[i])
	var playing := grid.is_playing()
	run_button.text = ContentDB.text("prog_skip") if playing else ContentDB.text("prog_run")
	run_button.disabled = locked or (program.is_empty() and not playing)
	delete_button.disabled = locked or playing or selected < 0
	for b in _palette:
		b.disabled = locked or playing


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
