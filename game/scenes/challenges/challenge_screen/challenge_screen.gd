class_name ChallengeScreen
extends CanvasLayer
## Tela de desafio (Módulos 5a e 5b): enunciado, código, widget do tipo, feedback,
## dicas do mentor (depois do 1º erro, RF-27) e explicação depois do acerto.
## Não valida nada: pergunta ao ChallengeService. Textos vêm do conteúdo
## (desafio e content/pt_BR/ui.json). Interface montada em código.
##
## Layout (auditoria M5A-01): enunciado, código e opções ficam numa área com
## rolagem; a barra de baixo cresce com a mensagem (até um teto, depois rola) e os botões Dica,
## Sair e Continuar sempre à vista, para qualquer tamanho de conteúdo aceito
## pelo linter. Esc / Voltar do Android também fecham.
##
## O widget vem do tipo do desafio (ChallengeService.widget_of → WIDGETS). Os de
## lacunas e ordenar usam o botão Verificar; achar o bug com conserto tem uma
## etapa (a linha), conferida por ChallengeService.check_step.

## A tela fechou; [param completed] é true se o desafio foi resolvido.
signal closed(id: String, completed: bool)

const FONT_SIZE := 12
const CODE_FONT_SIZE := 11
const BUTTON_HEIGHT := ChallengeWidget.BUTTON_HEIGHT
## Nome do widget (ChallengeService.SUPPORTED) → script.
const WIDGETS := {
	"choice": preload("res://scenes/challenges/widgets/choice/choice_widget.gd"),
	"fill_blanks": preload("res://scenes/challenges/widgets/fill_blanks/fill_blanks_widget.gd"),
	"order_lines": preload("res://scenes/challenges/widgets/order_lines/order_lines_widget.gd"),
	"find_bug": preload("res://scenes/challenges/widgets/find_bug/find_bug_widget.gd"),
	"program": preload("res://scenes/challenges/widgets/program/program_widget.gd"),
}
## Altura mínima da barra de baixo (mensagem + botões), em px lógicos. A barra
## cresce com a mensagem até BAR_MAX_HEIGHT; além disso a mensagem rola (M5A-R1).
const BAR_HEIGHT := 46
const BAR_MAX_HEIGHT := 110
## Código lado a lado com as opções só se couber na coluna; senão, em cima.
const SIDE_BY_SIDE_MAX_COLUMNS := 32
const SIDE_BY_SIDE_MAX_LINES := 7
const MONO_PATH := "res://assets/fonts/jetbrains_mono/JetBrainsMono-Regular.ttf"
const SOUND_RIGHT := preload("res://assets/audio/kenney_interface_sounds/confirmation_001.ogg")
const BG := Color(0.07, 0.05, 0.10)  # opaco: nada do mundo aparece atrás do texto
const PANEL := Color(0.13, 0.10, 0.18)
const GOLD := Color("e8c170")

## Embaralhar as opções ao abrir (os testes desligam).
var shuffle := true

var challenge_id := ""
var challenge: Dictionary = {}
var solved := false
var errors := 0
var hint_index := 0
## Modo duelo (Módulo 9): uma tentativa, sem Dica, sem marcar o desafio como
## concluído. [member duel_outcome]: "" (saiu sem responder), "right" ou "wrong".
var duel_mode := false
var duel_outcome := ""
var _duel_rival := ""

var _open_frame := -1
var _closed_msec := -100000
var _mono: FontVariation

var body: ScrollContainer
var prompt_label: Label
var middle: GridContainer
var code_panel: PanelContainer
var code_label: Label
var widget: ChallengeWidget
## Lugar fixo (fora da rolagem) para o que o widget pede: o banco de fichas.
var dock_slot: VBoxContainer
var check_button: Button
## Última resposta verificada e errada: Verificar só volta depois de mudar algo.
var _wrong_answer: Dictionary = {}
## Gesto de rolar a área com o dedo (auditoria M5B-03).
const SCROLL_THRESHOLD := 6.0
const NO_TOUCH := Vector2(-1.0e9, -1.0e9)
var _touch_start := NO_TOUCH
var _touch_scrolling := false
var _scroll_rest := 0.0
var message_scroll: ScrollContainer
var message_panel: PanelContainer
var feedback_icon: TextureRect
## Quando o widget usou o Voltar pela última vez (M8B-01).
var _widget_back_msec := -100000
var portrait: TextureRect
var speaker_label: Label
var message_label: Label
var hint_button: Button
var exit_button: Button
var continue_button: Button
var sound: AudioStreamPlayer


