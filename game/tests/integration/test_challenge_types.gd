extends GutTest
## Módulo 5b: lacunas, ordenar linhas e achar o bug na tela de desafio, com o
## conteúdo real: erro → Dica → acerto, Verificar, tocar → tocar e arrastar.

const WORLD := preload("res://scenes/world/world.tscn")
const BLANKS := "py.tutorial.variavel.001"
const ORDER := "lg.tutorial.ordem.001"
const BUG := "py.tutorial.bug.001"

var world
var screen: ChallengeScreen


func before_all() -> void:
	SaveSandbox.enter()  # o mundo salva sozinho (M7-05)


func before_each() -> void:
	GameState.reset()
	world = WORLD.instantiate()
	add_child_autofree(world)
	await wait_for_signal(EventBus.map_loaded, 3)
	screen = world.challenge_screen
	screen.shuffle = false


func _open(id: String) -> void:
	assert_true(world.open_challenge(id), "abre " + id)
	await wait_process_frames(2)


# --- lacunas ---------------------------------------------------------------

func test_lacunas_tocar_errar_e_acertar() -> void:
	await _open(BLANKS)
	var w := screen.widget as FillBlanksWidget
	assert_not_null(w, "widget de lacunas")
	assert_eq(w.blanks.size(), 2)
	assert_true(screen.check_button.visible)
	assert_true(screen.check_button.disabled, "Verificar só com tudo preenchido")
	assert_eq(w.dock(), screen.dock_slot.get_child(0), "banco fixo fora da rolagem")
	assert_eq(w.selected, 0, "começa na 1ª lacuna")
	# Toque numa ficha → 1ª lacuna; seleção passa para a 2ª.
	w.token_buttons["t2"].pressed.emit()
	assert_eq(w.values, ["t2", ""])
	assert_eq(w.selected, 1)
	assert_true(screen.check_button.disabled)
	w.token_buttons["t_menos"].pressed.emit()
	assert_false(screen.check_button.disabled)
	screen.check_button.pressed.emit()
	assert_false(GameState.is_done(BLANKS), "t2 está errado")
	assert_true(screen.hint_button.visible, "Dica depois do erro")
	assert_eq(w.values, ["t2", "t_menos"], "fichas ficam no lugar")
	assert_true(screen.check_button.disabled, "mesma resposta não verifica de novo")
	# Toca a 1ª lacuna e troca a ficha.
	w.blanks[0].pressed.emit()
	assert_eq(w.selected, 0)
	w.token_buttons["t3"].pressed.emit()
	assert_false(screen.check_button.disabled)
	screen.check_button.pressed.emit()
	assert_true(GameState.is_done(BLANKS))
	assert_eq(w.blanks[0].get_meta("state"), "right")
	assert_true(screen.continue_button.visible)
	assert_false(screen.check_button.visible)


func test_lacunas_mesma_ficha_e_arrastar() -> void:
	await _open(BLANKS)
	var w := screen.widget as FillBlanksWidget
	w.place("t3")
	w.place("t3")
	assert_eq(w.values, ["t3", "t3"], "a mesma ficha serve em duas lacunas")
	# Arrastar a ficha "-" até a 2ª lacuna (o drop do Godot chama estes métodos).
	var data = w._drag_token(Vector2.ZERO, "t_menos")
	assert_true(w._can_drop_token(Vector2.ZERO, data))
	w._drop_token(Vector2.ZERO, data, 1)
	assert_eq(w.values, ["t3", "t_menos"])
	assert_false(w._can_drop_token(Vector2.ZERO, {"token": "zz"}))
	assert_false(w._can_drop_token(Vector2.ZERO, {"row": 0}))


# --- ordenar ---------------------------------------------------------------

