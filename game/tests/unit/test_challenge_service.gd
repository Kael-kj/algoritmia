extends GutTest
## Módulo 5a: ChallengeService (abrir, validar, concluir uma vez).

const ID := "py.tutorial.print.001"


func before_each() -> void:
	GameState.reset()


func test_pode_abrir_so_tipos_com_tela() -> void:
	assert_true(ChallengeService.can_open(ID))
	assert_true(ChallengeService.can_open("lg.tutorial.sequencia.001"))
	assert_true(ChallengeService.can_open("py.tutorial.variavel.001"), "lacunas: Módulo 5b")
	assert_true(ChallengeService.can_open("lg.tutorial.ordem.001"))
	assert_true(ChallengeService.can_open("py.tutorial.bug.001"))
	assert_false(ChallengeService.can_open("py.tutorial.nada.001"))
	assert_eq(ChallengeService.widget_of(ID), "choice")


func test_validar() -> void:
	assert_true(ChallengeService.validate(ID, {"option": "a"}))
	assert_false(ChallengeService.validate(ID, {"option": "b"}))
	assert_false(ChallengeService.validate(ID, null))
	assert_false(ChallengeService.validate("py.tutorial.nada.001", {"option": "a"}))


func test_concluir_emite_uma_vez() -> void:
	watch_signals(ChallengeService)
	assert_true(ChallengeService.complete(ID, {"option": "a"}))
	assert_true(GameState.is_done(ID))
	assert_signal_emitted_with_parameters(ChallengeService, "challenge_completed", [ID, {"option": "a"}])
	assert_true(ChallengeService.complete(ID, {"option": "a"}))
	assert_signal_emit_count(ChallengeService, "challenge_completed", 1, "segunda vez não emite")


func test_concluir_com_resposta_errada_recusa() -> void:
	watch_signals(ChallengeService)
	assert_false(ChallengeService.complete(ID, {"option": "b"}))
	assert_push_error("resposta não confere")
	assert_false(GameState.is_done(ID))
	assert_signal_not_emitted(ChallengeService, "challenge_completed")


func test_experiencia_so_na_primeira_vez() -> void:
	GameState.reset()
	var levels := []
	GameState.level_up.connect(func(l: int) -> void: levels.append(l))
	var id := "lg.tutorial.desvio.001"  # dificuldade 2: 20 pontos
	var c := ContentDB.get_challenge(id)
	assert_true(ChallengeService.complete(id, {"program": c["solution"]}))
	assert_eq(GameState.xp, 20)
	assert_true(ChallengeService.complete(id, {"program": c["solution"]}))
	assert_eq(GameState.xp, 20, "repetir não dá mais")
	GameState.add_xp(20)
	assert_eq(levels, [2], "40: subiu para o nível 2")
	GameState.add_xp(-50)
	assert_eq(GameState.xp, 40, "nunca tira experiência")
	GameState.reset()
	assert_eq([GameState.xp, GameState.rest_map, GameState.level()], [0, "", 1])
