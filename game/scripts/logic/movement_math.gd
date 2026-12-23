class_name MovementMath
extends RefCounted
## Funções puras de movimento: direção do olhar (e seu vetor) e limites da
## câmera. Sem nós, para serem testadas pelo GUT.

enum Facing { DOWN, UP, LEFT, RIGHT }

const FACING_NAMES := ["down", "up", "left", "right"]


const FACING_VECTORS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]


## Direção do olhar → vetor de um tile (Módulo 6).
static func vector_of(f: Facing) -> Vector2i:
	return FACING_VECTORS[f]


## Vetor de um tile → direção do olhar (qualquer outro vetor vira DOWN).
static func facing_of(v: Vector2i) -> Facing:
	var i := FACING_VECTORS.find(v)
	return Facing.DOWN if i == -1 else i as Facing


## Limites da câmera (left, top, right, bottom) para um mapa de [param map_px]
## pixels visto numa tela de [param view_px]. Se o mapa for menor que a tela
## num eixo, ele fica centralizado nesse eixo.
static func camera_limits(map_px: Vector2, view_px: Vector2) -> Rect2i:
	var left := 0.0
	var top := 0.0
	var right := map_px.x
	var bottom := map_px.y
	if map_px.x < view_px.x:
		var pad := (view_px.x - map_px.x) / 2.0
		left = -pad
		right = map_px.x + pad
	if map_px.y < view_px.y:
		var pad_y := (view_px.y - map_px.y) / 2.0
		top = -pad_y
		bottom = map_px.y + pad_y
	return Rect2i(int(floor(left)), int(floor(top)), int(ceil(right - left)), int(ceil(bottom - top)))
