extends GutTest
## Módulo 2: entrada → vetor de direção, direção do olhar e limites da câmera.

const F := MovementMath.Facing


func test_joystick_tem_prioridade_sobre_teclado() -> void:
	assert_eq(MovementMath.combine_input(Vector2(0.5, 0), Vector2(0, 1)), Vector2(0.5, 0))


func test_sem_joystick_usa_teclado() -> void:
	assert_eq(MovementMath.combine_input(Vector2.ZERO, Vector2(0, -1)), Vector2(0, -1))


func test_resultado_nunca_passa_de_um() -> void:
	assert_almost_eq(MovementMath.combine_input(Vector2.ZERO, Vector2(1, 1)).length(), 1.0, 0.001)
	assert_almost_eq(MovementMath.combine_input(Vector2(3, 4), Vector2.ZERO).length(), 1.0, 0.001)


func test_parado_mantem_direcao() -> void:
	assert_eq(MovementMath.facing_from(Vector2.ZERO, F.LEFT), F.LEFT)
	assert_eq(MovementMath.facing_from(Vector2(0.05, 0), F.UP), F.UP)


func test_eixo_dominante_define_direcao() -> void:
	assert_eq(MovementMath.facing_from(Vector2(1, 0.2), F.DOWN), F.RIGHT)
	assert_eq(MovementMath.facing_from(Vector2(-1, 0.2), F.DOWN), F.LEFT)
	assert_eq(MovementMath.facing_from(Vector2(0.2, -1), F.LEFT), F.UP)
	assert_eq(MovementMath.facing_from(Vector2(0.2, 1), F.LEFT), F.DOWN)


func test_diagonal_exata_mantem_o_eixo_atual() -> void:
	assert_eq(MovementMath.facing_from(Vector2(1, 1), F.LEFT), F.RIGHT)
	assert_eq(MovementMath.facing_from(Vector2(1, 1), F.UP), F.DOWN)


func test_camera_em_mapa_maior_que_a_tela() -> void:
	var r := MovementMath.camera_limits(Vector2(480, 320), Vector2(400, 240))
	assert_eq(r, Rect2i(0, 0, 480, 320))


func test_camera_centraliza_mapa_menor_que_a_tela() -> void:
	var r := MovementMath.camera_limits(Vector2(192, 144), Vector2(480, 270))
	assert_eq(r.position, Vector2i(-144, -63))
	assert_eq(r.end, Vector2i(336, 207))
