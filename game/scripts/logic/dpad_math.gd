class_name DpadMath
extends RefCounted
## Contas do D-pad e dos botões A/B de toque (Módulo 6). Funções puras.

## Toque em [param offset] (relativo ao centro da cruz) → direção. No centro
## (zona morta) nenhuma; fora dela, o eixo dominante. Vale também fora da cruz,
## para o dedo que começou nela poder deslizar sem perder a direção.
static func direction(offset: Vector2, arm: float, dead_zone := 0.3) -> Vector2i:
	if offset.length() < arm * dead_zone:
		return Vector2i.ZERO
	if absf(offset.x) > absf(offset.y):
		return Vector2i.RIGHT if offset.x > 0.0 else Vector2i.LEFT
	return Vector2i.DOWN if offset.y > 0.0 else Vector2i.UP


## O toque começou na cruz? (quadrado de 3 braços em volta do centro, com folga)
static func starts_on_dpad(offset: Vector2, arm: float) -> bool:
	return absf(offset.x) <= arm * 1.6 and absf(offset.y) <= arm * 1.6


## O toque está no botão redondo de raio [param radius] (com folga de 20%)?
static func on_button(offset: Vector2, radius: float) -> bool:
	return offset.length() <= radius * 1.2
