extends CanvasLayer
## HUD do mundo: joystick de toque, botão de interagir, nome do mapa ao entrar e
## FPS (opcional).

## O botão de interagir ("Falar" / "Examinar") foi tocado.
signal interact_pressed

@export var show_fps: bool = true

@onready var joystick: TouchJoystick = %Joystick
@onready var map_title: Label = %MapTitle
@onready var fps: Label = %Fps
@onready var interact_button: Button = %Interact

var _title_tween: Tween


func _ready() -> void:
	# O joystick aparece em aparelhos de toque (celular, tablet, navegador no celular).
	joystick.visible = DisplayServer.is_touchscreen_available()
	GameInput.touch_joystick = joystick
	# FPS: em build de debug, ou no site com ?fps=1 no endereço (testes no iPhone).
	fps.visible = show_fps and (OS.is_debug_build() or _fps_requested_on_web())
	# O FPS fica acima de tudo (diálogo e tela de desafio), para medir com elas abertas.
	var top := CanvasLayer.new()
	top.layer = 20
	add_child(top)
	fps.reparent(top)
	map_title.modulate.a = 0.0
	interact_button.pressed.connect(func() -> void: interact_pressed.emit())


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


## Mostra/esconde o botão de interagir (há algo ao alcance e nada em andamento).
func set_interact_visible(on: bool) -> void:
	interact_button.visible = on


## Texto do botão de interagir ("Falar" / "Examinar", de content/pt_BR/ui.json).
func set_interact_text(text: String) -> void:
	interact_button.text = text