func _ready() -> void:
	layer = 6
	add_to_group(GameInput.BACK_HANDLERS)
	visible = false
	_mono = FontVariation.new()
	_mono.base_font = load(MONO_PATH)
	# Sem ligaduras: "!=" e "<=" aparecem como o aluno digita.
	var ts := TextServerManager.get_primary_interface()
	_mono.opentype_features = {ts.name_to_tag("calt"): 0, ts.name_to_tag("liga"): 0}
	_build()


func is_open() -> bool:
	return visible


## Abre o desafio [param id]. Devolve false (com erro no log) se não puder abrir.
func open(id: String) -> bool:
	if not ChallengeService.can_open(id):
		push_error("ChallengeScreen: desafio '%s' inexistente ou sem tela ainda" % [id])
		return false
	show_challenge(id, ContentDB.get_challenge(id), ChallengeService.widget_of(id))
	return true


## Abre [param id] como golpe de um duelo contra [param rival_name] (Módulo 9).
func open_duel(id: String, rival_name: String) -> bool:
	if not open(id):
		return false
	duel_mode = true
	duel_outcome = ""
	_duel_rival = rival_name
	return true


## Mostra [param c] (desafio já validado pelo linter). Público para testes de layout.
func show_challenge(id: String, c: Dictionary, kind: String = "choice") -> void:
	challenge_id = id
	challenge = c
	solved = false
	duel_mode = false
	duel_outcome = ""
	errors = 0
	hint_index = 0
	_open_frame = Engine.get_process_frames()
	prompt_label.text = c["prompt"]
	_wrong_answer = {}
	_make_widget(kind)
	widget.setup(c, shuffle, FONT_SIZE, _mono)
	var code: String = c.get("code", "") if widget.shows_code() else ""
	code_panel.visible = not code.is_empty()
	code_label.text = code
	_color_code(code, str(c.get("language", "")))
	middle.columns = 2 if _fits_beside(code) else 1
	var dock := widget.dock()
	if dock:
		dock_slot.add_child(dock)
	dock_slot.visible = dock != null
	check_button.visible = widget.uses_check()
	_update_check()
	message_panel.visible = false
	message_scroll.custom_minimum_size.y = BAR_HEIGHT  # volta ao tamanho mínimo (M5A-S2)
	hint_button.visible = false
	hint_button.disabled = false
	continue_button.visible = false
	exit_button.visible = true
	body.scroll_vertical = 0
	visible = true


## Escolhe uma resposta (os botões chamam isto; público para testes).
func choose(answer: Dictionary) -> void:
	if not visible or solved or not duel_outcome.is_empty() or Engine.get_process_frames() == _open_frame:
		return
	if ChallengeService.validate(challenge_id, answer):
		if duel_mode:
			duel_outcome = "right"
		else:
			solved = true
			ChallengeService.complete(challenge_id, answer)
		widget.show_right(answer)
		_show_message(ChallengeWidget.ICON_RIGHT, "", "%s %s" % [ContentDB.text("right"), challenge["explanation"]])
		hint_button.visible = false
		exit_button.visible = false
		check_button.visible = false
		continue_button.visible = true
		sound.play()
	else:
		_wrong(answer)
		widget.show_wrong(answer)
	_update_check()


## Verificar (lacunas, ordenar): valida a resposta montada no widget.
func check() -> void:
	if widget and widget.uses_check() and widget.can_check():
		choose(widget.current_answer())


