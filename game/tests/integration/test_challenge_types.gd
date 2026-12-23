extends GutTest
## Módulo 5b: lacunas, ordenar linhas e achar o bug na tela de desafio, com o
## conteúdo real: erro → Dica → acerto, Verificar, tocar → tocar e arrastar.

const WORLD := preload("res://scenes/world/world.tscn")
const BLANKS := "py.tutorial.variavel.001"
const ORDER := "lg.tutorial.ordem.001"
const BUG := "py.tutorial.bug.001"

var world
var screen: ChallengeScreen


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