func test_ordenar_tocar_tocar() -> void:
	screen.shuffle = true
	await _open(ORDER)
	var w := screen.widget as OrderLinesWidget
	assert_not_null(w)
	var c := ContentDB.get_challenge(ORDER)
	assert_false(OrderLinesValidator.is_correct(c, w.current_answer()), "nunca começa na ordem certa")
	assert_false(screen.check_button.disabled, "Verificar sempre liberado")
	screen.check_button.pressed.emit()
	assert_false(GameState.is_done(ORDER))
	assert_true(screen.hint_button.visible)
	# Põe cada linha no lugar por tocar → tocar.
	var want: Array = c["answer"]["order"]
	for i in want.size():
		var from: int = w.order.find(want[i])
		if from != i:
			w.tap(from)
			assert_eq(w.rows[from].get_meta("state"), "selected")
			w.tap(i)
	assert_eq(w.order, want)
	screen.check_button.pressed.emit()
	assert_true(GameState.is_done(ORDER))
	assert_eq(w.rows[0].get_meta("state"), "right")


func test_ordenar_desfazer_selecao_e_arrastar() -> void:
	await _open(ORDER)
	var w := screen.widget as OrderLinesWidget
	var before: Array = w.order.duplicate()
	w.tap(1)
	w.tap(1)
	assert_eq(w.selected, -1, "tocar de novo desfaz")
	assert_eq(w.order, before)
	# Arrastar a linha 0 até a posição 2 (o drop do Godot chama estes métodos).
	assert_true(w.rows[2]._can_drop_data(Vector2.ZERO, {"row": 0}))
	assert_eq(w.drop_target, 2, "destino destacado")
	w.rows[2]._drop_data(Vector2.ZERO, {"row": 0})
	assert_eq(w.order, [before[1], before[2], before[0]] + before.slice(3))
	assert_eq(w.drop_target, -1)
	assert_false(w.rows[0]._can_drop_data(Vector2.ZERO, {"token": "x"}))


# --- achar o bug -----------------------------------------------------------

func test_achar_o_bug_linha_e_conserto() -> void:
	await _open(BUG)
	var w := screen.widget as FindBugWidget
	assert_not_null(w)
	assert_false(screen.check_button.visible, "achar o bug não usa Verificar")
	assert_false(w.fixes.visible)
	w.line_buttons["l1"].pressed.emit()
	assert_eq(w.line_buttons["l1"].get_meta("state"), "wrong")
	assert_true(w.line_buttons["l1"].disabled)
	assert_true(screen.hint_button.visible, "erro de linha conta como erro")
	w.line_buttons["l2"].pressed.emit()
	assert_eq(w.line_buttons["l2"].get_meta("state"), "right", "linha certa")
	assert_true(w.fixes.visible, "pergunta do conserto")
	assert_false(GameState.is_done(BUG), "só a linha não conclui")
	w.fixes.buttons["b"].pressed.emit()
	assert_eq(w.fixes.buttons["b"].get_meta("state"), "wrong")
	assert_false(GameState.is_done(BUG))
	watch_signals(ChallengeService)
	w.fixes.buttons["a"].pressed.emit()
	assert_true(GameState.is_done(BUG))
	assert_signal_emitted_with_parameters(ChallengeService, "challenge_completed", [BUG, {"line": "l2", "fix": "a"}])


func test_achar_o_bug_sem_conserto() -> void:
	var c := ContentDB.get_challenge(BUG)
	c.erase("fixes")
	c["answer"] = {"line": "l2"}
	screen.show_challenge("fx.bug", c, "find_bug")
	await wait_process_frames(2)
	var w := screen.widget as FindBugWidget
	watch_signals(w)
	w.line_buttons["l2"].pressed.emit()
	assert_signal_emitted_with_parameters(w, "answered", [{"line": "l2"}])
	assert_signal_not_emitted(w, "step")
	screen.close()


func test_toque_logo_ao_abrir_e_ignorado() -> void:
	# Um toque = um efeito (M3-01): o toque do mesmo quadro em que a tela abriu não vale.
	assert_true(world.open_challenge(BUG))
	(screen.widget as FindBugWidget).line_buttons["l1"].pressed.emit()
	assert_false(screen.hint_button.visible, "nenhum erro contado")


