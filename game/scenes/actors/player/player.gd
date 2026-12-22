class_name Player
extends CharacterBody2D
## Jogador: anda com joystick/teclado, anima em 4 direções e segura a câmera.

const SHEET := preload("res://assets/art/characters/hero.png")
const FRAME := 16

@export var speed: float = 72.0

## Quando falso (ex.: durante a transição de mapa), o jogador não se move.
var controls_enabled: bool = true
var facing: MovementMath.Facing = MovementMath.Facing.DOWN

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var camera: Camera2D = $Camera


func _ready() -> void:
	sprite.sprite_frames = _build_frames()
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


## Folha 48x64: colunas = parado, passo A, passo B; linhas = baixo, cima, esquerda, direita.
func _build_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for row in MovementMath.FACING_NAMES.size():
		var dir_name: String = MovementMath.FACING_NAMES[row]
		var idle := "idle_" + dir_name
		var walk := "walk_" + dir_name
		frames.add_animation(idle)
		frames.add_frame(idle, _frame(0, row))
		frames.add_animation(walk)
		frames.set_animation_speed(walk, 8.0)
		for col in [1, 0, 2, 0]:
			frames.add_frame(walk, _frame(col, row))
	return frames


func _frame(col: int, row: int) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = SHEET
	t.region = Rect2(col * FRAME, row * FRAME, FRAME, FRAME)
	return t
