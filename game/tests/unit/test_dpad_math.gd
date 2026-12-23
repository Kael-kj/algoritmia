extends GutTest
## Módulo 6: contas do D-pad de toque.

const ARM := 40.0


func test_cada_braco_da_sua_direcao() -> void:
	assert_eq(DpadMath.direction(Vector2(0, -40), ARM), Vector2i.UP)
	assert_eq(DpadMath.direction(Vector2(0, 40), ARM), Vector2i.DOWN)
	assert_eq(DpadMath.direction(Vector2(-40, 0), ARM), Vector2i.LEFT)
	assert_eq(DpadMath.direction(Vector2(40, 0), ARM), Vector2i.RIGHT)


func test_centro_nao_da_direcao() -> void:
	assert_eq(DpadMath.direction(Vector2(5, -3), ARM), Vector2i.ZERO)


func test_quina_usa_o_eixo_dominante_nunca_diagonal() -> void:
	assert_eq(DpadMath.direction(Vector2(30, -20), ARM), Vector2i.RIGHT)
	assert_eq(DpadMath.direction(Vector2(-20, 30), ARM), Vector2i.DOWN)


func test_deslizar_para_fora_da_cruz_mantem_direcao() -> void:
	assert_eq(DpadMath.direction(Vector2(200, 10), ARM), Vector2i.RIGHT)


func test_comeca_so_perto_da_cruz() -> void:
	assert_true(DpadMath.starts_on_dpad(Vector2(50, 0), ARM))
	assert_false(DpadMath.starts_on_dpad(Vector2(100, 0), ARM))


func test_botao_redondo() -> void:
	assert_true(DpadMath.on_button(Vector2(20, 10), 22.0))
	assert_false(DpadMath.on_button(Vector2(40, 0), 22.0))
