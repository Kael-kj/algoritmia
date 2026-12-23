class_name Player
extends Node2D
## Jogador (Módulo 6): anda em grade, só nas 4 direções, um tile por passo
## (GridMover). Toque rápido vira sem andar; B segurado corre. A câmera segue
## presa ao jogador, em pixels inteiros, como num Game Boy.

## Terminou um passo e está no centro de [param cell] (o mundo confere portas).
signal arrived(cell: Vector2i)

const SHEET := preload("res://assets/art/characters/hero.png")

## Quando falso (diálogo, desafio, transição), o jogador não começa passos
## novos; um passo em andamento termina no centro do tile.
var controls_enabled: bool = true
var mover := GridMover.new()
## Direção do olhar (mesmo valor de mover.facing, no formato dos sprites).
var facing: MovementMath.Facing:
	get:
		return MovementMath.facing_of(mover.facing)

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var camera: Camera2D = $Camera


func _ready() -> void:
	sprite.sprite_frames = CharacterFrames.build(SHEET)
	sprite.play("idle_down")


func _process(delta: float) -> void:
	var dir := GameInput.held_direction() if controls_enabled else Vector2i.ZERO
	var events := mover.update(delta, dir, GameInput.is_running())
	position = mover.pixel_position(TileCatalog.TILE_SIZE)
	_animate()
	if "arrived" in events:
		arrived.emit(mover.cell)


func _animate() -> void:
	var side: String = MovementMath.FACING_NAMES[facing]
	var anim := "idle_" + side
	var speed := 1.0
	match mover.state:
		GridMover.State.WALKING:
			anim = "walk_" + side
			speed = 2.0 if mover.running else 1.0
		GridMover.State.BUMPING:
			anim = "walk_" + side  # pisa no lugar
			speed = 0.5
	sprite.speed_scale = speed
	if sprite.animation != anim:
		sprite.play(anim)


## Tile onde o jogador está (ou de onde saiu, no meio de um passo).
func cell() -> Vector2i:
	return mover.cell


## Tile logo à frente (onde o A age).
func front_cell() -> Vector2i:
	return mover.cell + mover.facing


func is_moving() -> bool:
	return mover.is_moving()


## Coloca o jogador parado no centro de [param pos], olhando para [param new_facing].
func teleport(pos: Vector2, new_facing: MovementMath.Facing) -> void:
	mover.reset(Vector2i((pos / TileCatalog.TILE_SIZE).floor()), MovementMath.vector_of(new_facing))
	position = mover.pixel_position(TileCatalog.TILE_SIZE)
	sprite.play("idle_" + MovementMath.FACING_NAMES[facing])
	camera.reset_smoothing()


func set_camera_limits(limits: Rect2i) -> void:
	camera.limit_left = limits.position.x
	camera.limit_top = limits.position.y
	camera.limit_right = limits.end.x
	camera.limit_bottom = limits.end.y
	camera.reset_smoothing()