func test_trocar_de_tipo_limpa_o_banco() -> void:
	await _open(BLANKS)
	assert_true(screen.dock_slot.visible)
	screen.close()
	await _open(ORDER)
	await wait_process_frames(1)
	assert_false(screen.dock_slot.visible, "ordenar não tem banco")
	assert_eq(screen.dock_slot.get_child_count(), 0)


func test_achar_o_bug_rola_ate_o_conserto() -> void:
	var root := get_tree().root
	var old_size := root.size
	root.size = Vector2i(960, 540)  # 480×270 lógicos (lição do M5A-R2)
	await _open(BUG)
	var w := screen.widget as FindBugWidget
	w.line_buttons["l2"].pressed.emit()
	await wait_process_frames(4)
	var view := screen.body.get_global_rect()
	assert_true(view.grow(1).encloses(w.fixes.get_global_rect()), "opções de conserto à vista")
	screen.close()
	root.size = old_size


## Conteúdo no limite do linter em cada tipo novo: os botões da barra (e o banco)
## ficam dentro da tela em 480×270 e o corpo rola.
func test_tipos_novos_no_limite_cabem_na_tela() -> void:
	var root := get_tree().root
	var old_size := root.size
	root.size = Vector2i(960, 540)
	await wait_process_frames(2)
	var view := Rect2(Vector2.ZERO, screen.get_viewport().get_visible_rect().size)
	assert_almost_eq(view.size.y, 270.0, 1.0)
	var line := "x".repeat(ContentLinter.MAX_CODE_LINE)
	var lines := []
	var code := []
	for i in ContentLinter.MAX_CODE_LINES:
		lines.append({"id": "l%d" % [i], "text": line})
		code.append("x".repeat(ContentLinter.MAX_CODE_LINE - 8) + " " + ContentLinter.BLANK)
	var tokens := []
	for i in 12:
		tokens.append({"id": "t%d" % [i], "text": "t".repeat(10)})
	var fixes := []
	for id in ["a", "b", "c", "d"]:
		fixes.append({"id": id, "text": id.repeat(ContentLinter.MAX_OPTION)})
	var base := {"prompt": "P".repeat(ContentLinter.MAX_PROMPT), "explanation": "E", "hints": ["H"]}
	var cases := [
		base.merged({"type": "fill_blanks", "code": "\n".join(PackedStringArray(code)), "tokens": tokens, "answer": {"blanks": ["t0"]}}),
		base.merged({"type": "order_lines", "lines": lines, "answer": {"order": []}}),
		base.merged({"type": "find_bug", "lines": lines, "fixes": fixes, "answer": {"line": "l0", "fix": "a"}}),
	]
	for c in cases:
		screen.show_challenge("fx.limite", c, ChallengeService.SUPPORTED[c["type"]])
		screen.hint_button.visible = true
		await wait_process_frames(3)
		for b in [screen.exit_button, screen.hint_button] + ([screen.check_button] if screen.check_button.visible else []):
			assert_true(view.encloses(b.get_global_rect()), "%s: %s dentro da tela" % [c["type"], b.name])
		if screen.dock_slot.visible:
			assert_true(view.encloses(screen.dock_slot.get_global_rect()), "banco dentro da tela")
		assert_gt(screen.body.get_v_scroll_bar().max_value, screen.body.size.y, c["type"] + ": o corpo rola")
		assert_gt(screen.body.size.y, 40.0, c["type"] + ": sobra área para o código")
		screen.close()
		await wait_process_frames(1)
	root.size = old_size


# --- gestos na linha do ordenar (auditoria M5B-02) ------------------------

## Ordenar com 12 linhas em 480×270, para a lista precisar rolar.
func _long_order() -> OrderLinesWidget:
	var lines := []
	var order := []
	for i in 12:
		lines.append({"id": "l%d" % [i], "text": "linha(%d)" % [i]})
		order.append("l%d" % [i])
	screen.show_challenge("fx.ordem", {"type": "order_lines", "prompt": "P", "explanation": "E",
		"hints": ["H"], "lines": lines, "answer": {"order": order}}, "order_lines")
	await wait_process_frames(3)
	return screen.widget as OrderLinesWidget


