class_name ChallengeWidget
extends VBoxContainer
## Base dos widgets da tela de desafio (Módulo 5b). Cada tipo de desafio tem um
## widget que monta a resposta; a ChallengeScreen valida pelo ChallengeService e
## devolve o resultado com show_wrong / show_right / show_step. Widgets não validam.
##
## Dois jeitos de responder:
## - na hora (escolha): o widget emite [signal answered] ao toque;
## - com "Verificar" (lacunas, ordenar): uses_check() é true, o widget avisa
##   [signal changed] e a tela lê current_answer() quando o jogador verifica.
## Achar o bug com conserto tem uma etapa: [signal step] com só a linha.

## Resposta completa para validar.
signal answered(answer: Dictionary)
## Etapa intermediária (achar o bug: a linha, antes do conserto).
signal step(partial: Dictionary)
## A resposta em montagem mudou (a tela atualiza o botão Verificar).
signal changed

## ≥ 48 pt mesmo no Safari do iPhone com as barras visíveis (altura útil ~320 pt:
## 41 × 320 / 270 ≈ 48,6 pt; sem barras, 41 × 1,44 ≈ 59 pt). Auditoria M5A-04.
const BUTTON_HEIGHT := 41
const RIGHT_COLOR := Color("3fbf5f")
const WRONG_COLOR := Color("e5484d")
const SELECT_COLOR := Color("e8c170")
const CODE_BG := Color(0.05, 0.04, 0.07)
const CODE_FONT_SIZE := 11
const ICON_RIGHT := preload("res://assets/art/ui/check.png")
const ICON_WRONG := preload("res://assets/art/ui/cross.png")
## Lado do ícone na tela (px lógicos): 10x10 ampliado.
const ICON_SIZE := 15
## Toque solto até este tempo depois de um arrasto é ignorado (o soltar do
## arrasto não pode virar toque; lição do M3-01).
const AFTER_DRAG_MSEC := 150

var challenge: Dictionary = {}
var shuffle := true
var font_size := 12
var mono: Font
## Resolvido: nada mais muda.
var locked := false

var _dragging := false
var _drag_end_msec := -100000


## Monta o widget para [param c] (desafio já validado pelo linter).
func setup(c: Dictionary, p_shuffle: bool, p_font_size: int, p_mono: Font) -> void:
	for child in get_children():
		remove_child(child)  # sai já: nomes como "Option_a" ficam livres
		child.queue_free()
	challenge = c
	shuffle = p_shuffle
	font_size = p_font_size
	mono = p_mono
	locked = false
	add_theme_constant_override("separation", 3)
	_build()


## Monta os nós do tipo (cada widget implementa).
func _build() -> void:
	pass


## A tela mostra o código do desafio ao lado (escolha). Os outros desenham o próprio código.
func shows_code() -> bool:
	return false


## Este tipo usa o botão "Verificar".
func uses_check() -> bool:
	return false


## A resposta em montagem está completa para verificar.
func can_check() -> bool:
	return false


## A resposta em montagem (para "Verificar").
func current_answer() -> Dictionary:
	return {}


## Controle que fica fixo fora da área com rolagem (ex.: o banco de fichas), ou null.
func dock() -> Control:
	return null


func show_wrong(_answer: Dictionary) -> void:
	pass


func show_right(_answer: Dictionary) -> void:
	locked = true


func show_step(_partial: Dictionary, _ok: bool) -> void:
	pass


## Um toque agora vale? (não durante nem logo depois de um arrasto).
func tap_allowed() -> bool:
	return not locked and not _dragging and Time.get_ticks_msec() - _drag_end_msec > AFTER_DRAG_MSEC


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_DRAG_BEGIN:
			_dragging = true
		NOTIFICATION_DRAG_END:
			_dragging = false
			_drag_end_msec = Time.get_ticks_msec()
			_on_drag_end()


func _on_drag_end() -> void:
	pass


## O widget trata o próprio gesto de rolar (ordenar: a linha decide entre tocar,
## rolar e arrastar). Os outros deixam a tela rolar a área (auditoria M5B-03).
func handles_own_scroll() -> bool:
	return false


## A tela começou a rolar a área com o dedo: nenhum toque vale até soltar.
func begin_scroll_gesture() -> void:
	_dragging = true


## Soltou depois de rolar: o soltar não vira toque (como depois de um arrasto).
func end_scroll_gesture() -> void:
	_dragging = false
	_drag_end_msec = Time.get_ticks_msec()


# --- Peças comuns --------------------------------------------------------

## Botão de toque (≥ BUTTON_HEIGHT) com o texto em [param font] (ou a fonte padrão).
func make_button(text: String, font: Font = null) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(BUTTON_HEIGHT, BUTTON_HEIGHT)
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", ICON_SIZE)
	b.add_theme_font_size_override("font_size", font_size)
	if font:
		b.add_theme_font_override("font", font)
	return b


## Estado visual de [param b]: "right" (✓ verde), "wrong" (✗ vermelho),
## "selected" (borda dourada) ou "" (normal). Ícone E cor (RNF-12).
static func mark(b: Button, state: String) -> void:
	b.set_meta("state", state)
	if state.is_empty():
		b.icon = null
		for s in ["normal", "hover", "pressed", "disabled"]:
			b.remove_theme_stylebox_override(s)
		return
	var color: Color = {"right": RIGHT_COLOR, "wrong": WRONG_COLOR, "selected": SELECT_COLOR}[state]
	b.icon = {"right": ICON_RIGHT, "wrong": ICON_WRONG}.get(state, null)
	for s in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color.darkened(0.55) if state != "selected" else Color(0.16, 0.13, 0.20)
		box.border_color = color
		box.set_border_width_all(2)
		box.set_corner_radius_all(3)
		box.content_margin_left = 6
		box.content_margin_right = 6
		b.add_theme_stylebox_override(s, box)
	for c in ["font_color", "font_disabled_color", "font_hover_color", "font_pressed_color",
			"icon_normal_color", "icon_disabled_color", "icon_hover_color", "icon_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)  # o botão desativado não apaga o ícone


## Painel escuro de código.
static func code_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = CODE_BG
	box.border_color = SELECT_COLOR.darkened(0.5)
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	return box


## Rótulo de código em [param font].
func code_label(text: String, font: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", CODE_FONT_SIZE)
	l.add_theme_color_override("font_color", Color("e6e1d6"))
	return l


## ScrollContainer mais próximo acima (a área rolável da tela), ou null.
func scroll_parent() -> ScrollContainer:
	var n := get_parent()
	while n:
		if n is ScrollContainer:
			return n
		n = n.get_parent()
	return null
