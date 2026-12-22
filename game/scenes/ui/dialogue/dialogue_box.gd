class_name DialogueBox
extends CanvasLayer
## Caixa de diálogo: nome, retrato opcional e texto que aparece letra por letra.
## Toque/clique ou a ação "interact": completa o texto; de novo: próxima fala.
## No fim emite [signal finished] com as ações da variante escolhida.

signal finished(actions: Array)

const CHARS_PER_SECOND := 45.0

var _runner: DialogueRunner
var _shown: float = 0.0
var _open_frame: int = -1
var _last_advance_frame: int = -1

@onready var panel: Control = %Panel
@onready var name_label: Label = %Name
@onready var text_label: Label = %Text
@onready var portrait: TextureRect = %Portrait
@onready var more: Label = %More


func _ready() -> void:
	visible = false
	%Catcher.gui_input.connect(_on_catcher_input)


func is_open() -> bool:
	return visible


## Abre o diálogo [param id] do [param runner]. Devolve false se não existir.
func open(runner: DialogueRunner, id: String) -> bool:
	if not runner.start(id, GameState.has_flag):
		push_error("Diálogo: " + runner.error)
		return false
	_runner = runner
	_open_frame = Engine.get_process_frames()
	visible = true
	_show_next()
	return true


func _process(delta: float) -> void:
	if not visible or _typing_done():
		return
	_shown += delta * CHARS_PER_SECOND
	text_label.visible_characters = int(_shown)
	more.visible = _typing_done()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		advance()


func _on_catcher_input(event: InputEvent) -> void:
	# Só clique: o toque na tela chega como clique emulado (emulate_mouse_from_touch);
	# tratar também o InputEventScreenTouch faria um toque avançar duas vezes.
	if event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		advance()


## Completa a fala atual ou passa para a próxima (público para testes).
## No máximo um avanço por quadro, e nunca no quadro em que o diálogo abriu.
func advance() -> void:
	var frame := Engine.get_process_frames()
	if not visible or frame == _open_frame or frame == _last_advance_frame:
		return
	_last_advance_frame = frame
	if not _typing_done():
		_shown = text_label.text.length()
		text_label.visible_characters = -1
		more.visible = true
		return
	_show_next()


func _show_next() -> void:
	var line := _runner.next()
	if line.is_empty():
		visible = false
		finished.emit(_runner.actions())
		return
	name_label.text = line["name"]
	name_label.visible = not line["name"].is_empty()
	var sprite: String = line["sprite"]
	portrait.visible = not sprite.is_empty() and ResourceLoader.exists(CharacterFrames.sheet_path(sprite))
	if portrait.visible:
		portrait.texture = CharacterFrames.portrait(load(CharacterFrames.sheet_path(sprite)))
	text_label.text = line["text"]
	_shown = 0.0
	text_label.visible_characters = 0
	more.visible = false


func _typing_done() -> bool:
	return text_label.visible_characters < 0 or text_label.visible_characters >= text_label.text.length()