func _press(row: Control, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	row._gui_input(ev)


func _motion(row: Control, pos: Vector2, rel: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.relative = rel
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	row._gui_input(ev)


func _with_window(body: Callable) -> void:
	var root := get_tree().root
	var old_size := root.size
	root.size = Vector2i(960, 540)
	await wait_process_frames(2)
	await body.call()
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	screen.close()
	root.size = old_size


func test_gesto_toque_seleciona() -> void:
	await _with_window(func() -> void:
		var w := await _long_order()
		_press(w.rows[2], Vector2(200, 10), true)
		_press(w.rows[2], Vector2(200, 10), false)
		assert_eq(w.selected, 2, "toque sem mover = tocar"))


func test_gesto_rapido_rola_e_nao_toca() -> void:
	await _with_window(func() -> void:
		var w := await _long_order()
		var scroll := screen.body
		assert_gt(scroll.get_v_scroll_bar().max_value, scroll.size.y, "a lista precisa rolar")
		var row := w.rows[3]
		var pos := Vector2(200, 10)
		_press(row, pos, true)
		for i in 30:  # dedo para cima: o conteúdo desce
			pos.y -= 2
			_motion(row, pos, Vector2(0, -2))
		_press(row, pos, false)
		assert_eq(w.selected, -1, "rolar não seleciona")
		assert_false(get_viewport().gui_is_dragging(), "gesto rápido fora da alça não arrasta")
		assert_gt(scroll.scroll_vertical, 40, "a área rolou"))


func test_gesto_lento_rola_com_fracao() -> void:
	# M5B-01: passos menores que 1 px (dedo lento no tablet) também rolam.
	await _with_window(func() -> void:
		var w := await _long_order()
		var row := w.rows[3]
		var pos := Vector2(200, 10)
		_press(row, pos, true)
		pos.y -= 8
		_motion(row, pos, Vector2(0, -8))  # passa do limiar: vira rolagem
		var start := screen.body.scroll_vertical
		for i in 40:
			pos.y -= 0.5
			_motion(row, pos, Vector2(0, -0.5))
		_press(row, pos, false)
		assert_almost_eq(screen.body.scroll_vertical - start, 20, 1, "40 passos de 0,5 px = 20 px"))


func test_gesto_pela_alca_arrasta_e_soltar_nao_toca() -> void:
	await _with_window(func() -> void:
		var w := await _long_order()
		var row := w.rows[1]
		_press(row, Vector2(8, 10), true)  # na alça
		_motion(row, Vector2(8, 20), Vector2(0, 10))
		assert_true(get_viewport().gui_is_dragging(), "alça + movimento = arrasto")
		get_viewport().gui_cancel_drag()
		await wait_process_frames(1)
		# O soltar logo depois do arrasto não vira toque (M3-01).
		_press(w.rows[4], Vector2(200, 10), true)
		_press(w.rows[4], Vector2(200, 10), false)
		assert_eq(w.selected, -1, "toque logo depois do arrasto é ignorado"))


func test_gesto_segurar_arrasta_fora_da_alca() -> void:
	await _with_window(func() -> void:
		var w := await _long_order()
		var row := w.rows[2]
		_press(row, Vector2(200, 10), true)
		row._press_msec -= OrderLinesWidget.HOLD_MSEC + 50  # segurou o dedo
		_motion(row, Vector2(200, 20), Vector2(0, 10))
		assert_true(get_viewport().gui_is_dragging(), "segurar + mover = arrasto"))


func test_toque_no_banco_logo_depois_de_arrasto_e_ignorado() -> void:
	await _open(BLANKS)
	var w := screen.widget as FillBlanksWidget
	w._drag_end_msec = Time.get_ticks_msec()  # um arrasto acabou de terminar
	w.token_buttons["t3"].pressed.emit()
	assert_eq(w.values, ["", ""], "o soltar do arrasto não coloca ficha")
	assert_true(screen.dock_slot.get_child(0).get_node("HowTo").visible, "instrução visível (M5B-06)")


## M5B-03: em achar o bug com 12 linhas, o dedo rola a área mesmo começando
## sobre um botão, e o soltar não marca a linha.
func test_rolar_sobre_botoes_e_soltar_nao_toca() -> void:
	await _with_window(func() -> void:
		var lines := []
		for i in 12:
			lines.append({"id": "l%d" % [i], "text": "x = %d" % [i]})
		screen.show_challenge("fx.bug", {"type": "find_bug", "prompt": "P", "explanation": "E",
			"hints": ["H"], "lines": lines, "answer": {"line": "l5"}}, "find_bug")
		await wait_process_frames(3)
		var w := screen.widget as FindBugWidget
		var b: Button = w.line_buttons["l1"]
		var pos := b.get_global_rect().get_center()
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		press.position = pos
		screen._input(press)
		for i in 40:  # dedo lento para cima
			pos.y -= 0.75
			var m := InputEventMouseMotion.new()
			m.position = pos
			m.relative = Vector2(0, -0.75)
			m.button_mask = MOUSE_BUTTON_MASK_LEFT
			screen._input(m)
		var release := press.duplicate()
		release.pressed = false
		release.position = pos
		screen._input(release)
		assert_gt(screen.body.scroll_vertical, 15, "a área rolou")
		b.pressed.emit()  # o Button emite pressed ao soltar: não pode valer
		assert_false(b.has_meta("state") and b.get_meta("state") == "wrong", "soltar depois de rolar não marca a linha")
		assert_false(screen.hint_button.visible, "nenhum erro contado")
		await wait_process_frames(1)
		OS.delay_msec(ChallengeWidget.AFTER_DRAG_MSEC + 20)
		b.pressed.emit()
		assert_eq(b.get_meta("state"), "wrong", "um toque normal depois vale"))


## M5B-R1: arrastar na barra de rolagem (mouse) não liga o gesto de dedo, que
## rolava o conteúdo ao contrário da barra.
func test_puxador_da_barra_rola_no_sentido_certo() -> void:
	await _with_window(func() -> void:
		var lines := []
		for i in 12:
			lines.append({"id": "l%d" % [i], "text": "x = %d" % [i]})
		screen.show_challenge("fx.bug", {"type": "find_bug", "prompt": "P", "explanation": "E",
			"hints": ["H"], "lines": lines, "answer": {"line": "l5"}}, "find_bug")
		await wait_process_frames(3)
		var bar := screen.body.get_v_scroll_bar()
		assert_true(bar.visible, "a área precisa rolar")
		screen.body.scroll_vertical = 100
		await wait_process_frames(1)
		var start := screen.body.scroll_vertical
		# O puxador fica na fração start/max da barra; pegamos o meio dele.
		var r := bar.get_global_rect()
		var page := bar.page / bar.max_value * r.size.y
		var y := r.position.y + (start / bar.max_value) * r.size.y + page / 2.0
		var pos := Vector2(r.get_center().x, y)
		var scale := 2.0  # janela 960×540 → 480×270 lógicos
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		press.position = pos * scale
		press.global_position = press.position
		get_viewport().push_input(press)
		for i in 10:
			pos.y += 2
			var m := InputEventMouseMotion.new()
			m.position = pos * scale
			m.global_position = m.position
			m.relative = Vector2(0, 2) * scale
			m.button_mask = MOUSE_BUTTON_MASK_LEFT
			get_viewport().push_input(m)
		var release := press.duplicate()
		release.pressed = false
		release.position = pos * scale
		release.global_position = release.position
		get_viewport().push_input(release)
		await wait_process_frames(1)
		# Sem a correção, o gesto de dedo rolava ao contrário (100 → 84). Em headless
		# o puxador não acompanha o arrasto sintético; o que importa é não inverter.
		assert_gte(screen.body.scroll_vertical, start, "o gesto de dedo não rola ao contrário na barra"))
