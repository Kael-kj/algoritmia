class_name JoystickMath
extends RefCounted
## Matemática pura do joystick virtual (sem nós), para poder ser testada pelo GUT.


## Converte o deslocamento do dedo em relação ao centro do joystick em um vetor
## de direção com comprimento entre 0 e 1.
## [param dead_zone] é uma fração do raio (0..1) abaixo da qual a saída é zero.
static func direction(offset: Vector2, radius: float, dead_zone: float = 0.2) -> Vector2:
	if radius <= 0.0:
		return Vector2.ZERO
	var length := offset.length()
	if length <= radius * dead_zone:
		return Vector2.ZERO
	var clamped := minf(length, radius)
	# Reescala para que a saída comece em 0 logo após a zona morta.
	var strength := (clamped - radius * dead_zone) / (radius * (1.0 - dead_zone))
	return offset / length * strength


## Posição do "botão" do joystick, limitada à borda do círculo.
static func knob_position(offset: Vector2, radius: float) -> Vector2:
	return offset.limit_length(radius)
