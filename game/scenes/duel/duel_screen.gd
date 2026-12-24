class_name DuelScreen
extends CanvasLayer
## Tela do duelo de lógica (Módulo 9): o herói e o rival com a energia de cada
## um, uma linha de mensagem e as ações Programar, Dica e Fugir. A regra mora em
## DuelRules; o golpe é um desafio aberto na ChallengeScreen em modo duelo (por
## cima desta tela). Não muda o progresso: quem aplica o resultado é o World.
## Textos de content/pt_BR/ui.json; interface montada em código.

## O duelo acabou (ou o herói fugiu). [param state]: DuelRules.State.
signal finished(duel_id: String, state: int)

const FONT_SIZE := 12
const BUTTON_HEIGHT := ChallengeWidget.BUTTON_HEIGHT
const BAR_HEIGHT := 10
const PORTRAIT := 32
const ANIM_TIME := 0.3
const BG := Color(0.07, 0.05, 0.10)
const PANEL := Color(0.13, 0.10, 0.18)
const GOLD := Color("e8c170")
const HIT := Color(1.0, 0.45, 0.45)
const HERO_SPRITE := "hero"
const HERO_FILL := Color("5ab552")
const RIVAL_FILL := Color("e07a3f")
const BAR_BG := Color("2a2233")
## Personagens grandes no meio da tela, um de frente para o outro.
const STAGE_SIZE := 56

## Tela de desafio onde cada golpe é resolvido (o World passa a dele).
var challenge_screen: ChallengeScreen
var rules: DuelRules
var duel: Dictionary = {}
## Experiência que a vitória dá (mostrada no fim; o World soma).
var reward := 0
## Desafio inicial fixo (testes e capturas); -1 sorteia a cada luta (revanche em outra ordem).
var start_index := -1
var _busy := false
var _closed_msec := -100000

var hero_name: Label
var hero_bar: ProgressBar
var hero_value: Label
var hero_panel: PanelContainer
var rival_name: Label
var rival_bar: ProgressBar
var rival_value: Label
var rival_panel: PanelContainer
var rival_portrait: TextureRect
var hero_sprite: TextureRect
var rival_sprite: TextureRect
var message_label: Label
var program_button: Button
var hint_button: Button
var flee_button: Button
var continue_button: Button


func _ready() -> void:
	layer = 5
	add_to_group(GameInput.BACK_HANDLERS)
	visible = false
	_build()


## Aberta e na frente (com o desafio do golpe por cima, o Voltar é dele). Para saber
## se o duelo está em andamento, use [member visible].
func is_open() -> bool:
	return visible and not (challenge_screen != null and challenge_screen.is_open())


## Fechou há pouco (o mesmo Voltar chega como tecla e como aviso do sistema).
func just_closed() -> bool:
	return Time.get_ticks_msec() - _closed_msec < GameInput.BACK_DEBOUNCE_MSEC


func _input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		back()


## Começa o duelo [param d] (de ContentDB.get_duel) com o herói no nível [param level].
func start(d: Dictionary, level: int) -> void:
	duel = d
	var size: int = (d["challenges"] as Array).size()
	var first := start_index if start_index >= 0 else randi() % size
	rules = DuelRules.start(d, level, first)
	reward = int(Progression.DUEL_XP[d["kind"]])
	_busy = false
	hero_name.text = "%s · %s" % [ContentDB.text("duel_you"), ContentDB.text("duel_level") % [level]]
	rival_name.text = d["name"]
	var sheet := CharacterFrames.sheet_path(d["sprite"])
	rival_portrait.texture = CharacterFrames.portrait(load(sheet)) if ResourceLoader.exists(sheet) else null
	rival_sprite.texture = CharacterFrames.frame(load(sheet), 0, MovementMath.Facing.LEFT) if ResourceLoader.exists(sheet) else null
	hero_bar.max_value = rules.hero_max
	rival_bar.max_value = rules.rival_max
	hero_bar.value = rules.hero
	rival_bar.value = rules.rival
	hero_sprite.modulate = Color.WHITE
	rival_sprite.modulate = Color.WHITE
	_update_values()
	_say(ContentDB.text("duel_start") % [d["name"]])
	continue_button.visible = false
	_update_buttons()
	visible = true


