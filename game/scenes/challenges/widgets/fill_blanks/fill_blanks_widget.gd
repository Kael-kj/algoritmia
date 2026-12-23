class_name FillBlanksWidget
extends ChallengeWidget
## Completar lacunas (RF-22): o código com as lacunas como botões e um banco de
## fichas fixo embaixo (dock). Tocar numa lacuna a seleciona; tocar numa ficha a
## coloca na lacuna selecionada e passa para a próxima vazia. Também dá para
## arrastar a ficha até a lacuna. As fichas não saem do banco (a mesma ficha
## pode servir em mais de uma lacuna). No erro, a tela não diz qual lacuna está
## errada (decisão do plano do 5b): só a Dica ajuda.

## Texto de uma lacuna vazia (marca visual, não é frase).
const EMPTY := "____"
## Altura máxima do banco de fichas (2 fileiras); além disso ele rola.
const BANK_MAX_HEIGHT := BUTTON_HEIGHT * 2 + 3

## Botões das lacunas, na ordem do código.
var blanks: Array[Button] = []
## id da ficha em cada lacuna ("" = vazia).
var values: Array = []
## Lacuna selecionada (recebe a próxima ficha).
var selected := 0
## id da ficha → texto
var tokens: Dictionary = {}
## id da ficha → Button
var token_buttons: Dictionary = {}
var bank: ScrollContainer
## O que fica fixo embaixo: a instrução (visível, auditoria M5B-06) e o banco.
var _dock: VBoxContainer


func _build() -> void:
	blanks.clear()
	values.clear()
	tokens.clear()
	token_buttons.clear()
	selected = 0
	for t: Dictionary in challenge["tokens"]:
		tokens[str(t["id"])] = str(t["text"])
	_build_code()
	_build_bank()
	_refresh()


func _build_code() -> void:
	var box := PanelContainer.new()
	box.name = "Code"
	box.add_theme_stylebox_override("panel", code_box())
	add_child(box)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 1)
	box.add_child(list)
	# Cada linha é lida inteira (Módulo 5c) e dividida em volta das lacunas: um texto
	# entre aspas antes da lacuna continua com a cor de texto.
	for line in str(challenge["code"]).split("\n"):
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 0)
		row.add_theme_constant_override("v_separation", 1)
		list.add_child(row)
		var colored := syntax_tokens(line)
		var parts := line.split(ContentLinter.BLANK)
		var at := 0
		for i in parts.size():
			var piece := SyntaxTokenizer.slice(colored, at, at + parts[i].length())
			at += parts[i].length() + ContentLinter.BLANK.length()
			if not parts[i].is_empty():
				var l := code_label(parts[i], mono, piece)
				l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row.add_child(l)
			if i < parts.size() - 1:
				row.add_child(_make_blank())
		if line.is_empty():
			row.add_child(code_label(" ", mono))


func _make_blank() -> Button:
	var index := blanks.size()
	var b := make_button(EMPTY, mono)
	b.name = "Blank_%d" % [index]
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(BUTTON_HEIGHT + 8, BUTTON_HEIGHT)
	b.add_theme_font_size_override("font_size", CODE_FONT_SIZE)
	b.tooltip_text = ContentDB.text("blank_hint")
	b.pressed.connect(_on_blank.bind(index))
	b.set_drag_forwarding(Callable(), _can_drop_token, _drop_token.bind(index))
	blanks.append(b)
	values.append("")
	return b


func _build_bank() -> void:
	bank = ScrollContainer.new()
	bank.name = "Bank"
	bank.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 3)
	flow.add_theme_constant_override("v_separation", 3)
	bank.add_child(flow)
	var ids := tokens.keys()
	if shuffle:
		ids.shuffle()
	for id: String in ids:
		var b := make_button(tokens[id], mono)
		b.name = "Token_" + id
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(_on_token.bind(id))
		b.set_drag_forwarding(_drag_token.bind(id), Callable(), Callable())
		flow.add_child(b)
		token_buttons[id] = b
	_dock = VBoxContainer.new()
	_dock.name = "BankDock"
	_dock.add_theme_constant_override("separation", 1)
	var how := Label.new()
	how.name = "HowTo"
	how.text = ContentDB.text("blank_hint")
	how.add_theme_font_size_override("font_size", 10)
	how.add_theme_color_override("font_color", Color("b8b0c8"))
	_dock.add_child(how)
	_dock.add_child(bank)
	# O dock não é filho do widget: a tela o põe fixo fora da área com rolagem
	# e ele é liberado junto com o widget.
	tree_exiting.connect(func() -> void: if is_instance_valid(_dock): _dock.queue_free())


func _process(_delta: float) -> void:
	# O banco tem a altura das fichas, até 2 fileiras; além disso ele rola.
	if is_instance_valid(bank) and bank.get_child_count() > 0:
		var h := minf(bank.get_child(0).get_combined_minimum_size().y, BANK_MAX_HEIGHT)
		if not is_equal_approx(bank.custom_minimum_size.y, h):
			bank.custom_minimum_size.y = h


func dock() -> Control:
	return _dock


func uses_check() -> bool:
	return true


func can_check() -> bool:
	return not locked and not values.is_empty() and not "" in values


func current_answer() -> Dictionary:
	return {"blanks": values.duplicate()}


## Seleciona a lacuna [param index] (público para testes).
func select(index: int) -> void:
	if locked or index < 0 or index >= blanks.size():
		return
	selected = index
	_refresh()


## Coloca a ficha [param id] na lacuna selecionada (público para testes).
func place(id: String) -> void:
	if locked or not tokens.has(id) or blanks.is_empty():
		return
	values[selected] = id
	# Próxima lacuna vazia depois desta (dando a volta); se não houver, fica.
	for k in range(1, blanks.size() + 1):
		var j := (selected + k) % blanks.size()
		if values[j] == "":
			selected = j
			break
	_refresh()
	changed.emit()


func _on_blank(index: int) -> void:
	if tap_allowed():
		select(index)


func _on_token(id: String) -> void:
	if tap_allowed():
		place(id)


func _drag_token(_at: Vector2, id: String) -> Variant:
	if locked:
		return null
	if get_viewport().gui_is_dragging():  # o Godot já marcou o arrasto ao pedir os dados
		var preview := Label.new()
		preview.text = tokens[id]
		preview.add_theme_font_override("font", mono)
		preview.add_theme_font_size_override("font_size", CODE_FONT_SIZE + 2)
		set_drag_preview(preview)
	return {"token": id}


func _can_drop_token(_at: Vector2, data: Variant) -> bool:
	return not locked and data is Dictionary and tokens.has(data.get("token", ""))


func _drop_token(_at: Vector2, data: Variant, index: int) -> void:
	if not _can_drop_token(_at, data):
		return
	selected = index
	place(str(data["token"]))


func _refresh() -> void:
	for i in blanks.size():
		var b := blanks[i]
		b.text = tokens.get(values[i], EMPTY)
		if not locked:
			mark(b, "selected" if i == selected else "")


func show_wrong(_answer: Dictionary) -> void:
	pass  # as fichas ficam onde estão; a mensagem e a Dica orientam


func show_right(answer: Dictionary) -> void:
	super.show_right(answer)
	for b in blanks:
		mark(b, "right")
		b.disabled = true
	for b: Button in token_buttons.values():
		b.disabled = true
