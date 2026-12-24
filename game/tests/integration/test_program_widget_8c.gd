extends GutTest
## Módulo 8c: procedimentos e listas no montar o programa, na tela de desafio, com
## o conteúdo real e cliques de verdade: a definição fixa no topo, a chamada, a
## animação entrando na definição, o "para cada" com "repita pedido vezes", a fila
## de NPCs, as mensagens novas, M8B-04 e o pior caso de layout em 480×270.

const WORLD := preload("res://scenes/world/world.tscn")
const PROC_ID := "lg.tutorial.contornar.001"
const LIST_ID := "lg.tutorial.fila.001"
const BOTH_ID := "lg.tutorial.fila_arvores.001"
const SCALE := 2.0

var world
var screen: ChallengeScreen
var _old_size := Vector2i.ZERO
var _gut_layer: CanvasLayer


func before_all() -> void:
	SaveSandbox.enter()


func before_each() -> void:
	GameState.reset()
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer:
		_gut_layer.visible = false
	var root := get_tree().root
	_old_size = root.size
	root.size = Vector2i(960, 540)
	world = WORLD.instantiate()
	add_child_autofree(world)
	await wait_for_signal(EventBus.map_loaded, 3)
	screen = world.challenge_screen
	screen.shuffle = false


func after_each() -> void:
	if _gut_layer:
		_gut_layer.visible = true
	if screen and screen.is_open():
		screen.close()
	get_tree().root.size = _old_size


func _open(id: String) -> ProgramWidget:
	assert_true(world.open_challenge(id), "abre " + id)
	await wait_process_frames(3)
	var w := screen.widget as ProgramWidget
	assert_not_null(w)
	return w


func _show(c: Dictionary) -> ProgramWidget:
	screen.show_challenge("fx.8c", c, ChallengeService.SUPPORTED[c["type"]])
	await wait_process_frames(3)
	return screen.widget as ProgramWidget


func _btn(w: ProgramWidget, name: String) -> Button:
	var b := w.find_child(name, true, false) as Button
	if b == null:
		b = w.dock().find_child(name, true, false) as Button
	assert_not_null(b, "botão " + name)
	return b


func _texts(w: ProgramWidget) -> Array:
	var out := []
	for r in w._rows:
		out.append(r.text.strip_edges())
	return out


