class_name TitleScreen
extends Control
## Tela de título (Módulo 7): Continuar (só com save), Novo jogo (confirma se
## já há save) e a versão. Avisos do SaveManager (save danificado, versão mais
## nova, falha ao gravar) aparecem aqui. Textos de content/pt_BR/ui.json.
## Em build de debug, também o botão do spike de plataformas (Módulo 1).

const WORLD_SCENE := "res://scenes/world/world.tscn"
const SPIKE_SCENE := "res://scenes/spike/spike.tscn"
const BUTTON_SIZE := Vector2(170, 38)  # 38 px ≈ 49 pt no pior caso do Safari (M5A-04)
const WARNINGS := {
	SaveManager.Warning.DAMAGED_RESTORED: "warn_save_restored",
	SaveManager.Warning.DAMAGED_LOST: "warn_save_lost",
	SaveManager.Warning.TOO_NEW: "warn_save_too_new",
	SaveManager.Warning.WRITE_FAILED: "save_failed",
}

var continue_button: Button
var new_button: Button
var summary_label: Label
var warning_label: Label
var confirm_panel: PanelContainer
var confirm_yes: Button
var confirm_no: Button

var _save: Dictionary = {}
var _closed_msec := -100000
## Troca de cena (os testes trocam por um registro, para não sair da cena do GUT).
var change_scene: Callable


func _ready() -> void:
	GameState.counting = false
	add_to_group(GameInput.BACK_HANDLERS)
	var bg := ColorRect.new()
	bg.color = Color("2b1d3a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)
	var title := Label.new()
	title.text = ProjectSettings.get_setting("application/config/name", "")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("f2c14e"))
	box.add_child(title)
	continue_button = _button(box, "continue")
	summary_label = _label(box, 10, Color("b8b0c8"))
	new_button = _button(box, "new_game")
	if OS.is_debug_build():
		var spike := Button.new()
		spike.text = "Spike"
		spike.focus_mode = Control.FOCUS_NONE
		spike.add_theme_font_size_override("font_size", 9)
		spike.pressed.connect(_go.bind(SPIKE_SCENE))
		box.add_child(spike)
	warning_label = _label(box, 10, Color("ffb3a0"))
	warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warning_label.custom_minimum_size.x = 300
	var version := _label(box, 9, Color("8a8199"))
	version.text = "v%s" % ProjectSettings.get_setting("application/config/version")
	_build_confirm()
	continue_button.pressed.connect(continue_game)
	new_button.pressed.connect(_on_new_pressed)
	refresh()


func _button(parent: Control, key: String) -> Button:
	var b := Button.new()
	b.text = ContentDB.text(key)
	b.custom_minimum_size = BUTTON_SIZE
	b.add_theme_font_size_override("font_size", 14)
	parent.add_child(b)
	return b


func _label(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _build_confirm() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	# A camada cobre a tela toda: sem IGNORE, engoliria os toques dos botões de
	# baixo mesmo com o painel escondido.
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	confirm_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1e1a2a")
	style.border_color = Color("f2c14e")
	style.set_border_width_all(2)
	style.set_content_margin_all(12)
	confirm_panel.add_theme_stylebox_override("panel", style)
	confirm_panel.visible = false
	center.add_child(confirm_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	confirm_panel.add_child(box)
	var text := _label(box, 12, Color.WHITE)
	text.text = ContentDB.text("confirm_new_game")
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 280
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	confirm_no = _button(row, "no")
	confirm_no.custom_minimum_size.x = 110
	confirm_yes = _button(row, "yes_new_game")
	confirm_yes.custom_minimum_size.x = 150
	confirm_no.pressed.connect(close_confirm)
	confirm_yes.pressed.connect(start_new_game)



func close_confirm() -> void:
	if confirm_panel.visible:
		confirm_panel.visible = false
		_closed_msec = Time.get_ticks_msec()
		new_button.grab_focus()


func _input(event: InputEvent) -> void:
	if confirm_panel.visible and event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		close_confirm()


# --- Voltar do Android (GameInput.BACK_HANDLERS): fecha a confirmação ---------

func is_open() -> bool:
	return confirm_panel.visible


func back() -> void:
	close_confirm()


func just_closed() -> bool:
	return Time.get_ticks_msec() - _closed_msec < GameInput.BACK_DEBOUNCE_MSEC


## Relê o save e atualiza Continuar, o resumo e o aviso.
func refresh() -> void:
	_save = SaveManager.load_game()
	continue_button.visible = not _save.is_empty()
	summary_label.visible = continue_button.visible
	if continue_button.visible:
		summary_label.text = ContentDB.text("save_summary") % [_map_name(_save["map"]), int(_save["play_seconds"]) / 60]
		continue_button.grab_focus()
	else:
		new_button.grab_focus()
	var key: String = WARNINGS.get(SaveManager.warning, "")
	warning_label.text = ContentDB.text(key) if not key.is_empty() else ""
	warning_label.visible = not key.is_empty()


func continue_game() -> void:
	if _save.is_empty():
		return
	GameState.reset()
	GameState.pending_save = _save
	SaveManager.warning = SaveManager.Warning.NONE
	_go(WORLD_SCENE)


func _on_new_pressed() -> void:
	# Só pede confirmação se há progresso a perder (um save de versão mais nova
	# nunca é sobrescrito: o novo jogo roda sem gravar, SaveManager.read_only).
	if continue_button.visible:
		confirm_panel.visible = true
		confirm_no.grab_focus()
	else:
		start_new_game()


## O save antigo não é apagado aqui: a 1ª gravação do jogo novo (ao carregar o
## mapa) o substitui, e ele fica como save.bak. Se o jogo fechar antes, nada se perde.
func start_new_game() -> void:
	GameState.reset()
	SaveManager.warning = SaveManager.Warning.NONE
	_go(WORLD_SCENE)


func _go(scene: String) -> void:
	if change_scene.is_valid():
		change_scene.call(scene)
	else:
		get_tree().change_scene_to_file(scene)


func _map_name(map_id: String) -> String:
	var data := MapData.load_file(World.MAP_DIR % [map_id, map_id])
	return data.display_name if data.error.is_empty() else map_id
