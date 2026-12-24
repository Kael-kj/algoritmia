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
## Dedos na tela agora (índices) e se o gesto atual já teve mais de um dedo
## (auditoria M8A-01: a mão apoiada ou um 2º dedo disparava botões).
var _touches := {}
var _multi_touch := false
## Última posição do dedo ou do mouse (coordenadas da tela do jogo).
var _pointer := Vector2.ZERO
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


## Por que a resposta errada falhou, para a tela mostrar (vazio = o texto padrão).
func wrong_text(_answer: Dictionary) -> String:
	return ""


func show_right(_answer: Dictionary) -> void:
	locked = true


func show_step(_partial: Dictionary, _ok: bool) -> void:
	pass


## Um toque agora vale? Não durante nem logo depois de um arrasto, nem num gesto
## que teve mais de um dedo na tela (M8A-01): só vale o toque de um dedo sozinho.
func tap_allowed() -> bool:
	return not locked and not _dragging and not _multi_touch and Time.get_ticks_msec() - _drag_end_msec > AFTER_DRAG_MSEC


## Conta os dedos. O gesto com 2 ou mais dedos fica marcado até o próximo toque
## que começar com a tela vazia: assim, os botões soltos depois também não valem.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventScreenDrag or event is InputEventScreenTouch:
		_pointer = event.position
	if not event is InputEventScreenTouch:
		return
	if event.pressed:
		if _touches.is_empty():
			_multi_touch = false
		_touches[event.index] = true
		if _touches.size() > 1:
			_multi_touch = true
	else:
		_touches.erase(event.index)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_DRAG_BEGIN:
			_dragging = true
		NOTIFICATION_DRAG_END:
			_dragging = false
			_drag_end_msec = Time.get_ticks_msec()
			_on_drag_end()
		# App em segundo plano ou janela sem foco: um dedo pode nunca ser solto e a
		# contagem ficaria presa (M8A-R2, como o D-pad no M6-05). O próximo toque
		# começa do zero; o gesto que estava marcado continua marcado até lá.
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			_touches.clear()


func _on_drag_end() -> void:
	pass


## O widget trata o próprio gesto de rolar (ordenar: a linha decide entre tocar,
## rolar e arrastar). Os outros deixam a tela rolar a área (auditoria M5B-03).
func handles_own_scroll() -> bool:
	return false


## Área que o gesto de rolar da tela move (null = a área toda do desafio).
func scroll_area() -> ScrollContainer:
	return null


## Resposta já dada e ainda não entregue (montar o programa: Rodar apertado, animação
## rodando). No duelo, sair nesse momento não pode apagar a tentativa (M9-01).
func answer_pending() -> bool:
	return false


## Entrega já a resposta pendente (pula a animação).
func finish_pending() -> void:
	pass


## Voltar (tecla ou Android) com o desafio aberto: true se o widget o usou (ex.: fechar
## um painel próprio). false: a tela fecha o desafio.
func handle_back() -> bool:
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
## Cores que a marca troca por branco.
const MARK_COLORS := ["font_color", "font_disabled_color", "font_hover_color", "font_pressed_color",
	"icon_normal_color", "icon_disabled_color", "icon_hover_color", "icon_pressed_color"]


static func mark(b: Button, state: String) -> void:
	b.set_meta("state", state)
	if state.is_empty():
		b.icon = null
		for s in ["normal", "hover", "pressed", "disabled"]:
			b.remove_theme_stylebox_override(s)
		# As cores que a marca pôs saem junto (o botão desativado volta a parecer desativado).
		for c in MARK_COLORS:
			b.remove_theme_color_override(c)
		if b.has_node(SYNTAX):
			_hide_text(b)
			_place_syntax(b)
		return
	var color: Color = {"right": RIGHT_COLOR, "wrong": WRONG_COLOR, "selected": SELECT_COLOR}[state]
	b.icon = {"right": ICON_RIGHT, "wrong": ICON_WRONG}.get(state, null)
	for s in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color.darkened(0.7) if state != "selected" else Color(0.16, 0.13, 0.20)  # 0.7: contraste AA do código colorido (5c)
		box.border_color = color
		box.set_border_width_all(2)
		box.set_corner_radius_all(3)
		box.content_margin_left = 6
		box.content_margin_right = 6
		b.add_theme_stylebox_override(s, box)
	for c in MARK_COLORS:
		b.add_theme_color_override(c, Color.WHITE)  # o botão desativado não apaga o ícone
	if b.has_node(SYNTAX):
		_hide_text(b)  # o texto colorido fica por cima (Módulo 5c)
		_place_syntax(b)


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


