class_name Player
extends CharacterBody2D
## Jogador: anda com joystick/teclado, anima em 4 direções e segura a câmera.

const SHEET := preload("res://assets/art/characters/hero.png")

@export var speed: float = 72.0

## Quando falso (ex.: durante a transição de mapa), o jogador não se move.
var controls_enabled: bool = true
var facing: MovementMath.Facing = MovementMath.Facing.DOWN

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var camera: Camera2D = $Camera


func _ready() -> void:
	sprite.sprite_frames = CharacterFrames.build(SHEET)
	sprite.play("idle_down")


func _physics_process(_delta: float) -> void:
	var dir := GameInput.move_vector() if controls_enabled else Vector2.ZERO
	velocity = dir * speed
	move_and_slide()
	facing = MovementMath.facing_from(dir, facing)
	var anim: String = ("walk_" if dir.length() > 0.1 else "idle_") + MovementMath.FACING_NAMES[facing]
	if sprite.animation != anim:
		sprite.play(anim)


## Coloca o jogador numa posição sem "arrastar" a câmera suavizada.
func teleport(pos: Vector2, new_facing: MovementMath.Facing) -> void:
	position = pos
	velocity = Vector2.ZERO
	facing = new_facing
	sprite.play("idle_" + MovementMath.FACING_NAMES[facing])
	camera.reset_smoothing()


func set_camera_limits(limits: Rect2i) -> void:
	camera.limit_left = limits.position.x
	camera.limit_top = limits.position.y
	camera.limit_right = limits.end.x
	camera.limit_bottom = limits.end.y
	camera.reset_smoothing()

