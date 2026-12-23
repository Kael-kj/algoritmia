class_name OrderLinesWidget
extends ChallengeWidget
## Ordenar linhas (RF-23): as linhas vêm embaralhadas (nunca já numa ordem
## certa) e o jogador as reordena.
## - Tocar → tocar (acessível): toca uma linha (fica dourada) e depois a posição
##   de destino; tocar de novo na mesma desfaz a seleção.
## - Arrastar: pela alça (≡) ou segurando a linha um instante. Um gesto rápido
##   sobre a linha rola a área (não arrasta). Perto da borda, a área rola sozinha.

const GRIP := preload("res://assets/art/ui/grip.png")
## Segurar por este tempo começa o arrasto fora da alça.
const HOLD_MSEC := 300
## Movimento mínimo (px) para virar arrasto ou rolagem.
const MOVE_THRESHOLD := 6.0
## Largura da alça (área que arrasta na hora).
const GRIP_WIDTH := 28.0
## Faixa da borda da área rolável que rola sozinha durante o arrasto, e velocidade.
const EDGE := 24.0
const EDGE_SPEED := 4

## Ordem atual (ids das linhas).
var order: Array = []
## Linha selecionada no tocar → tocar (-1 = nenhuma).
var selected := -1
## Linha sob o arrasto (destino), para o destaque (-1 = nenhuma).
var drop_target := -1
## id → texto
var texts: Dictionary = {}
var rows: Array[Row] = []
var _list: VBoxContainer


## Uma linha: recebe o toque, decide entre tocar, arrastar e rolar, e aceita
## a linha arrastada.
class Row extends PanelContainer:
	var owner_widget: OrderLinesWidget
	var index := 0
	var label: Label
	var icon_rect: TextureRect
	var _press_pos := Vector2.ZERO
	var _press_msec := 0
	var _pressed := false
	var _on_grip := false
	var _scrolling := false
	var _started_drag := false
	## Fração de pixel acumulada na rolagem manual (dedo lento; auditoria M5B-01).
	var _scroll_rest := 0.0

	func _gui_input(event: InputEvent) -> void:
		var w := owner_widget
		if w.locked:
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pressed = true
				_press_pos = event.position
				_press_msec = Time.get_ticks_msec()
				_on_grip = event.position.x <= OrderLinesWidget.GRIP_WIDTH
				_scrolling = false
				_started_drag = false
				_scroll_rest = 0.0
			elif _pressed:
				_pressed = false
				if not _scrolling and not _started_drag:
					w.tap(index)
			accept_event()
		elif event is InputEventMouseMotion and _pressed and not _started_drag:
			var moved: float = (event.position - _press_pos).length()
			if _scrolling:
				var scroll := w.scroll_parent()
				if scroll:
					_scroll_rest -= event.relative.y
					var step := int(_scroll_rest)  # só a parte inteira; o resto fica para o próximo
					scroll.scroll_vertical += step
					_scroll_rest -= step
			elif moved >= OrderLinesWidget.MOVE_THRESHOLD:
				var held := Time.get_ticks_msec() - _press_msec >= OrderLinesWidget.HOLD_MSEC
				if _on_grip or held:
					_started_drag = true
					_pressed = false
					w.begin_drag(self)
				else:
					_scrolling = true
			accept_event()

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		var ok: bool = not owner_widget.locked and data is Dictionary and data.has("row")
		if ok and owner_widget.drop_target != index:
			owner_widget.drop_target = index
			owner_widget.refresh()
		return ok

	func _drop_data(_at: Vector2, data: Variant) -> void:
		owner_widget.drop_row(int(data["row"]), index)


func _build() -> void:
	texts.clear()
	for line: Dictionary in challenge["lines"]:
		texts[str(line["id"])] = str(line["text"])
	order = texts.keys()
	if shuffle:
		_shuffle_away_from_answer()
	selected = -1
	drop_target = -1
	_list = VBoxContainer.new()
	_list.name = "Lines"
	_list.add_theme_constant_override("separation", 3)
	add_child(_list)
	_rebuild_rows()


