class_name Npc
extends Node2D
## Personagem parado no mapa. Ocupa o próprio tile (o MapData o marca como
## sólido); o jogador conversa apertando A de frente para ele, e o NPC vira para
## o jogador (Módulo 6).

var npc_id: String = ""
var dialogue_id: String = ""
## Duelo do rival ou guardião (Módulo 9; "" = NPC comum).
var duel_id: String = ""
var facing: MovementMath.Facing = MovementMath.Facing.DOWN
var _rest_facing: MovementMath.Facing = MovementMath.Facing.DOWN

## Tempo de um passo do rival andando até o herói (Módulo 9).
const STEP_TIME := 0.2
const ALERT_TIME := 0.6
const ALERT_FG := Color("3f2631")
const ALERT_BG := Color("f4ede4")

@onready var sprite: AnimatedSprite2D = $Sprite


## [param data]: {"id", "sprite", "facing", "dialogue"} já validado pelo MapData.
func setup(data: Dictionary, sheet: Texture2D) -> void:
	npc_id = data["id"]
	dialogue_id = data["dialogue"]
	duel_id = str(data.get("duel", ""))
	name = "Npc_" + npc_id
	_rest_facing = MovementMath.FACING_NAMES.find(data["facing"]) as MovementMath.Facing
	$Sprite.sprite_frames = CharacterFrames.build(sheet)
	_face(_rest_facing)


func face_toward(target: Vector2) -> void:
	var d := target - global_position
	if absf(d.x) > absf(d.y):
		_face(MovementMath.Facing.RIGHT if d.x > 0 else MovementMath.Facing.LEFT)
	else:
		_face(MovementMath.Facing.DOWN if d.y > 0 else MovementMath.Facing.UP)


func restore_facing() -> void:
	_face(_rest_facing)


func _face(f: MovementMath.Facing) -> void:
	facing = f
	$Sprite.play("idle_" + MovementMath.FACING_NAMES[f])


## Passa a ficar parado olhando para [param f] (um evento virou ou moveu o NPC).
func set_rest_facing(f: MovementMath.Facing) -> void:
	_rest_facing = f
	_face(f)


## Direção em que o NPC fica parado (a do mapa).
func home_facing() -> MovementMath.Facing:
	return _rest_facing


## Anda pelos pontos [param points] (em pixels, um tile por vez) olhando para [param f].
func walk(points: Array, f: MovementMath.Facing) -> void:
	_face(f)
	if points.is_empty():
		return
	$Sprite.play("walk_" + MovementMath.FACING_NAMES[f])
	for p in points:
		var tw := create_tween()
		tw.tween_property(self, "position", p, STEP_TIME)
		await tw.finished
	_face(f)


## Balão de alerta sobre a cabeça (o rival viu o herói). Desenhado aqui, sem arte copiada.
func show_alert() -> void:
	var box := PanelContainer.new()
	box.name = "Alert"
	var style := StyleBoxFlat.new()
	style.bg_color = ALERT_BG
	style.border_color = ALERT_FG
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 3
	style.content_margin_right = 3
	box.add_theme_stylebox_override("panel", style)
	var mark := Label.new()
	mark.text = "!"
	mark.add_theme_color_override("font_color", ALERT_FG)
	mark.add_theme_font_size_override("font_size", 10)
	box.add_child(mark)
	box.position = Vector2(-5, -26)
	add_child(box)
	await get_tree().create_timer(ALERT_TIME).timeout
	box.queue_free()
