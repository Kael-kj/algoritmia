class_name Npc
extends StaticBody2D
## Personagem parado no mapa. Quando o jogador entra na área de conversa, o
## mundo mostra o botão "Falar"; ao conversar, o NPC vira para o jogador.

signal player_nearby(npc: Npc, near: bool)

var npc_id: String = ""
var dialogue_id: String = ""
var facing: MovementMath.Facing = MovementMath.Facing.DOWN
var _rest_facing: MovementMath.Facing = MovementMath.Facing.DOWN

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var talk_zone: Area2D = $TalkZone


## [param data]: {"id", "sprite", "facing", "dialogue"} já validado pelo MapData.
func setup(data: Dictionary, sheet: Texture2D) -> void:
	npc_id = data["id"]
	dialogue_id = data["dialogue"]
	name = "Npc_" + npc_id
	_rest_facing = MovementMath.FACING_NAMES.find(data["facing"]) as MovementMath.Facing
	$Sprite.sprite_frames = CharacterFrames.build(sheet)
	_face(_rest_facing)


func _ready() -> void:
	talk_zone.body_entered.connect(func(b: Node2D) -> void:
		if b is Player:
			player_nearby.emit(self, true))
	talk_zone.body_exited.connect(func(b: Node2D) -> void:
		if b is Player:
			player_nearby.emit(self, false))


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