## Etapa do widget (achar o bug: a linha antes do conserto).
func on_step(partial: Dictionary) -> void:
	if not visible or solved or not duel_outcome.is_empty() or Engine.get_process_frames() == _open_frame:
		return
	var ok := ChallengeService.check_step(challenge_id, partial)
	widget.show_step(partial, ok)
	if ok:
		message_panel.visible = false
		message_scroll.custom_minimum_size.y = BAR_HEIGHT  # barra volta ao mínimo (M5B-09)
	else:
		_wrong(partial)


func _wrong(answer: Dictionary) -> void:
	errors += 1
	_wrong_answer = answer.duplicate(true)
	var why := widget.wrong_text(answer) if widget else ""
	if duel_mode:
		# O primeiro erro decide o golpe: o rival acerta. Sem a explicação, porque o
		# mesmo desafio volta em seguida (Módulo 10c, M10C-01); ela aparece no acerto.
		duel_outcome = "wrong"
		var parts := [ContentDB.text("duel_wrong") % [_duel_rival], why]
		_show_message(ChallengeWidget.ICON_WRONG, "", " ".join(parts.filter(func(p): return not str(p).is_empty())))
		exit_button.visible = false
		check_button.visible = false
		continue_button.visible = true
		return
	_show_message(ChallengeWidget.ICON_WRONG, "", why if not why.is_empty() else ContentDB.text("wrong"))
	hint_button.visible = true


## Verificar só fica ativo com a resposta completa e diferente da última errada.
func _update_check() -> void:
	if not check_button or not widget:
		return
	check_button.disabled = solved or not duel_outcome.is_empty() or not widget.can_check() \
		or (widget.uses_check() and widget.current_answer() == _wrong_answer)


func _make_widget(kind: String) -> void:
	if widget:
		widget.get_parent().remove_child(widget)
		widget.queue_free()
	for child in dock_slot.get_children():
		dock_slot.remove_child(child)
		child.queue_free()
	widget = WIDGETS.get(kind, WIDGETS["choice"]).new()
	widget.name = "Widget"
	widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	widget.answered.connect(choose)
	widget.step.connect(on_step)
	widget.changed.connect(_update_check)
	middle.add_child(widget)


## Mostra a próxima dica, na voz do mentor.
func show_hint() -> void:
	if not visible or solved:
		return
	var hints: Array = challenge["hints"]
	var mentor := ContentDB.mentor()
	var text: String = hints[hint_index] if hint_index < hints.size() else ContentDB.text("no_more_hints")
	hint_index += 1
	_show_message(null, mentor.get("name", ""), text, mentor.get("sprite", ""))
	if hint_index > hints.size():
		hint_button.disabled = true


func close() -> void:
	if not visible:
		return
	# Duelo: Rodar já apertado vale como resposta; sair só pula a animação (M9-01).
	if duel_mode and duel_outcome.is_empty() and widget and widget.answer_pending():
		widget.finish_pending()
		_widget_back_msec = Time.get_ticks_msec()  # o mesmo Voltar repetido não fecha a explicação
		return
	visible = false
	_closed_msec = Time.get_ticks_msec()
	closed.emit(challenge_id, solved)


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_on_back()
		return
	_scroll_gesture(event)


