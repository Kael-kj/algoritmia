extends CanvasLayer
## HUD do mundo: joystick de toque, nome do mapa ao entrar e FPS (opcional).

@export var show_fps: bool = true

@onready var joystick: TouchJoystick = %Joystick
@onready var map_title: Label = %MapTitle
@onready var fps: Label = %Fps

var _title_tween: Tween


func _ready() -> void:
	# O joystick aparece em aparelhos de toque (celular, tablet, navegador no celular).
	joystick.visible = DisplayServer.is_touchscreen_available()
	GameInput.touch_joystick = joystick
	fps.visible = show_fps
	map_title.modulate.a = 0.0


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
