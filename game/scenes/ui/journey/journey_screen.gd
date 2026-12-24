class_name JourneyScreen
extends PanelContainer
## Base das telas da jornada no menu de pausa (Módulo 10b): moldura, título,
## corpo e o botão Voltar. Cabe em 480×270; botões com ≥ 48 pt.

## O jogador saiu da tela (Voltar, Esc ou o Voltar do Android).
signal closed

const WIDTH := 456
const HEIGHT := 254
const GOLD := Color("f2c14e")
const DIM := Color("8a8398")
const TEXT := Color("e6e1d6")

var back_button: Button
var body: VBoxContainer
var title_label: Label


func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1e1a2a")
	style.border_color = GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(8)
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	title_label = label(14, GOLD)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title_label)
	body = VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)
	back_button = Button.new()
	back_button.name = "BackButton"
	back_button.text = ContentDB.text("journey_back")
	back_button.custom_minimum_size = Vector2(150, ChallengeWidget.BUTTON_HEIGHT)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back_button.add_theme_font_size_override("font_size", 14)
	back_button.pressed.connect(back)
	box.add_child(back_button)


static func label(font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


## Abre mostrando o estado de agora.
func open() -> void:
	refresh()
	visible = true
	back_button.grab_focus()


## Monta o conteúdo pelo progresso de agora (cada tela faz o seu).
func refresh() -> void:
	pass


## Voltar: sai da tela (o diário antes volta da entrada para a lista).
func back() -> void:
	visible = false
	closed.emit()


## Rolagem que ocupa o espaço que sobra no corpo.
func scroll_box() -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	return list


static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