## Rolar a área do desafio com o dedo, mesmo começando sobre um botão (opções,
## linhas, lacunas): os botões seguram o toque e o ScrollContainer não o vê
## (auditoria M5B-03). Um movimento vertical a partir de SCROLL_THRESHOLD rola a
## área, e o soltar não vale como toque. Ordenar trata o próprio gesto.
func _scroll_gesture(event: InputEvent) -> void:
	if not visible or not widget or widget.handles_own_scroll():
		return
	# Montar o programa (8a): o dedo rola a lista do programa, não a área toda.
	var area: ScrollContainer = widget.scroll_area() if widget.scroll_area() else body
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			# Na barra de rolagem, quem rola é ela (com o mouse): o gesto não entra (M5B-R1).
			var bar := area.get_v_scroll_bar()
			var on_bar := bar.visible and bar.get_global_rect().has_point(event.position)
			var inside := area.get_global_rect().has_point(event.position)
			_touch_start = event.position if inside and not on_bar else NO_TOUCH
			_touch_scrolling = false
			_scroll_rest = 0.0
		else:
			if _touch_scrolling:
				widget.end_scroll_gesture()
			_touch_start = NO_TOUCH
			_touch_scrolling = false
	elif event is InputEventMouseMotion and _touch_start != NO_TOUCH \
			and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if get_viewport().gui_is_dragging():  # arrastando uma ficha: não rola
			_touch_start = NO_TOUCH
			return
		if not _touch_scrolling and absf(event.position.y - _touch_start.y) >= SCROLL_THRESHOLD:
			_touch_scrolling = true
			widget.begin_scroll_gesture()
		if _touch_scrolling:
			_scroll_rest -= event.relative.y
			var step := int(_scroll_rest)  # a fração fica para o próximo (dedo lento)
			area.scroll_vertical += step
			_scroll_rest -= step
			# Só este gesto rola: o arrasto nativo do ScrollContainer (tela de toque,
			# começando fora dos botões) não soma por cima (M5B-R2).
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _touch_scrolling:
		get_viewport().set_input_as_handled()


## Voltar do Android com a tela aberta (chamado pelo GameInput).
func back() -> void:
	_on_back()


## Voltar (tecla ou Android): o widget pode usá-lo antes (ex.: fechar o painel de
## condição, M8B-01); senão, fecha a tela. O mesmo Voltar chega como tecla e como
## aviso do sistema: o segundo, logo depois de o widget usar o primeiro, não fecha.
func _on_back() -> void:
	if Time.get_ticks_msec() - _widget_back_msec < GameInput.BACK_DEBOUNCE_MSEC:
		return
	if widget and widget.handle_back():
		_widget_back_msec = Time.get_ticks_msec()
		return
	close()


## Fechou há pouco (o mesmo Voltar chega como tecla e como aviso do sistema).
func just_closed() -> bool:
	return Time.get_ticks_msec() - _closed_msec < GameInput.BACK_DEBOUNCE_MSEC


func _process(_delta: float) -> void:
	if visible and message_panel.visible:
		_fit_message()


## A barra acompanha a altura da mensagem, entre BAR_HEIGHT e BAR_MAX_HEIGHT.
func _fit_message() -> void:
	var h := clampf(message_panel.get_combined_minimum_size().y, BAR_HEIGHT, BAR_MAX_HEIGHT)
	if not is_equal_approx(message_scroll.custom_minimum_size.y, h):
		message_scroll.custom_minimum_size.y = h


func _fits_beside(code: String) -> bool:
	if code.is_empty():
		return false
	var lines := code.split("\n")
	if lines.size() > SIDE_BY_SIDE_MAX_LINES:
		return false
	for line in lines:
		if line.length() > SIDE_BY_SIDE_MAX_COLUMNS:
			return false
	return true


func _show_message(icon: Texture2D, speaker: String, text: String, sprite: String = "") -> void:
	message_panel.visible = true
	feedback_icon.texture = icon
	feedback_icon.visible = icon != null
	speaker_label.text = speaker
	speaker_label.visible = not speaker.is_empty()
	var sheet := CharacterFrames.sheet_path(sprite) if not sprite.is_empty() else ""
	portrait.visible = not sheet.is_empty() and ResourceLoader.exists(sheet)
	if portrait.visible:
		portrait.texture = CharacterFrames.portrait(load(sheet))
	message_label.text = text
	message_scroll.scroll_vertical = 0
	_fit_message()


# --- Montagem da interface ------------------------------------------------

