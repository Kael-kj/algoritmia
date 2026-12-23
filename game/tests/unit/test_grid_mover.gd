extends GutTest
## Módulo 6: movimento em grade (GridMover).

const DT := 1.0 / 60.0
const T := 16


func _mover(free := true) -> GridMover:
	var m := GridMover.new(Vector2i(5, 5), Vector2i.DOWN)
	if not free:
		m.is_free = func(_c: Vector2i) -> bool: return false
	return m


## Roda [param seconds] segundos com a direção [param dir] apertada.
func _hold(m: GridMover, dir: Vector2i, seconds: float, run := false) -> Array[String]:
	var all: Array[String] = []
	var frames := int(round(seconds / DT))
	for i in frames:
		all.append_array(m.update(DT, dir, run))
	return all


func test_toque_rapido_vira_sem_andar() -> void:
	var m := _mover()
	_hold(m, Vector2i.LEFT, 0.05)  # menos que TURN_TIME
	_hold(m, Vector2i.ZERO, 0.5)
	assert_eq(m.facing, Vector2i.LEFT, "virou")
	assert_eq(m.cell, Vector2i(5, 5), "não saiu do tile")
	assert_eq(m.state, GridMover.State.IDLE)


func test_segurar_direcao_nova_vira_e_depois_anda() -> void:
	var m := _mover()
	_hold(m, Vector2i.LEFT, GridMover.TURN_TIME + GridMover.STEP_TIME + 0.05)
	assert_eq(m.cell, Vector2i(4, 5), "andou um tile depois de virar")


func test_na_direcao_em_que_olha_anda_na_hora() -> void:
	var m := _mover()
	var ev := m.update(DT, Vector2i.DOWN)
	assert_eq(ev, ["step"] as Array[String])
	assert_true(m.is_moving())


func test_soltar_no_meio_termina_o_passo() -> void:
	var m := _mover()
	m.update(DT, Vector2i.DOWN)
	_hold(m, Vector2i.ZERO, GridMover.STEP_TIME)
	assert_eq(m.cell, Vector2i(5, 6))
	assert_eq(m.state, GridMover.State.IDLE)
	assert_eq(m.pixel_position(T), MapData.cell_center(Vector2i(5, 6)))


func test_segurar_emenda_os_passos_sem_pausa() -> void:
	var m := _mover()
	var ev := _hold(m, Vector2i.DOWN, GridMover.STEP_TIME * 3 + DT / 2)
	assert_eq(m.cell, Vector2i(5, 8), "3 passos em 3 tempos de passo")
	assert_eq(ev.count("arrived"), 3)
	assert_true(m.is_moving(), "já está no 4º passo, sem parar")


func test_andando_troca_de_direcao_sem_esperar() -> void:
	var m := _mover()
	_hold(m, Vector2i.DOWN, GridMover.STEP_TIME * 0.5)
	_hold(m, Vector2i.RIGHT, GridMover.STEP_TIME * 1.5 + DT / 2)
	assert_eq(m.cell, Vector2i(6, 6), "desceu e foi para a direita sem pausa")


func test_bloqueado_esbarra_sem_sair() -> void:
	var m := _mover(false)
	var ev := _hold(m, Vector2i.DOWN, 0.6)
	assert_has(ev, "bumped")
	assert_eq(m.cell, Vector2i(5, 5))
	assert_false(m.is_moving())


func test_correr_leva_metade_do_tempo() -> void:
	var m := _mover()
	_hold(m, Vector2i.DOWN, GridMover.RUN_STEP_TIME * 4 + DT / 2, true)
	assert_eq(m.cell, Vector2i(5, 9), "4 passos correndo no tempo de 2 andando")


func test_diagonal_e_lixo_contam_como_nenhuma() -> void:
	var m := _mover()
	_hold(m, Vector2i(1, 1), 1.0)
	_hold(m, Vector2i(3, 0), 1.0)
	assert_eq(m.cell, Vector2i(5, 5))
	assert_eq(m.facing, Vector2i.DOWN)


func test_posicao_arredondada_no_passo() -> void:
	var m := _mover()
	m.update(DT, Vector2i.RIGHT)  # vira
	_hold(m, Vector2i.RIGHT, 0.2)
	var p := m.pixel_position(T)
	assert_eq(p, p.round(), "pixel inteiro")


func test_fuzz_nunca_para_fora_do_tile_nem_anda_na_diagonal() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var m := GridMover.new(Vector2i(10, 10))
	# Paredes num tabuleiro: só células com x e y múltiplos de 3 são sólidas.
	m.is_free = func(c: Vector2i) -> bool: return not (c.x % 3 == 0 and c.y % 3 == 0)
	var dirs: Array[Vector2i] = [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	var dir := Vector2i.ZERO
	var last := m.pixel_position(T)
	var bad := 0
	for i in 2000:
		if rng.randf() < 0.15:
			dir = dirs[rng.randi_range(0, 4)]
		var delta := rng.randf_range(0.004, 0.05)  # quadros irregulares (Web lenta)
		m.update(delta, dir, rng.randf() < 0.3)
		var p := m.pixel_position(T)
		var move := p - last
		if move.x != 0.0 and move.y != 0.0:
			bad += 1  # andou na diagonal
		if not m.is_moving() and p != MapData.cell_center(m.cell):
			bad += 1  # parou fora do centro
		if not m.is_free.call(m.cell):
			bad += 1  # entrou numa parede
		last = p
	assert_eq(bad, 0)


func test_para_no_tile_de_parada_mesmo_segurando() -> void:
	# M6-01: chegar numa porta segurando a direção não emenda o passo seguinte.
	var m := _mover()
	m.stops_at = func(c: Vector2i) -> bool: return c == Vector2i(5, 7)
	var ev := _hold(m, Vector2i.DOWN, GridMover.STEP_TIME * 2 + DT / 2)
	assert_eq(m.cell, Vector2i(5, 7))
	assert_false(m.is_moving(), "parou na porta")
	assert_eq(m.pixel_position(T), MapData.cell_center(Vector2i(5, 7)))
	assert_eq(ev.count("arrived"), 2)
	_hold(m, Vector2i.DOWN, 1.0)
	assert_eq(m.cell, Vector2i(5, 7), "segurando não sai da porta")
	_hold(m, Vector2i.ZERO, DT)
	_hold(m, Vector2i.DOWN, GridMover.STEP_TIME + DT / 2)
	assert_eq(m.cell, Vector2i(5, 8), "soltou e apertou de novo: anda")


func test_esbarrao_termina_ao_soltar() -> void:
	var m := _mover(false)
	m.update(DT, Vector2i.DOWN)
	assert_eq(m.state, GridMover.State.BUMPING)
	m.update(DT, Vector2i.ZERO)
	assert_eq(m.state, GridMover.State.IDLE, "soltar encerra o esbarrão na hora")
	m.update(DT, Vector2i.DOWN)
	m.update(DT, Vector2i.LEFT)
	assert_eq(m.facing, Vector2i.LEFT, "trocar de direção encerra o esbarrão e vira")
