extends CanvasLayer
## HUD do mundo: controles de toque (D-pad, A e B; Módulo 6), botão Menu
## (Módulo 7), nome do mapa ao entrar e FPS (opcional).

## O botão Menu foi tocado.
signal menu_pressed

@export var show_fps: bool = true

@onready var touch_controls: TouchControls = %TouchControls
@onready var map_title: Label = %MapTitle
@onready var fps: Label = %Fps

var _title_tween: Tween
var _controls_on := true
var menu_button: Button


func _ready() -> void:
	GameInput.touch_controls = touch_controls
	menu_button = Button.new()
	menu_button.name = "MenuButton"
	menu_button.text = ContentDB.text("menu")
	menu_button.focus_mode = Control.FOCUS_NONE
	menu_button.custom_minimum_size = Vector2(64, 38)  # 38 px ≈ 49 pt (M5A-04)
	menu_button.add_theme_font_size_override("font_size", 12)
	menu_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
	menu_button.pressed.connect(func() -> void: menu_pressed.emit())
	$Root.add_child(menu_button)
	_apply_controls_visibility()
	# FPS: em build de debug, ou no site com ?fps=1 no endereço (testes no iPhone).
	fps.visible = show_fps and (OS.is_debug_build() or _fps_requested_on_web())
	# O FPS fica acima de tudo (diálogo e tela de desafio), para medir com elas abertas.
	var top := CanvasLayer.new()
	top.layer = 20
	add_child(top)
	fps.reparent(top)
	map_title.modulate.a = 0.0


static func _fps_requested_on_web() -> bool:
	if not OS.has_feature("web"):
		return false
	return str(JavaScriptBridge.eval("location.search", true)).contains("fps=1")


func _process(_delta: float) -> void:
	if fps.visible:
		fps.text = "FPS %d" % Engine.get_frames_per_second()


func show_map_title(text: String) -> void:
	map_title.text = text
	if _title_tween:
		_title_tween.kill()
	_title_tween = create_tween()
	_title_tween.tween_property(map_title, "modulate:a", 1.0, 0.3)
	_title_tween.tween_interval(1.6)
	_title_tween.tween_property(map_title, "modulate:a", 0.0, 0.6)


## Mostra/esconde os controles de toque (escondidos durante diálogo, desafio e
## transição: lá o toque é da caixa de diálogo ou da tela de desafio). Só
## aparecem em aparelhos de toque.
func set_controls_visible(on: bool) -> void:
	_controls_on = on
	_apply_controls_visibility()


func _apply_controls_visibility() -> void:
	touch_controls.visible = _controls_on and DisplayServer.is_touchscreen_available()
	if menu_button:
		menu_button.visible = _controls_on


## O letreiro (nome do mapa ou aviso) ainda está na tela?
func title_busy() -> bool:
	return _title_tween != null and _title_tween.is_running()
