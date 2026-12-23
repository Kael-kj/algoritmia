class_name PauseMenu
extends CanvasLayer
## Menu de pausa do mundo (Módulo 7): Continuar, Salvar e Voltar ao título.
## Selos, Conquistas e Diário entram no Módulo 10; Opções no 15.
## Abre pelo botão Menu do HUD, por Esc/Tab ou pelo Voltar do Android; fecha
## por Continuar, Esc ou Voltar. Textos de content/pt_BR/ui.json.

signal closed
signal save_requested
signal title_requested

const BUTTON_SIZE := Vector2(150, 38)  # 38 px ≈ 49 pt no pior caso do Safari (M5A-04)

var resume_button: Button
var save_button: Button
var title_button: Button
var notice: Label

var _panel: PanelContainer
var _closed_msec := -100000
var _opened_msec := -100000


func _ready() -> void:
	layer = 12
	visible = false
	add_to_group(GameInput.BACK_HANDLERS)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.04, 0.08, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1e1a2a")
	style.border_color = Color("f2c14e")
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(12)
	_panel.add_theme_stylebox_override("panel", style)
	center.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
	resume_button = _button(box, "continue")
	save_button = _button(box, "save")
	title_button = _button(box, "to_title")
	notice = Label.new()
	notice.add_theme_font_size_override("font_size", 11)
	notice.add_theme_color_override("font_color", Color("b8f2a0"))
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.custom_minimum_size.x = BUTTON_SIZE.x
	box.add_child(notice)
	resume_button.pressed.connect(close)
	save_button.pressed.connect(func() -> void: save_requested.emit())
	title_button.pressed.connect(func() -> void: title_requested.emit())


func _button(parent: Control, key: String) -> Button:
	var b := Button.new()
	b.text = ContentDB.text(key)
	b.custom_minimum_size = BUTTON_SIZE
	b.add_theme_font_size_override("font_size", 14)
	parent.add_child(b)
	return b


func open() -> void:
	_opened_msec = Time.get_ticks_msec()
	notice.text = ""
	visible = true
	resume_button.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	_closed_msec = Time.get_ticks_msec()
	closed.emit()


## Mostra o resultado de Salvar ("Jogo salvo!" ou o aviso de falha).
func show_notice(text: String) -> void:
	notice.text = text


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if not just_opened():
			close()


# --- Voltar do Android (GameInput.BACK_HANDLERS) ---------------------------

func is_open() -> bool:
	return visible


func back() -> void:
	if not just_opened():
		close()


func just_closed() -> bool:
	return Time.get_ticks_msec() - _closed_msec < GameInput.BACK_DEBOUNCE_MSEC


## O Voltar do Android chega duas vezes (aviso do sistema e tecla ui_cancel): o
## segundo, logo depois de o menu abrir, não pode fechá-lo (achado no tablet).
func just_opened() -> bool:
	return Time.get_ticks_msec() - _opened_msec < GameInput.BACK_DEBOUNCE_MSEC
