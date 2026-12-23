extends CanvasLayer
## HUD do mundo: controles de toque (D-pad, A e B; Módulo 6), nome do mapa ao
## entrar e FPS (opcional).

@export var show_fps: bool = true

@onready var touch_controls: TouchControls = %TouchControls
@onready var map_title: Label = %MapTitle
@onready var fps: Label = %Fps

var _title_tween: Tween
var _controls_on := true


func _ready() -> void:
	GameInput.touch_controls = touch_controls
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
