extends GutTest
## Módulo 3: flags do GameState.

func before_each() -> void:
	GameState.reset()


func after_all() -> void:
	GameState.reset()


func test_ligar_e_desligar() -> void:
	assert_false(GameState.has_flag("a"))
	GameState.set_flag("a")
	assert_true(GameState.has_flag("a"))
	GameState.clear_flag("a")
	assert_false(GameState.has_flag("a"))


func test_sinal_so_quando_muda() -> void:
	watch_signals(GameState)
	GameState.set_flag("a")
	GameState.set_flag("a")
	assert_signal_emit_count(GameState, "flag_changed", 1)
	assert_signal_emitted_with_parameters(GameState, "flag_changed", ["a", true])


func test_acoes_do_dialogo() -> void:
	GameState.apply_actions([{"set_flag": "chave"}, {"open_door": "casa"}])
	assert_true(GameState.has_flag("chave"))
	assert_true(GameState.is_door_open("casa"))
	GameState.apply_actions([{"clear_flag": "chave"}])
	assert_false(GameState.has_flag("chave"))
