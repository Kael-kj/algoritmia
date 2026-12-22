class_name MovementMath
extends RefCounted
## Funções puras de movimento: direção de entrada, direção do olhar e limites
## da câmera. Sem nós, para serem testadas pelo GUT.

enum Facing { DOWN, UP, LEFT, RIGHT }

const FACING_NAMES := ["down", "up", "left", "right"]


## Junta o joystick de toque e o teclado. O joystick tem prioridade quando
## está sendo usado; o resultado nunca passa de comprimento 1.
static func combine_input(joystick: Vector2, keys: Vector2) -> Vector2:
	var v := joystick if joystick.length_squared() > 0.0 else keys
	return v.limit_length(1.0)


## Direção do olhar para o vetor de movimento. Parado (ou quase), mantém a
## atual. Na diagonal, mantém o eixo atual para o sprite não "piscar".
static func facing_from(direction: Vector2, current: Facing, threshold: float = 0.1) -> Facing:
	if direction.length() < threshold:
		return current
	var ax := absf(direction.x)
	var ay := absf(direction.y)
	if is_equal_approx(ax, ay):
		var current_is_horizontal := current == Facing.LEFT or current == Facing.RIGHT
		if current_is_horizontal:
			return Facing.LEFT if direction.x < 0.0 else Facing.RIGHT
		return Facing.UP if direction.y < 0.0 else Facing.DOWN
	if ax > ay:
		return Facing.LEFT if direction.x < 0.0 else Facing.RIGHT
	return Facing.UP if direction.y < 0.0 else Facing.DOWN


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
