class_name ChallengeScreen
extends CanvasLayer
## Tela de desafio (Módulo 5a): enunciado, código, widget do tipo, feedback,
## dicas do mentor (depois do 1º erro, RF-27) e explicação depois do acerto.
## Não valida nada: pergunta ao ChallengeService. Textos vêm do conteúdo
## (desafio e content/pt_BR/ui.json). Interface montada em código.

## A tela fechou; [param completed] é true se o desafio foi resolvido.
signal closed(id: String, completed: bool)

const FONT_SIZE := 12
const CODE_FONT_SIZE := 11
const BUTTON_HEIGHT := ChoiceWidget.BUTTON_HEIGHT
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

var _open_frame := -1
var _mono: FontVariation

var prompt_label: Label
var code_panel: PanelContainer
var code_label: Label
var widget: ChoiceWidget
var message_panel: PanelContainer
var feedback_icon: TextureRect
var portrait: TextureRect
var speaker_label: Label
var message_label: Label
var hint_button: Button
var continue_button: Button
var exit_button: Button
var sound: AudioStreamPlayer


func _ready() -> void:
	layer = 6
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
	challenge_id = id
	challenge = ContentDB.get_challenge(id)
	solved = false
	errors = 0
	hint_index = 0
	_open_frame = Engine.get_process_frames()
	prompt_label.text = challenge["prompt"]
	var code: String = challenge.get("code", "")
	code_panel.visible = not code.is_empty()
	code_label.text = code
	widget.setup(challenge["options"], shuffle, FONT_SIZE, _mono if challenge["type"] == "predict_output" else null)
	message_panel.visible = false
	hint_button.visible = false
	hint_button.disabled = false
	continue_button.visible = false
	exit_button.visible = true
	visible = true
	return true


## Escolhe uma resposta (os botões chamam isto; público para testes).
func choose(answer: Dictionary) -> void:
	if not visible or solved or Engine.get_process_frames() == _open_frame:
		return
	var id := str(answer.get("option", ""))
	if ChallengeService.validate(challenge_id, answer):
		solved = true
		ChallengeService.complete(challenge_id, answer)
		widget.mark_right(id)
		_show_message(ChoiceWidget.ICON_RIGHT, "", "%s %s" % [ContentDB.text("right"), challenge["explanation"]])
		hint_button.visible = false
		exit_button.visible = false
		continue_button.visible = true
		sound.play()
	else:
		errors += 1
		widget.mark_wrong(id)
		_show_message(ChoiceWidget.ICON_WRONG, "", ContentDB.text("wrong"))
		hint_button.visible = true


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
	visible = false
	closed.emit(challenge_id, solved)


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
		margin.add_theme_constant_override("margin_" + side, 6)
	root.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	margin.add_child(col)

	var top := HBoxContainer.new()
	col.add_child(top)
	prompt_label = _label(FONT_SIZE)
	prompt_label.name = "Prompt"
	prompt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(prompt_label)
	exit_button = _button("exit")
	exit_button.name = "Exit"
	exit_button.pressed.connect(close)
	top.add_child(exit_button)

	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 6)
	col.add_child(middle)
	code_panel = PanelContainer.new()
	code_panel.name = "Code"
	code_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_panel.size_flags_stretch_ratio = 1.1
	code_panel.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.07), GOLD.darkened(0.5)))
	middle.add_child(code_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	code_panel.add_child(scroll)
	code_label = Label.new()
	code_label.name = "CodeText"
	code_label.add_theme_font_override("font", _mono)
	code_label.add_theme_font_size_override("font_size", CODE_FONT_SIZE)
	code_label.add_theme_color_override("font_color", Color("e6e1d6"))
	scroll.add_child(code_label)
	widget = ChoiceWidget.new()
	widget.name = "Choice"
	widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	widget.chosen.connect(choose)
	middle.add_child(widget)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 6)
	bottom.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
	col.add_child(bottom)
	message_panel = PanelContainer.new()
	message_panel.name = "Message"
	message_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_panel.add_theme_stylebox_override("panel", _box(PANEL, GOLD))
	bottom.add_child(message_panel)
	var msg_row := HBoxContainer.new()
	msg_row.add_theme_constant_override("separation", 4)
	message_panel.add_child(msg_row)
	feedback_icon = TextureRect.new()
	feedback_icon.name = "FeedbackIcon"
	feedback_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	feedback_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	feedback_icon.custom_minimum_size = Vector2.ONE * ChoiceWidget.ICON_SIZE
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
	bottom.add_child(hint_button)
	continue_button = _button("continue")
	continue_button.name = "Continue"
	continue_button.pressed.connect(close)
	bottom.add_child(continue_button)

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
	b.size_flags_vertical = Control.SIZE_SHRINK_END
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
