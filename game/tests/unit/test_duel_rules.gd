extends GutTest
## Módulo 9: regra do duelo (DuelRules), experiência e nível (Progression) e linha
## de visão (SightMath).

const RIVAL := {"id": "r", "kind": "rival", "energy": 12, "attack": 3, "challenges": ["a.b", "c.d", "e.f"]}


func _guardian() -> Dictionary:
	var g := RIVAL.duplicate(true)
	g["kind"] = "guardian"
	return g


# --- duelo --------------------------------------------------------------------

func test_comeca_com_energia_cheia() -> void:
	var d := DuelRules.start(RIVAL, 1)
	assert_eq([d.hero, d.hero_max, d.rival, d.rival_max], [10, 10, 12, 12])
	assert_eq(DuelRules.start(RIVAL, 3).hero, 14, "nível 3: 10 + 2 × 2")
	assert_eq(d.state, DuelRules.State.PLAYING)


func test_vitoria_pelo_golpe_por_dificuldade() -> void:
	var d := DuelRules.start(RIVAL, 1)
	assert_eq(d.answer(true, 1), {"target": "rival", "damage": 4})
	assert_eq(d.rival, 8)
	assert_eq(d.answer(true, 3), {"target": "rival", "damage": 8})
	assert_eq(d.rival, 0)
	assert_eq(d.state, DuelRules.State.WON)
	assert_true(d.is_over())
	assert_eq(d.answer(true, 1), {}, "depois do fim, nada muda")
	assert_eq(d.rival, 0)


func test_golpes_da_tabela() -> void:
	for diff in [1, 2, 3]:
		var d := DuelRules.start(RIVAL, 1)
		d.answer(true, diff)
		assert_eq(d.rival, 12 - [4, 6, 8][diff - 1], "dificuldade %d" % diff)


func test_derrota_e_nunca_abaixo_de_zero() -> void:
	var d := DuelRules.start(RIVAL, 1)
	assert_eq(d.answer(false, 1), {"target": "hero", "damage": 3})
	assert_eq(d.hero, 7)
	d.answer(false, 2)
	d.answer(false, 1)
	assert_eq(d.hero, 1)
	assert_eq(d.state, DuelRules.State.PLAYING, "aguenta 3 erros com ataque 3")
	d.answer(false, 1)
	assert_eq(d.hero, 0)
	assert_eq(d.state, DuelRules.State.LOST)
	assert_eq(d.hint(), {}, "depois do fim, nem dica")


func test_dica_da_a_vez_ao_rival() -> void:
	var d := DuelRules.start(RIVAL, 1)
	var first := d.current_challenge()
	assert_eq(d.hint(), {"target": "hero", "damage": 3})
	assert_eq(d.hero, 7)
	assert_eq(d.hints_seen, 1)
	assert_eq(d.current_challenge(), first, "a dica é do mesmo desafio")
	d.hint()
	assert_eq(d.hints_seen, 2)
	d.answer(true, 1)
	assert_eq(d.hints_seen, 0, "o próximo desafio começa sem dica")


func test_errar_repete_e_acertar_passa() -> void:
	# Módulo 10c: o erro custa energia e repete o mesmo desafio; só o acerto avança.
	var d := DuelRules.start(RIVAL, 9)
	var seen := []
	for right in [false, true, false, false, true, true]:
		seen.append(d.current_challenge())
		d.answer(right, 1)
	assert_eq(seen, ["a.b", "a.b", "c.d", "c.d", "c.d", "e.f"])


func test_errar_guarda_as_dicas_vistas() -> void:
	var d := DuelRules.start(RIVAL, 9)
	d.hint()
	d.answer(false, 1)
	assert_eq(d.hints_seen, 1, "o mesmo desafio, com a dica já vista")
	d.answer(true, 1)
	assert_eq(d.hints_seen, 0, "o próximo começa sem dica")


func test_comeca_no_ponto_inicial() -> void:
	var d := DuelRules.start(RIVAL, 9, 2)
	assert_eq(d.current_challenge(), "e.f")
	d.answer(true, 1)
	assert_eq(d.current_challenge(), "a.b", "depois do último vem o primeiro")
	assert_eq(DuelRules.start(RIVAL, 9, -3).current_challenge(), "a.b", "índice negativo vira 0")


func test_minimo_de_desafios() -> void:
	assert_eq(DuelRules.min_challenges(12, 1), 4, "3 acertos de 4 + 1")
	assert_eq(DuelRules.min_challenges(13, 1), 5, "13 pede 4 acertos de 4")
	assert_eq(DuelRules.min_challenges(12, 2), 3, "2 acertos de 6 + 1")
	assert_eq(DuelRules.min_challenges(16, 3), 3, "2 acertos de 8 + 1")


func test_duelos_reais_nao_repetem_desafio_numa_luta() -> void:
	# Pior caso: todo acerto com o golpe da dificuldade do desafio, em qualquer
	# ponto inicial, com erros no meio (que não trazem desafio novo).
	assert_eq(ContentDB._duels.size(), 3)
	for id in ContentDB._duels.keys():
		var duel := ContentDB.get_duel(id)
		var n: int = duel["challenges"].size()
		for first in n:
			var d := DuelRules.start(duel, 10, first)
			var seen := []
			while not d.is_over():
				var cid := d.current_challenge()
				if not cid in seen:
					seen.append(cid)
				d.answer(false, 1)
				if d.is_over():
					break
				d.hero = d.hero_max  # o herói aguenta para o teste seguir
				var before := d.used
				d.answer(true, int(ContentDB.get_challenge(cid)["difficulty"]))
				assert_eq(d.used, before + 1)
			assert_eq(d.state, DuelRules.State.WON, "%s começando em %d" % [id, first])
			assert_true(d.used - first <= n, "%s: a lista não dá a volta (%s)" % [id, seen])
			assert_eq(seen.size(), d.used - first, "%s: um desafio novo por acerto" % [id])


