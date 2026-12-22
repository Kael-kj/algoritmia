extends GutTest
## Testes da matemática do joystick virtual (Módulo 1, critério 5).


func test_gut_roda_no_godot_48() -> void:
	assert_eq(Engine.get_version_info().major, 4)
	assert_eq(Engine.get_version_info().minor, 8)


func test_dentro_da_zona_morta_retorna_zero() -> void:
	assert_eq(JoystickMath.direction(Vector2(5, 0), 40.0, 0.2), Vector2.ZERO)


func test_raio_invalido_retorna_zero() -> void:
	assert_eq(JoystickMath.direction(Vector2(30, 0), 0.0), Vector2.ZERO)


func test_na_borda_tem_forca_maxima() -> void:
	var d := JoystickMath.direction(Vector2(0, -40), 40.0, 0.2)
	assert_almost_eq(d.length(), 1.0, 0.001)
	assert_almost_eq(d.y, -1.0, 0.001)


func test_fora_do_raio_e_limitado_a_um() -> void:
	var d := JoystickMath.direction(Vector2(300, 400), 40.0, 0.2)
	assert_almost_eq(d.length(), 1.0, 0.001)
	assert_almost_eq(d.normalized().x, 0.6, 0.001)


func test_forca_cresce_depois_da_zona_morta() -> void:
	# raio 40, zona morta 20% = 8 px; a 24 px a força é (24-8)/32 = 0,5
	var d := JoystickMath.direction(Vector2(24, 0), 40.0, 0.2)
	assert_almost_eq(d.x, 0.5, 0.001)


func test_botao_fica_na_borda() -> void:
	assert_eq(JoystickMath.knob_position(Vector2(80, 0), 40.0), Vector2(40, 0))
	assert_eq(JoystickMath.knob_position(Vector2(10, 0), 40.0), Vector2(10, 0))
