class_name GridMover
extends RefCounted
## Movimento em grade no estilo dos RPGs de Game Boy (Módulo 6): só 4 direções,
## um tile por passo, sem nunca parar entre dois tiles.
## - Apertar uma direção diferente de onde olha: vira; só anda se continuar
##   apertada por TURN_TIME (toque rápido = só virar).
## - Na direção em que já olha: anda na hora. Segurando: emenda os passos.
## - Tile ocupado: "esbarra" sem sair do lugar.
## Lógica pura, sem nós: o Player chama update() a cada quadro.

enum State { IDLE, TURNING, WALKING, BUMPING }

## Segundos por passo andando (16 px → 64 px/s) e correndo.
const STEP_TIME := 0.25
const RUN_STEP_TIME := 0.125
## Quanto a direção nova precisa ficar apertada para virar e andar.
const TURN_TIME := 0.09
## Duração de um "esbarrão" contra um tile ocupado.
const BUMP_TIME := 0.25
## Folga para somas de ponto flutuante (15 quadros de 1/60 s = 0,25 s exatos).
const EPS := 1e-4

const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

var cell := Vector2i.ZERO
var facing := Vector2i.DOWN
var state := State.IDLE
## Passo em andamento: de [member cell] até [member target], fração 0..1.
var target := Vector2i.ZERO
var progress := 0.0
var running := false
## func(cell: Vector2i) -> bool: o tile está livre para pisar?
var is_free: Callable = func(_c: Vector2i) -> bool: return true
## func(cell: Vector2i) -> bool: ao chegar nesse tile, para (não emenda o próximo
## passo), por exemplo numa porta: o mundo troca de mapa (auditoria M6-01).
var stops_at: Callable = func(_c: Vector2i) -> bool: return false

var _timer := 0.0
## Parou num tile de parada: só volta a andar depois de soltar a direção.
var _wait_release := false
var _step_time := STEP_TIME


func _init(start_cell := Vector2i.ZERO, start_facing := Vector2i.DOWN) -> void:
	reset(start_cell, start_facing)


## Coloca parado em [param at], olhando para [param look] (teleporte, troca de mapa).
func reset(at: Vector2i, look := Vector2i.DOWN) -> void:
	cell = at
	target = at
	facing = look if look in DIRECTIONS else Vector2i.DOWN
	state = State.IDLE
	progress = 0.0
	_timer = 0.0
	_wait_release = false


func is_moving() -> bool:
	return state == State.WALKING


## Avança [param delta] segundos com a direção apertada [param dir] (ZERO = nenhuma;
## qualquer outra coisa que não seja uma das 4 direções conta como nenhuma).
## Devolve os eventos na ordem: "turned", "step", "arrived", "bumped".
func update(delta: float, dir: Vector2i, run := false) -> Array[String]:
	if not dir in DIRECTIONS:
		dir = Vector2i.ZERO
	var events: Array[String] = []
	if _wait_release:
		if dir != Vector2i.ZERO:
			return events
		_wait_release = false
	match state:
		State.IDLE:
			_from_idle(dir, run, delta, events)  # o passo já usa o tempo deste quadro
		State.TURNING:
			if dir == Vector2i.ZERO:
				state = State.IDLE  # toque rápido: só virou
			elif dir != facing:
				facing = dir
				_timer = 0.0
				events.append("turned")
			else:
				_timer += delta
				if _timer >= TURN_TIME - EPS:
					_try_step(dir, run, _timer - TURN_TIME, events)
		State.BUMPING:
			_timer += delta
			if dir != facing or _timer >= BUMP_TIME - EPS:
				state = State.IDLE
				if dir != Vector2i.ZERO:
					_from_idle(dir, run, 0.0, events)
		State.WALKING:
			progress += delta / _step_time
			if progress >= 1.0 - EPS:
				var leftover := maxf(progress - 1.0, 0.0) * _step_time
				cell = target
				progress = 0.0
				state = State.IDLE
				events.append("arrived")
				# Segurando, o próximo passo emenda sem pausa (inclusive virando:
				# andando, a troca de direção não espera TURN_TIME).
				if stops_at.call(cell):
					_wait_release = dir != Vector2i.ZERO
				elif dir != Vector2i.ZERO:
					# Na curva, este quadro termina no centro do tile (sem cortar a quina).
					if dir != facing:
						leftover = 0.0
					facing = dir
					_try_step(dir, run, leftover, events)
	return events


func _from_idle(dir: Vector2i, run: bool, leftover: float, events: Array[String]) -> void:
	if dir == Vector2i.ZERO:
		return
	if dir != facing:
		facing = dir
		state = State.TURNING
		_timer = 0.0
		events.append("turned")
		return
	_try_step(dir, run, leftover, events)


func _try_step(dir: Vector2i, run: bool, leftover: float, events: Array[String]) -> void:
	facing = dir
	var next := cell + dir
	if is_free.call(next):
		state = State.WALKING
		target = next
		running = run
		_step_time = RUN_STEP_TIME if run else STEP_TIME
		progress = clampf(leftover / _step_time, 0.0, 0.99)
		events.append("step")
	else:
		state = State.BUMPING
		_timer = 0.0
		events.append("bumped")


## Posição em pixels (centro do tile, interpolada no passo), arredondada para a
## imagem não tremer.
func pixel_position(tile_size: int) -> Vector2:
	var a := Vector2(cell * tile_size) + Vector2.ONE * tile_size / 2.0
	var b := Vector2(target * tile_size) + Vector2.ONE * tile_size / 2.0
	var p := a.lerp(b, progress) if state == State.WALKING else a
	return p.round()