func _build() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP  # o toque não passa para o mundo
	add_child(root)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 4)
	root.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	margin.add_child(col)

	# Área rolável: enunciado + código + opções.
	body = ScrollContainer.new()
	body.name = "Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(body)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 3)
	body.add_child(content)
	prompt_label = _label(FONT_SIZE)
	prompt_label.name = "Prompt"
	prompt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(prompt_label)
	middle = GridContainer.new()
	middle.name = "Middle"
	middle.columns = 2
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("h_separation", 6)
	middle.add_theme_constant_override("v_separation", 4)
	content.add_child(middle)
	code_panel = PanelContainer.new()
	code_panel.name = "Code"
	code_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_panel.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.07), GOLD.darkened(0.5)))
	middle.add_child(code_panel)
	code_label = Label.new()
	code_label.name = "CodeText"
	code_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN  # código começa no topo do painel
	code_label.add_theme_font_override("font", _mono)
	code_label.add_theme_font_size_override("font_size", CODE_FONT_SIZE)
	code_label.add_theme_color_override("font_color", Color("e6e1d6"))
	code_panel.add_child(code_label)
	# O widget do tipo entra em "middle" a cada desafio (_make_widget).

	# Lugar fixo para o banco de fichas (fora da rolagem).
	dock_slot = VBoxContainer.new()
	dock_slot.name = "Dock"
	dock_slot.visible = false
	col.add_child(dock_slot)

	# Barra fixa: mensagem (rolável) + botões sempre visíveis.
	var bar := HBoxContainer.new()
	bar.name = "Bar"
	bar.add_theme_constant_override("separation", 6)
	bar.custom_minimum_size = Vector2(0, BAR_HEIGHT)
	col.add_child(bar)
	message_scroll = ScrollContainer.new()
	message_scroll.name = "MessageScroll"
	message_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	message_scroll.custom_minimum_size = Vector2(0, BAR_HEIGHT)
	bar.add_child(message_scroll)
	message_panel = PanelContainer.new()
	message_panel.name = "Message"
	message_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	message_panel.add_theme_stylebox_override("panel", _box(PANEL, GOLD))
	message_scroll.add_child(message_panel)
	var msg_row := HBoxContainer.new()
	msg_row.add_theme_constant_override("separation", 4)
	message_panel.add_child(msg_row)
	feedback_icon = TextureRect.new()
	feedback_icon.name = "FeedbackIcon"
	feedback_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	feedback_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	feedback_icon.custom_minimum_size = Vector2.ONE * ChallengeWidget.ICON_SIZE
	msg_row.add_child(feedback_icon)
	portrait = TextureRect.new()
	portrait.name = "Portrait"
	portrait.custom_minimum_size = Vector2(24, 20)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	msg_row.add_child(portrait)
	var msg_col := VBoxContainer.new()
	msg_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msg_col.add_theme_constant_override("separation", 0)
	msg_row.add_child(msg_col)
	speaker_label = _label(10)
	speaker_label.name = "Speaker"
	speaker_label.add_theme_color_override("font_color", GOLD)
	msg_col.add_child(speaker_label)
	message_label = _label(FONT_SIZE - 1)
	message_label.name = "MessageText"
	msg_col.add_child(message_label)
	hint_button = _button("hint")
	hint_button.name = "Hint"
	hint_button.pressed.connect(show_hint)
	bar.add_child(hint_button)
	check_button = _button("check")
	check_button.name = "Check"
	check_button.pressed.connect(check)
	bar.add_child(check_button)
	exit_button = _button("exit")
	exit_button.name = "Exit"
	exit_button.pressed.connect(close)
	bar.add_child(exit_button)
	continue_button = _button("continue")
	continue_button.name = "Continue"
	continue_button.pressed.connect(close)
	bar.add_child(continue_button)

	sound = AudioStreamPlayer.new()
	sound.stream = SOUND_RIGHT
	add_child(sound)


func _label(size: int) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	return l


func _button(text_key: String) -> Button:
	var b := Button.new()
	b.text = ContentDB.text(text_key)
	b.custom_minimum_size = Vector2(64, BUTTON_HEIGHT)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", FONT_SIZE)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	return box


## Realce de sintaxe do painel de código (Módulo 5c).
func _color_code(code: String, language: String) -> void:
	var tokens := SyntaxTheme.tokens_for(code, language)
	var old := code_label.get_node_or_null(ChallengeWidget.SYNTAX)
	if old:
		code_label.remove_child(old)
		old.free()
	code_label.add_theme_color_override("font_color", SyntaxTheme.DEFAULT)
	if not tokens.is_empty():
		ChallengeWidget.colorize(code_label, tokens)
