extends GutTest
## Módulo 2: entrada → vetor de direção, direção do olhar e limites da câmera.

const F := MovementMath.Facing


func test_vetor_e_direcao_ida_e_volta() -> void:
	for f in [F.DOWN, F.UP, F.LEFT, F.RIGHT]:
		assert_eq(MovementMath.facing_of(MovementMath.vector_of(f)), f)
	assert_eq(MovementMath.vector_of(F.LEFT), Vector2i.LEFT)
	assert_eq(MovementMath.facing_of(Vector2i(1, 1)), F.DOWN, "diagonal não existe")


func test_camera_em_mapa_maior_que_a_tela() -> void:
	var r := MovementMath.camera_limits(Vector2(480, 320), Vector2(400, 240))
	assert_eq(r, Rect2i(0, 0, 480, 320))


func test_camera_centraliza_mapa_menor_que_a_tela() -> void:
	var r := MovementMath.camera_limits(Vector2(192, 144), Vector2(480, 270))
	assert_eq(r.position, Vector2i(-144, -63))
	assert_eq(r.end, Vector2i(336, 207))