## Programar: abre o desafio da vez em modo duelo; a resposta decide o golpe.
func program() -> void:
	if not visible or _busy or rules.is_over() or challenge_screen == null:
		return
	var id := rules.current_challenge()
	if not challenge_screen.open_duel(id, duel["name"]):
		return
	_busy = true
	_update_buttons()
	await challenge_screen.closed
	_busy = false
	var outcome := challenge_screen.duel_outcome
	if outcome.is_empty():
		_update_buttons()  # saiu sem responder: nada acontece
		return
	var diff := int(ContentDB.get_challenge(id).get("difficulty", 1))
	await _show_hit(rules.answer(outcome == "right", diff), "")


## Dica: a próxima dica do desafio da vez; o rival ganha a vez.
func hint() -> void:
	if not visible or _busy or rules.is_over() or not _has_hint():
		return
	var hints: Array = ContentDB.get_challenge(rules.current_challenge()).get("hints", [])
	var text: String = hints[rules.hints_seen]
	await _show_hit(rules.hint(), ContentDB.text("duel_hint_text") % [text])


## Fugir: só contra rival opcional.
func flee() -> void:
	if not visible or _busy or not rules.flee():
		return
	_finish()


## Continuar, depois do fim.
func close() -> void:
	if visible and rules.is_over():
		_finish()


## Voltar do Android: fecha o fim, foge do rival opcional; contra o guardião, avisa.
func back() -> void:
	# O Voltar que fechou o desafio do golpe chega de novo (tecla + aviso do sistema).
	if _busy or not visible or (challenge_screen != null and challenge_screen.just_closed()):
		return
	if rules.is_over():
		close()
	elif rules.can_flee():
		flee()
	else:
		_say(ContentDB.text("duel_no_flee"))


func _finish() -> void:
	visible = false
	_closed_msec = Time.get_ticks_msec()
	finished.emit(duel["id"], rules.state)


func _has_hint() -> bool:
	var hints: Array = ContentDB.get_challenge(rules.current_challenge()).get("hints", [])
	return rules.hints_seen < hints.size()


## Mostra o golpe [param hit] ({"target", "damage"}) com a barra descendo.
func _show_hit(hit: Dictionary, before: String) -> void:
	if hit.is_empty():
		return
	_busy = true
	_update_buttons()
	var to_rival: bool = hit["target"] == "rival"
	var text := ContentDB.text("duel_you_hit") % [duel["name"], hit["damage"]] if to_rival \
		else ContentDB.text("duel_rival_hit") % [duel["name"], hit["damage"]]
	_say(text if before.is_empty() else "%s %s" % [before, text])
	var bar := rival_bar if to_rival else hero_bar
	var panel := rival_sprite if to_rival else hero_sprite
	var tw := create_tween()
	tw.tween_property(bar, "value", float(rules.rival if to_rival else rules.hero), ANIM_TIME)
	tw.parallel().tween_property(panel, "modulate", HIT, ANIM_TIME / 2)
	tw.tween_property(panel, "modulate", Color.WHITE, ANIM_TIME / 2)
	await tw.finished
	_update_values()
	_busy = false
	if rules.is_over():
		_show_end()
	_update_buttons()


func _show_end() -> void:
	match rules.state:
		DuelRules.State.WON:
			var text := ContentDB.text("duel_won") % [duel["name"], reward]
			var before := GameState.level()
			var after := Progression.level_of(Progression.clamp_xp(GameState.xp + reward))
			if after > before:
				text += " " + ContentDB.text("duel_level_up") % [after]
			if duel.has("seal"):
				text += " " + ContentDB.text("duel_seal") % [int(duel["seal"])]
			_say(text)
		DuelRules.State.LOST:
			_say(ContentDB.text("duel_lost"))
	continue_button.visible = true


