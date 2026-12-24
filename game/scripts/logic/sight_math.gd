class_name SightMath
## Linha de visão de um rival (Módulo 9, RF-82): em linha reta, na direção em que
## ele olha, até [param sight] tiles; o primeiro tile bloqueado corta a visão.

const MIN_SIGHT := 1
const MAX_SIGHT := 5


## O rival em [param from], olhando para [param dir], vê [param target]?
## [param blocked]: Callable(Vector2i) -> bool (árvore, parede, objeto, NPC).
static func sees(from: Vector2i, dir: Vector2i, sight: int, target: Vector2i, blocked: Callable) -> bool:
	for k in range(1, sight + 1):
		var c := from + dir * k
		if c == target:
			return true
		if blocked.call(c):
			return false
	return false


## Tiles por onde o rival anda até ficar ao lado do herói (sem o tile do herói).
static func path_to(from: Vector2i, dir: Vector2i, target: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var c := from + dir
	while c != target and out.size() < MAX_SIGHT:
		out.append(c)
		c += dir
	return out
