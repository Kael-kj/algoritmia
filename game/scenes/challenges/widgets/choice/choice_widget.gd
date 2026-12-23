class_name ChoiceWidget
extends VBoxContainer
## Botões de opção de multiple_choice e predict_output. Estados: normal, errado
## (ícone ✗ + vermelho, desativado) e certo (ícone ✓ + verde). Ícone E cor
## (RNF-12: não depender só de cor). Não valida: só avisa a escolha.

signal chosen(answer: Dictionary)

## ≥ 48 pt mesmo no Safari do iPhone com as barras visíveis (altura útil ~320 pt:
## 40 × 320 / 270 ≈ 47–49 pt; sem barras, 40 × 1,44 ≈ 58 pt). Auditoria M5A-04.
const BUTTON_HEIGHT := 40
const RIGHT_COLOR := Color("3fbf5f")
const WRONG_COLOR := Color("e5484d")
const ICON_RIGHT := preload("res://assets/art/ui/check.png")
const ICON_WRONG := preload("res://assets/art/ui/cross.png")
## Lado do ícone na tela (px lógicos): 10x10 ampliado.
const ICON_SIZE := 15

## id da opção → Button
var buttons: Dictionary = {}


## Monta os botões. [param shuffle] embaralha a ordem; [param mono] usa a fonte
## de código no texto das opções (prever a saída).
func setup(options: Array, shuffle: bool, font_size: int, mono: Font = null) -> void:
	for child in get_children():
		remove_child(child)  # sai já: o nome "Option_a" fica livre para o novo botão
		child.queue_free()
	buttons.clear()
	add_theme_constant_override("separation", 3)
	var list := options.duplicate()
	if shuffle:
		list.shuffle()
	for o: Dictionary in list:
		var b := Button.new()
		b.name = "Option_" + str(o["id"])
		b.text = str(o["text"])
		b.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# Ícone 10x10 ampliado (pixel art, filtro nearest) para ficar visível no celular.
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", ICON_SIZE)
		b.add_theme_font_size_override("font_size", font_size)
		if mono:
			b.add_theme_font_override("font", mono)
		b.set_meta("option_id", str(o["id"]))
		var id := str(o["id"])
		b.pressed.connect(func() -> void: chosen.emit({"option": id}))
		add_child(b)
		buttons[id] = b


func mark_wrong(id: String) -> void:
	if not buttons.has(id):
		return
	_mark(id, ICON_WRONG, WRONG_COLOR)
	buttons[id].disabled = true


func mark_right(id: String) -> void:
	_mark(id, ICON_RIGHT, RIGHT_COLOR)
	for b: Button in buttons.values():
		b.disabled = true


func _mark(id: String, icon: Texture2D, color: Color) -> void:
	if not buttons.has(id):
		return
	var b: Button = buttons[id]
	b.icon = icon
	b.set_meta("state", "right" if icon == ICON_RIGHT else "wrong")
	for s in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color.darkened(0.55)
		box.border_color = color
		box.set_border_width_all(2)
		box.set_corner_radius_all(3)
		box.content_margin_left = 6
		box.content_margin_right = 6
		b.add_theme_stylebox_override(s, box)
	for c in ["font_color", "font_disabled_color", "font_hover_color", "font_pressed_color",
			"icon_normal_color", "icon_disabled_color", "icon_hover_color", "icon_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)  # o botão desativado não apaga o ícone
