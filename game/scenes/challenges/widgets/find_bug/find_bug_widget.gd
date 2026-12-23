class_name FindBugWidget
extends ChallengeWidget
## Achar o bug (RF-24): cada linha do código é um botão. Sem `fixes`, tocar na
## linha é a resposta. Com `fixes`, tocar na linha é uma etapa ([signal step]);
## se a linha estiver certa, aparecem os consertos ("Qual é o conserto?") e a
## resposta é linha + conserto.

## id da linha → Button
var line_buttons: Dictionary = {}
var fix_label: Label
var fixes: ChoiceWidget
## Linha certa já achada (etapa 1 concluída), ou "".
var found_line := ""


func _build() -> void:
	line_buttons.clear()
	found_line = ""
	var box := PanelContainer.new()
	box.name = "Code"
	box.add_theme_stylebox_override("panel", code_box())
	add_child(box)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	box.add_child(list)
	for line: Dictionary in challenge["lines"]:
		var id := str(line["id"])
		var b := make_button(str(line["text"]), mono)
		b.name = "Line_" + id
		b.add_theme_font_size_override("font_size", CODE_FONT_SIZE)
		b.pressed.connect(_on_line.bind(id))
		var colored := syntax_tokens(str(line["text"]))
		if not colored.is_empty():
			colorize(b, colored)
		list.add_child(b)
		line_buttons[id] = b
	fix_label = Label.new()
	fix_label.name = "FixQuestion"
	fix_label.text = ContentDB.text("choose_fix")
	fix_label.add_theme_font_size_override("font_size", font_size)
	fix_label.visible = false
	add_child(fix_label)
	fixes = ChoiceWidget.new()
	fixes.name = "Fixes"
	fixes.visible = false
	fixes.chosen.connect(_on_fix)
	add_child(fixes)


## A rolagem vale também para as opções de conserto (outro widget).
func begin_scroll_gesture() -> void:
	super.begin_scroll_gesture()
	if is_instance_valid(fixes):
		fixes.begin_scroll_gesture()


func end_scroll_gesture() -> void:
	super.end_scroll_gesture()
	if is_instance_valid(fixes):
		fixes.end_scroll_gesture()


func has_fixes() -> bool:
	return FindBugValidator.has_fixes(challenge)


func _on_line(id: String) -> void:
	if not tap_allowed() or not found_line.is_empty():
		return
	if has_fixes():
		step.emit({"line": id})
	else:
		answered.emit({"line": id})


func _on_fix(answer: Dictionary) -> void:
	if locked or found_line.is_empty():
		return
	answered.emit({"line": found_line, "fix": str(answer["option"])})


func show_step(partial: Dictionary, ok: bool) -> void:
	var id := str(partial.get("line", ""))
	if not line_buttons.has(id):
		return
	if not ok:
		_mark_line_wrong(id)
		return
	found_line = id
	mark(line_buttons[id], "right")
	for b: Button in line_buttons.values():
		b.disabled = true
	fix_label.visible = true
	fixes.visible = true
	fixes.build_options(challenge["fixes"], shuffle, font_size, mono)
	_reveal_fixes()


## Rola a área até a pergunta do conserto e as opções ficarem à vista.
func _reveal_fixes() -> void:
	for i in 2:  # espera o layout dos botões novos
		await get_tree().process_frame
	var scroll := scroll_parent()
	if scroll and is_instance_valid(fixes):
		scroll.ensure_control_visible(fixes)
		scroll.ensure_control_visible(fix_label)


func show_wrong(answer: Dictionary) -> void:
	if answer.has("fix"):
		fixes.mark_wrong(str(answer["fix"]))
	else:
		_mark_line_wrong(str(answer.get("line", "")))


func show_right(answer: Dictionary) -> void:
	super.show_right(answer)
	var id := str(answer.get("line", ""))
	if line_buttons.has(id):
		mark(line_buttons[id], "right")
	for b: Button in line_buttons.values():
		b.disabled = true
	if answer.has("fix"):
		fixes.mark_right(str(answer["fix"]))


func _mark_line_wrong(id: String) -> void:
	if line_buttons.has(id):
		mark(line_buttons[id], "wrong")
		line_buttons[id].disabled = true