func test_fuga() -> void:
	var d := DuelRules.start(RIVAL, 1)
	assert_true(d.can_flee())
	assert_true(d.flee())
	assert_eq(d.state, DuelRules.State.FLED)
	assert_false(d.flee(), "já acabou")


func test_fuga_proibida_contra_o_guardiao() -> void:
	var d := DuelRules.start(_guardian(), 1)
	assert_true(d.is_guardian())
	assert_false(d.can_flee())
	assert_false(d.flee())
	assert_eq(d.state, DuelRules.State.PLAYING)


# --- experiência e nível ------------------------------------------------------

func test_nivel_pela_experiencia() -> void:
	assert_eq(Progression.level_of(0), 1)
	assert_eq(Progression.level_of(39), 1)
	assert_eq(Progression.level_of(40), 2)
	assert_eq(Progression.level_of(100), 3)
	assert_eq(Progression.level_of(Progression.MAX_XP), Progression.max_level())
	assert_eq(Progression.to_next(0), 40)
	assert_eq(Progression.to_next(45), 55)
	assert_eq(Progression.to_next(Progression.MAX_XP), 0)


func test_energia_por_nivel() -> void:
	assert_eq(Progression.max_energy(1), 10)
	assert_eq(Progression.max_energy(2), 12)
	assert_eq(Progression.max_energy(0), 10, "nível inválido vira 1")
	assert_eq(Progression.max_energy(99), Progression.max_energy(Progression.max_level()))


func test_teto_da_experiencia() -> void:
	assert_eq(Progression.clamp_xp(-5), 0)
	assert_eq(Progression.clamp_xp(Progression.MAX_XP + 1), Progression.MAX_XP)


# --- linha de visão -----------------------------------------------------------

func _wall(cells: Array) -> Callable:
	return func(c: Vector2i) -> bool: return c in cells


func test_ve_em_linha_reta_nas_4_direcoes() -> void:
	var o := Vector2i(5, 5)
	for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		assert_true(SightMath.sees(o, dir, 3, o + dir * 3, _wall([])), str(dir))
		assert_false(SightMath.sees(o, dir, 3, o + dir * 4, _wall([])), "fora do alcance " + str(dir))
		assert_false(SightMath.sees(o, dir, 3, o - dir, _wall([])), "atrás " + str(dir))


func test_nao_ve_de_lado_nem_a_si_mesmo() -> void:
	var o := Vector2i(5, 5)
	assert_false(SightMath.sees(o, Vector2i.RIGHT, 5, Vector2i(7, 6), _wall([])))
	assert_false(SightMath.sees(o, Vector2i.RIGHT, 5, o, _wall([])))


func test_bloqueio_corta_a_visao() -> void:
	var o := Vector2i(0, 0)
	assert_false(SightMath.sees(o, Vector2i.RIGHT, 5, Vector2i(3, 0), _wall([Vector2i(2, 0)])))
	assert_true(SightMath.sees(o, Vector2i.RIGHT, 5, Vector2i(2, 0), _wall([Vector2i(3, 0)])),
		"o que está depois do herói não importa")


func test_caminho_ate_o_heroi() -> void:
	assert_eq(SightMath.path_to(Vector2i(0, 0), Vector2i.RIGHT, Vector2i(4, 0)),
		[Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)] as Array[Vector2i])
	assert_eq(SightMath.path_to(Vector2i(0, 0), Vector2i.DOWN, Vector2i(0, 1)), [] as Array[Vector2i], "já ao lado")


# --- DuelData.parse direto (M9-04) ---------------------------------------------

func _parse_one(changes: Dictionary, types := {}) -> Array:
	var d := {"id": "x_vila", "kind": "rival", "name": "X", "sprite": "lia", "energy": 12, "attack": 3,
		"sight": 3, "challenges": ["a.b.c.001", "a.b.c.002"],
		"intro": "Oi.", "win": "Ganhou.", "lose": "Perdeu.", "after": "Até."}
	d.merge(changes, true)
	var type_of := func(id: String) -> String: return str(types.get(id, "multiple_choice"))
	return DuelData.parse({"duels": [d]}, type_of, ["multiple_choice", "build_program"])["errors"]


func test_parse_desafios() -> void:
	assert_eq(_parse_one({}), [], "o caso bom passa")
	assert_eq(_parse_one({}, {"a.b.c.002": "code_reading"}).size(), 1, "desafio de tipo sem tela")
	assert_eq(_parse_one({}, {"a.b.c.002": ""}).size(), 1, "desafio inexistente")
	var six := []
	for i in DuelRules.MAX_CHALLENGES:
		six.append("a.b.c.%03d" % (i + 1))
	assert_eq(_parse_one({"challenges": six}), [], "6 é o máximo")
	assert_eq(_parse_one({"challenges": six + ["a.b.c.099"]}).size(), 1, "7 desafios")
	assert_eq(_parse_one({"id": "X Vila"}).size(), 1, "id inválido")


func test_caio_aceita_entrar_ou_desamarrar_primeiro() -> void:
	# M10C-02: as duas ordens plausíveis valem (no duelo, cada erro custa energia).
	var c := ContentDB.get_challenge("lg.tutorial.duelo_caio.001")
	assert_true(OrderLinesValidator.is_correct(c, {"order": ["l1", "l2", "l3", "l4"]}))
	assert_true(OrderLinesValidator.is_correct(c, {"order": ["l2", "l1", "l3", "l4"]}))
	assert_false(OrderLinesValidator.is_correct(c, {"order": ["l1", "l3", "l2", "l4"]}), "remar antes de entrar não vale")