func _update_values() -> void:
	hero_value.text = "%d/%d" % [rules.hero, rules.hero_max]
	rival_value.text = "%d/%d" % [rules.rival, rules.rival_max]


func _update_buttons() -> void:
	var over := rules == null or rules.is_over()
	for b in [program_button, hint_button, flee_button]:
		b.visible = not over
	program_button.disabled = _busy
	hint_button.disabled = _busy or (rules != null and not _has_hint())
	flee_button.disabled = _busy or rules == null or not rules.can_flee()


func _say(text: String) -> void:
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
	root.add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	root.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	margin.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	col.add_child(top)
	var hero := _fighter(HERO_SPRITE, HERO_FILL)
	hero_panel = hero["panel"]
	hero_panel.name = "Hero"
	hero_name = hero["name"]
	hero_bar = hero["bar"]
	hero_value = hero["value"]
	top.add_child(hero_panel)
	var rival := _fighter("", RIVAL_FILL)
	rival_panel = rival["panel"]
	rival_panel.name = "Rival"
	rival_name = rival["name"]
	rival_bar = rival["bar"]
	rival_value = rival["value"]
	rival_portrait = rival["portrait"]
	top.add_child(rival_panel)

	var stage := HBoxContainer.new()
	stage.name = "Stage"
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(stage)
	hero_sprite = _stage_sprite()
	hero_sprite.texture = CharacterFrames.frame(load(CharacterFrames.sheet_path(HERO_SPRITE)), 0, MovementMath.Facing.RIGHT)
	stage.add_child(hero_sprite)
	rival_sprite = _stage_sprite()
	stage.add_child(rival_sprite)

	var msg := PanelContainer.new()
	msg.add_theme_stylebox_override("panel", _box(PANEL, GOLD))
	msg.custom_minimum_size.y = 40
	col.add_child(msg)
	message_label = Label.new()
	message_label.name = "Message"
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", FONT_SIZE)
	msg.add_child(message_label)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	col.add_child(bar)
	program_button = _button("Program", "duel_program", program, bar)
	hint_button = _button("Hint", "duel_hint", hint, bar)
	flee_button = _button("Flee", "duel_flee", flee, bar)
	continue_button = _button("Continue", "continue", close, bar)


func _fighter(sprite: String, fill: Color) -> Dictionary:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(PANEL, GOLD))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	panel.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	v.add_child(h)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(PORTRAIT, PORTRAIT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not sprite.is_empty():
		pic.texture = CharacterFrames.portrait(load(CharacterFrames.sheet_path(sprite)))
	h.add_child(pic)
	var name := Label.new()
	name.name = "Name"
	name.add_theme_font_size_override("font_size", FONT_SIZE)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.clip_text = true
	h.add_child(name)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	v.add_child(row)
	var bar := ProgressBar.new()
	bar.name = "Energy"
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, BAR_HEIGHT)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	fg.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("fill", fg)
	var bgs := StyleBoxFlat.new()
	bgs.bg_color = BAR_BG
	bgs.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("background", bgs)
	row.add_child(bar)
	var value := Label.new()
	value.name = "Value"
	value.add_theme_font_size_override("font_size", FONT_SIZE)
	row.add_child(value)
	return {"panel": panel, "name": name, "bar": bar, "value": value, "portrait": pic}


func _stage_sprite() -> TextureRect:
	var t := TextureRect.new()
	t.custom_minimum_size = Vector2(STAGE_SIZE, STAGE_SIZE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return t


func _button(node_name: String, text_key: String, action: Callable, row: HBoxContainer) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = ContentDB.text(text_key)
	b.custom_minimum_size = Vector2(64, BUTTON_HEIGHT)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", FONT_SIZE)
	b.pressed.connect(action)
	row.add_child(b)
	return b


func _box(bg_color: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg_color
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	return box