## Embaralha até a ordem não ser nenhuma das certas (com limite de tentativas:
## se todas as ordens forem certas, fica a última).
func _shuffle_away_from_answer() -> void:
	for attempt in 30:
		order.shuffle()
		if not OrderLinesValidator.is_correct(challenge, {"order": order}):
			return


func uses_check() -> bool:
	return true


func can_check() -> bool:
	return not locked


func handles_own_scroll() -> bool:
	return true


func current_answer() -> Dictionary:
	return {"order": order.duplicate()}


## Toque na linha [param index] (público para testes): seleciona, desfaz ou move.
func tap(index: int) -> void:
	if not tap_allowed() or index < 0 or index >= order.size():
		return
	if selected == -1:
		selected = index
	elif selected == index:
		selected = -1
	else:
		move(selected, index)
		selected = -1
	refresh()


## Move a linha da posição [param from] para [param to] (público para testes).
func move(from: int, to: int) -> void:
	if locked or from == to or from < 0 or to < 0 or from >= order.size() or to >= order.size():
		return
	var id = order.pop_at(from)
	order.insert(to, id)
	_rebuild_rows()
	changed.emit()


func begin_drag(row: Row) -> void:
	selected = -1
	var preview := Label.new()
	preview.text = texts[order[row.index]]
	preview.add_theme_font_override("font", mono)
	preview.add_theme_font_size_override("font_size", CODE_FONT_SIZE)
	preview.modulate = Color(1, 1, 1, 0.85)
	row.force_drag({"row": row.index}, preview)
	refresh()


func drop_row(from: int, to: int) -> void:
	drop_target = -1
	move(from, to)
	refresh()


func _on_drag_end() -> void:
	drop_target = -1
	refresh()


func _process(_delta: float) -> void:
	# Rolagem automática perto da borda durante o arrasto.
	if not _dragging:
		return
	var scroll := scroll_parent()
	if not scroll:
		return
	var y := get_viewport().get_mouse_position().y
	var rect := scroll.get_global_rect()
	if y < rect.position.y + EDGE:
		scroll.scroll_vertical -= EDGE_SPEED
	elif y > rect.end.y - EDGE:
		scroll.scroll_vertical += EDGE_SPEED


func _rebuild_rows() -> void:
	for r in rows:
		if is_instance_valid(r):
			_list.remove_child(r)
			r.queue_free()
	rows.clear()
	for i in order.size():
		var r := Row.new()
		r.owner_widget = self
		r.index = i
		r.name = "Row_" + str(order[i])
		r.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
		r.mouse_filter = Control.MOUSE_FILTER_STOP
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 4)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(h)
		r.icon_rect = TextureRect.new()
		r.icon_rect.texture = GRIP
		r.icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.icon_rect.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
		r.icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(r.icon_rect)
		r.label = code_label(texts[order[i]], mono, syntax_tokens(texts[order[i]]))
		r.label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(r.label)
		_list.add_child(r)
		rows.append(r)
	refresh()


## Atualiza as cores: selecionada/destino (dourado), certo (verde).
func refresh() -> void:
	for i in rows.size():
		var state := ""
		if locked:
			state = "right"
		elif i == selected or i == drop_target:
			state = "selected"
		rows[i].add_theme_stylebox_override("panel", _row_box(state))
		rows[i].set_meta("state", state)
		rows[i].icon_rect.texture = ICON_RIGHT if locked else GRIP


func _row_box(state: String) -> StyleBoxFlat:
	var box := code_box()
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	match state:
		"right":
			box.border_color = RIGHT_COLOR
			box.bg_color = RIGHT_COLOR.darkened(0.7)
			box.set_border_width_all(2)
		"selected":
			box.border_color = SELECT_COLOR
			box.set_border_width_all(2)
	return box


func show_wrong(_answer: Dictionary) -> void:
	selected = -1
	refresh()


func show_right(answer: Dictionary) -> void:
	super.show_right(answer)
	selected = -1
	refresh()
