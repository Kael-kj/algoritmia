class_name Npc
extends Node2D
## Personagem parado no mapa. Ocupa o próprio tile (o MapData o marca como
## sólido); o jogador conversa apertando A de frente para ele, e o NPC vira para
## o jogador (Módulo 6).

var npc_id: String = ""
var dialogue_id: String = ""
var facing: MovementMath.Facing = MovementMath.Facing.DOWN
var _rest_facing: MovementMath.Facing = MovementMath.Facing.DOWN

@onready var sprite: AnimatedSprite2D = $Sprite


## [param data]: {"id", "sprite", "facing", "dialogue"} já validado pelo MapData.
func setup(data: Dictionary, sheet: Texture2D) -> void:
	npc_id = data["id"]
	dialogue_id = data["dialogue"]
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