## Rótulo de código em [param font]. Com [param tokens] (Módulo 5c), o texto sai
## colorido; sem, numa cor só.
## Rótulo de código em [param font].
func code_label(text: String, font: Font, tokens: Array = []) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", CODE_FONT_SIZE)
	l.add_theme_color_override("font_color", SyntaxTheme.DEFAULT)
	if not tokens.is_empty():
		colorize(l, tokens)
	return l


# --- Realce de sintaxe (Módulo 5c) ------------------------------------------
# O texto original (Label ou Button) continua lá, transparente: tamanho, quebra
# de linha e toque ficam exatamente como antes. Um RichTextLabel por cima, que
# ignora o mouse, desenha o mesmo texto com as cores.

const SYNTAX := "Syntax"


## Pedaços coloridos do código deste desafio, ou [] (linguagem sem cor).
func syntax_tokens(code: String) -> Array:
	return SyntaxTheme.tokens_for(code, str(challenge.get("language", "")))


## Põe o texto colorido de [param tokens] sobre [param target] (Label ou Button).
static func colorize(target: Control, tokens: Array) -> RichTextLabel:
	var old := target.get_node_or_null(SYNTAX)
	if old:
		target.remove_child(old)
		old.free()
	var r := RichTextLabel.new()
	r.name = SYNTAX
	r.bbcode_enabled = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.clip_contents = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.focus_mode = Control.FOCUS_NONE
	r.add_theme_font_override("normal_font", target.get_theme_font("font"))
	r.add_theme_font_size_override("normal_font_size", target.get_theme_font_size("font_size"))
	r.add_theme_color_override("default_color", SyntaxTheme.DEFAULT)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	if target is Label:
		r.add_theme_constant_override("line_separation", target.get_theme_constant("line_spacing"))
	else:
		r.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r.text = SyntaxTheme.to_bbcode(tokens)
	target.add_child(r)
	_hide_text(target)
	if target is Button:
		_place_syntax(target)
	return r


static func _hide_text(target: Control) -> void:
	var clear := Color(0, 0, 0, 0)
	if target is Label:
		target.add_theme_color_override("font_color", clear)
		target.add_theme_color_override("font_shadow_color", clear)
	else:
		for c in ["font_color", "font_disabled_color", "font_hover_color", "font_pressed_color",
				"font_focus_color", "font_hover_pressed_color"]:
			target.add_theme_color_override(c, clear)


## Alinha o texto colorido com onde o botão desenharia o texto (depois do ícone).
static func _place_syntax(b: Button) -> void:
	var r: RichTextLabel = b.get_node(SYNTAX)
	var box := b.get_theme_stylebox("normal")
	var left := box.get_margin(SIDE_LEFT)
	if b.icon:
		left += ICON_SIZE + b.get_theme_constant("h_separation")
	r.offset_left = left
	r.offset_right = -box.get_margin(SIDE_RIGHT)
	r.offset_top = box.get_margin(SIDE_TOP)
	r.offset_bottom = -box.get_margin(SIDE_BOTTOM)


## ScrollContainer mais próximo acima (a área rolável da tela), ou null.
func scroll_parent() -> ScrollContainer:
	var n := get_parent()
	while n:
		if n is ScrollContainer:
			return n
		n = n.get_parent()
	return null