func _mouse(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos * SCALE
	ev.global_position = ev.position
	get_viewport().push_input(ev)


func _click(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	_mouse(at, true)
	await wait_process_frames(1)
	_mouse(at, false)
	await wait_process_frames(1)


## Toca na linha [param i] do programa (rolando a lista até ela antes).
func _tap_line(w: ProgramWidget, i: int) -> void:
	await wait_process_frames(2)  # layout das linhas novas
	w._scroll.ensure_control_visible(w._rows[i])
	await wait_process_frames(2)
	await _click(w._rows[i])


func _wait_run(w: ProgramWidget) -> void:
	for i in 2400:
		if not w.grid.is_playing():
			break
		await wait_process_frames(1)
	await wait_process_frames(1)


func _blockers(root: Node, button: Control) -> Array:
	var order: Array[Control] = []
	_collect(root, order)
	var center := button.get_global_rect().get_center()
	var after := false
	var found := []
	for c in order:
		if c == button:
			after = true
			continue
		if not after or c.is_ancestor_of(button) or button.is_ancestor_of(c):
			continue
		if c.is_visible_in_tree() and c.mouse_filter != Control.MOUSE_FILTER_IGNORE \
				and c.get_global_rect().has_point(center):
			found.append(c)
	return found


func _collect(n: Node, out: Array[Control]) -> void:
	if n is Control:
		out.append(n)
	for child in n.get_children():
		_collect(child, out)


# --- procedimentos ---------------------------------------------------------------------------

func test_definicao_vem_pronta_e_nao_sai() -> void:
	var w := await _open(PROC_ID)
	assert_eq(_texts(w), ["definir contornar", "fim"])
	assert_eq(w.program, [{"do": "definir", "name": "contornar", "body": []}])
	# Só a definição vazia: nada para rodar (no tablet, um toque perdido em Rodar contava
	# como tentativa errada).
	assert_true(_btn(w, "Run").disabled, "só a definição vazia: Rodar desativado")
	var answers := []
	w.answered.connect(func(a: Dictionary) -> void: answers.append(a))
	w.run()
	assert_eq(answers, [], "e rodar não conta tentativa")
	for i in 2:
		await _tap_line(w, i)
		assert_eq(w.selected, i)
		assert_true(_btn(w, "Delete").disabled, "linha %d da definição: Apagar desativado" % [i])
		w.delete_selected()
		assert_eq(_texts(w), ["definir contornar", "fim"], "a definição continua")
		w.select(i)  # desfaz a escolha
	assert_not_null(w.dock().find_child("Block_call_contornar", true, false), "o bloco de chamada na paleta")
	assert_null(w.dock().find_child("Block_definir", true, false), "definir não é bloco da paleta")


func test_montar_o_procedimento_com_toques() -> void:
	var w := await _open(PROC_ID)
	await _tap_line(w, 0)  # definir contornar
	for n in ["Block_virar_esquerda", "Block_andar", "Block_virar_direita", "Block_andar", "Block_andar",
			"Block_virar_direita", "Block_andar", "Block_virar_esquerda"]:
		await _click(_btn(w, n))
	assert_eq(w.program[0]["body"].size(), 8, "os 8 blocos entraram na definição")
	assert_eq(w.lines.size(), 10)
	# Depois do "fim" da definição: o programa principal.
	await _tap_line(w, 9)
	for n in ["Block_andar", "Block_call_contornar", "Block_andar", "Block_call_contornar", "Block_andar"]:
		await _click(_btn(w, n))
	assert_eq(_texts(w).slice(10), ["andar", "contornar", "andar", "contornar", "andar"])
	assert_eq(w.count_label.text, ContentDB.text("prog_count") % [13, 14], "o corpo conta uma vez")
	var answers := []
	w.answered.connect(func(a: Dictionary) -> void: answers.append(a))
	await _click(_btn(w, "Run"))
	await _wait_run(w)
	assert_eq(answers.size(), 1)
	assert_true(ProgramValidator.is_correct(w.challenge, answers[0]), "montado só com toques, aceito")


func test_animacao_entra_na_definicao_e_volta() -> void:
	var w := await _open(PROC_ID)
	w.program = ContentDB.get_challenge(PROC_ID)["solution"].duplicate(true)
	w._rebuild()
	await wait_process_frames(2)
	var lit := []
	w.grid.step_started.connect(func(_i: int) -> void: lit.append(w.running))
	w.run()
	await _wait_run(w)
	# Linhas: 0 definir, 1..8 corpo, 9 fim, 10 andar, 11 contornar, 12 andar, 13 contornar, 14 andar.
	assert_eq(lit, [10, 11, 1, 2, 3, 4, 5, 6, 7, 8, 12, 13, 1, 2, 3, 4, 5, 6, 7, 8, 14])


func test_chamada_dentro_da_definicao_explica() -> void:
	var w := await _open(PROC_ID)
	await _tap_line(w, 0)
	await _click(_btn(w, "Block_call_contornar"))
	assert_eq(w.program[0]["body"], [{"do": "chamar", "name": "contornar"}])
	assert_eq(w.wrong_text(w.current_answer()), ContentDB.text("prog_call_in_def"))


func test_para_cada_dentro_da_definicao_explica() -> void:
	# M8C-03: na fila com árvores, a paleta tem o "para cada" e o procedimento.
	var w := await _open(BOTH_ID)
	await _tap_line(w, 0)
	await _click(_btn(w, "Block_para_cada"))
	assert_eq(w.program[0]["body"], [{"do": "para_cada", "body": []}])
	assert_eq(w.wrong_text(w.current_answer()), ContentDB.text("prog_for_in_def"))


func test_comando_nao_usado_avisa() -> void:
	var w := await _open(PROC_ID)
	w.program = [{"do": "definir", "name": "contornar", "body": [{"do": "andar"}]}, {"do": "andar"}]
	var text := w.wrong_text(w.current_answer())
	assert_string_contains(text, ContentDB.text("prog_unused") % ["contornar"])
	assert_string_contains(text, ContentDB.text("prog_not_at_goal"))


# --- listas --------------------------------------------------------------------------------------

func test_repita_pedido_so_dentro_do_para_cada() -> void:
	var w := await _open(LIST_ID)
	await _click(_btn(w, "Block_para_cada"))
	assert_eq(_texts(w), ["para cada pedido em pedidos faça", "fim"])
	await _click(_btn(w, "Block_repita"))  # entra no corpo
	var seen := []
	for i in 9:
		await wait_process_frames(2)  # layout das linhas novas
		await _click(_btn(w, "Times_1"))
		seen.append(w.program[0]["body"][0]["times"])
	assert_eq(seen, [3, 4, 5, 6, 7, 8, 9, "pedido", 2])
	for i in 8:
		await wait_process_frames(2)
		await _click(_btn(w, "Times_1"))
	assert_eq(_texts(w)[1], "repita pedido vezes")
	assert_eq(_btn(w, "Times_1").text, "pedido")
	# Fora do para cada, o número volta de 9 para 2.
	w.selected = -1
	await _click(_btn(w, "Block_repita"))
	var outside: Dictionary = w.program[1]
	var line := w._line_of(outside)
	for i in 8:
		await wait_process_frames(2)
		await _click(_btn(w, "Times_%d" % [line]))
	assert_eq(outside["times"], 2, "fora do laço não há pedido")


func test_fila_mostra_a_lista_e_as_entregas() -> void:
	var w := await _open(LIST_ID)
	assert_eq(w.status_label.text, "pedidos = [2, 1, 3]")
	assert_eq(w.grid.given, [0, 0, 0])
	# Outro mapa, outra lista.
	w.next_map()
	assert_eq(w.status_label.text, "pedidos = [1, 3]")
	w.next_map()
	w.next_map()
	w.program = ContentDB.get_challenge(LIST_ID)["solution"].duplicate(true)
	w._rebuild()
	await wait_process_frames(2)
	var marked := []
	w.grid.step_started.connect(func(_i: int) -> void: marked.append(w.status_label.text))
	var answers := []
	w.answered.connect(func(a: Dictionary) -> void: answers.append(a))
	w.run()
	await _wait_run(w)
	assert_has(marked, "pedidos = [«2», 1, 3]")
	assert_has(marked, "pedidos = [2, «1», 3]")
	assert_has(marked, "pedidos = [2, 1, «3»]")
	assert_eq(w.grid.given, [2, 1, 3], "cada um recebeu o que pediu")
	assert_eq(answers.size(), 1)
	assert_true(ProgramValidator.is_correct(w.challenge, answers[0]))


func test_mensagens_das_entregas() -> void:
	var w := await _open(LIST_ID)
	var d := {"do": "virar", "to": "direita"}
	w.program = [{"do": "entregar"}]
	assert_eq(w.wrong_text(w.current_answer()), ContentDB.text("prog_on_map") % [1, ContentDB.text("prog_no_one")])
	w.program = [{"do": "andar"}, d, {"do": "entregar"}, {"do": "entregar"}, {"do": "entregar"}]
	assert_eq(w.wrong_text(w.current_answer()),
		ContentDB.text("prog_on_map") % [1, ContentDB.text("prog_wrong_delivery") % [1, 3, 2]])
	w.program = [{"do": "andar"}, d, {"do": "entregar"}, {"do": "entregar"}]
	assert_eq(w.wrong_text(w.current_answer()),
		ContentDB.text("prog_on_map") % [1, ContentDB.text("prog_missing") % [2]])


func test_pedido_no_painel_so_dentro_do_laco() -> void:
	var c := ContentDB.get_challenge(LIST_ID)
	c["blocks"] = ["andar", "virar", "se", "para_cada", "entregar"]
	c["sensors"] = ["frente_livre"]
	var w := await _show(c)
	# Fora do laço: um sensor só, e/ou desativado (M8B-04).
	await _click(_btn(w, "Block_se"))
	assert_eq(w._atom_options(), [{"sense": "frente_livre"}])
	assert_true(_btn(w, "Comb").disabled)
	await _click(_btn(w, "Done"))
	# Dentro do para cada: o pedido entra nas escolhas, e o e/ou volta.
	w.selected = -1
	await _click(_btn(w, "Block_para_cada"))
	await _click(_btn(w, "Block_se"))
	assert_true(w.is_editing())
	assert_has(w._atom_options(), {"var": "pedido", "op": "=", "value": 0})
	assert_false(_btn(w, "Comb").disabled)
	await _click(_btn(w, "Atom_0"))
	assert_eq(_btn(w, "Atom_0").text, "pedido")
	await _click(_btn(w, "Done"))
	assert_eq(ProgramSim.check_program(w.program, c["blocks"], c["sensors"], [], ProgramValidator.opts(c)), "")


func test_fila_com_arvores_juntando_tudo() -> void:
	var w := await _open(BOTH_ID)
	assert_eq(_texts(w), ["definir contornar", "fim"])
	w.program = ContentDB.get_challenge(BOTH_ID)["solution"].duplicate(true)
	w._rebuild()
	var answers := []
	w.answered.connect(func(a: Dictionary) -> void: answers.append(a))
	w.run()
	await _wait_run(w)
	assert_eq(answers.size(), 1)
	assert_true(ProgramValidator.is_correct(w.challenge, answers[0]))


# --- layout -------------------------------------------------------------------------------------

func test_pior_caso_8c_cabe_em_480x270() -> void:
	var c := ContentDB.get_challenge(BOTH_ID)
	# A paleta da fila com árvores (7 botões, 445 px) é perto do máximo (460).
	c["prompt"] = "Entregue os pedidos."  # 1 linha (guia de conteúdo §4.6)
	c["max_blocks"] = 30
	c["scenarios"] = [
		{"rows": ["........", "H.#..#..", "#P##P###", "........", "........", "........"], "facing": "right", "list": [2, 1]},
		{"rows": ["........", "H.#..#..", "#P##P###"], "facing": "right", "list": [0, 3]},
	]
	assert_gte(ProgramSim.palette_width(PseudoLang.palette_labels(c["blocks"], c["procedures"])), ProgramSim.MAX_PALETTE_WIDTH - 20)
	var w := await _show(c)
	assert_true(w.compact)
	# A estimativa do verificador bate com a largura de verdade dos botões.
	var real := (w._palette.size() - 1) * ProgramSim.PALETTE_SEP
	for b in w._palette:
		real += int(b.get_combined_minimum_size().x)
	assert_eq(ProgramSim.palette_width(PseudoLang.palette_labels(c["blocks"], c["procedures"])), real,
		"palette_width estima a linha da tela")
	w.program = ContentDB.get_challenge(BOTH_ID)["solution"].duplicate(true)
	w._rebuild()
	await wait_process_frames(3)
	var view := Rect2(Vector2.ZERO, screen.get_viewport().get_visible_rect().size)
	assert_almost_eq(view.size.y, 270.0, 1.0)
	for b in w._palette + [w.run_button, w.delete_button, w.map_button, screen.exit_button]:
		assert_true(view.encloses(b.get_global_rect()), b.name + " dentro da tela")
		assert_gte(b.size.y, float(ProgramWidget.COMPACT_BUTTON), b.name + " ≥ 48 pt")
		assert_gte(b.size.x, float(ProgramWidget.COMPACT_BUTTON), b.name + " largo o bastante")
		assert_eq(_blockers(screen, b), [], "nada por cima de " + b.name)
		assert_false(b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			b.get_theme_font_size("font_size")).x > b.size.x, b.name + ": o texto cabe no botão")
	assert_true(screen.body.get_global_rect().grow(1).encloses(w.grid.get_global_rect()), "grade 8×6 inteira à vista")
	assert_true(w.status_label.is_visible_in_tree(), "a lista à vista")
	assert_true(view.encloses(w.status_label.get_global_rect()))
	assert_lte(screen.body.get_v_scroll_bar().max_value, screen.body.size.y + 1.0, "a tela não precisa rolar")
	assert_gte(w._scroll.size.y, 2.0 * ChallengeWidget.BUTTON_HEIGHT, "2 linhas do programa à vista")


func test_linha_unica_que_nao_caberia_vira_duas() -> void:
	# M8C-02 (a): 2 blocos, 2 procedimentos de 12 letras e 2 mapas cabem em 7 botões,
	# mas numa linha só (com as ações) passariam de 480: a tela usa duas linhas.
	var c := ContentDB.get_challenge(BOTH_ID)
	c["prompt"] = "Entregue os pedidos."
	c["blocks"] = ["entregar", "para_cada"]
	c["procedures"] = ["contornar_ar", "atravessar_x"]
	assert_lte(w_count(c), ProgramWidget.ONE_ROW_MAX, "7 botões: antes, uma linha só")
	var w := await _show(c)
	assert_gt(w._one_row_width(), ProgramSim.MAX_PALETTE_WIDTH)
	assert_true(w.compact, "duas linhas")
	await wait_process_frames(2)
	var view := Rect2(Vector2.ZERO, screen.get_viewport().get_visible_rect().size)
	for b in w._palette + [w.run_button, w.delete_button, w.map_button]:
		assert_true(view.encloses(b.get_global_rect()), b.name + " dentro da tela")
	# M8C-02 (b): rótulos curtos usam a largura mínima do botão, como na estimativa.
	assert_eq(ProgramSim.PALETTE_MIN_W, ChallengeWidget.BUTTON_HEIGHT)
	c["blocks"] = ["andar", "entregar", "para_cada"]
	c["procedures"] = ["ir", "vo"]
	w = await _show(c)
	var real := (w._palette.size() - 1) * ProgramSim.PALETTE_SEP
	for b in w._palette:
		real += int(b.get_combined_minimum_size().x)
	assert_eq(ProgramSim.palette_width(PseudoLang.palette_labels(c["blocks"], c["procedures"])), real,
		"a estimativa conta a largura mínima dos rótulos curtos")


func w_count(c: Dictionary) -> int:
	return PseudoLang.palette_labels(c["blocks"], c["procedures"]).size() + 2 + int(c["scenarios"].size() > 1)
