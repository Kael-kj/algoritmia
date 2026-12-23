extends GutTest
## Módulo 8a: montar o programa na tela de desafio, com o conteúdo real: tocar,
## escolher a linha, repita, Apagar, arrastar da paleta, Rodar (animação), erro
## com o motivo, acerto e layout em 480×270.

const WORLD := preload("res://scenes/world/world.tscn")
const PATH_ID := "lg.tutorial.caminho.001"
const KEYS_ID := "lg.tutorial.chaves.001"

var world
var screen: ChallengeScreen
var _old_size := Vector2i.ZERO
## A camada do GUT (layer 128) fica por cima de tudo e pega o mouse: escondida
## durante estes testes, os cliques sintéticos chegam aos botões de verdade.
var _gut_layer: CanvasLayer


func before_all() -> void:
	SaveSandbox.enter()  # o mundo salva sozinho (M7-05)


func before_each() -> void:
	GameState.reset()
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	assert_not_null(_gut_layer, "camada do GUT encontrada (M8A-04)")
	if _gut_layer:
		_gut_layer.visible = false
	var root := get_tree().root
	_old_size = root.size
	root.size = Vector2i(960, 540)  # 480×270 lógicos (lição do M5A-R2)
	world = WORLD.instantiate()
	add_child_autofree(world)
	await wait_for_signal(EventBus.map_loaded, 3)
	screen = world.challenge_screen
	screen.shuffle = false


func after_each() -> void:
	if _gut_layer:
		_gut_layer.visible = true
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	if screen and screen.is_open():
		screen.close()
	get_tree().root.size = _old_size


func _open(id: String) -> ProgramWidget:
	assert_true(world.open_challenge(id), "abre " + id)
	await wait_process_frames(3)
	var w := screen.widget as ProgramWidget
	assert_not_null(w, "widget de montar o programa")
	return w


func _block(w: ProgramWidget, name: String) -> Button:
	return w.dock().find_child(name, true, false) as Button


func _texts(w: ProgramWidget) -> Array:
	var out := []
	for r in w._rows:
		out.append(r.text.strip_edges())
	return out


## Janela 960×540 → 480×270 lógicos: o evento entra em coordenadas da janela.
const SCALE := 2.0


func _mouse(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos * SCALE
	ev.global_position = ev.position
	get_viewport().push_input(ev)


func _move(pos: Vector2, rel: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = pos * SCALE
	m.global_position = m.position
	m.relative = rel * SCALE
	m.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(m)


## Clique de verdade (pressionar e soltar) no centro de [param c], pela janela.
func _click(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	_mouse(at, true)
	await wait_process_frames(1)
	_mouse(at, false)
	await wait_process_frames(1)


## Escolhe a linha [param i] (select alterna: tocar de novo desfaz).
func _choose(w: ProgramWidget, i: int) -> void:
	if w.selected != i:
		w.select(i)


func _wait_run(w: ProgramWidget) -> void:
	for i in 600:
		if not w.grid.is_playing():
			break
		await wait_process_frames(1)
	await wait_process_frames(1)


# --- montar --------------------------------------------------------------------------

func test_paleta_tem_so_os_blocos_do_desafio() -> void:
	var w := await _open(PATH_ID)
	assert_not_null(_block(w, "Block_andar"))
	assert_not_null(_block(w, "Block_virar_esquerda"))
	assert_not_null(_block(w, "Block_virar_direita"))
	assert_null(_block(w, "Block_pegar"), "pegar não está na paleta deste desafio")
	assert_null(_block(w, "Block_repita"))
	assert_true(w.run_button.disabled, "programa vazio não roda")
	assert_true(w.delete_button.disabled, "nada escolhido para apagar")
	assert_false(screen.check_button.visible, "Rodar faz o papel do Verificar")
	assert_false(w.count_label.visible, "sem max_blocks, sem contador")


func test_tocar_acrescenta_no_fim_e_depois_da_escolhida() -> void:
	var w := await _open(PATH_ID)
	_block(w, "Block_andar").pressed.emit()
	_block(w, "Block_virar_direita").pressed.emit()
	assert_eq(_texts(w), ["andar", "virar à direita"])
	assert_eq(w.selected, 1, "o bloco novo fica escolhido: o próximo entra depois dele")
	_choose(w, 0)
	_block(w, "Block_virar_esquerda").pressed.emit()
	assert_eq(_texts(w), ["andar", "virar à esquerda", "virar à direita"], "entrou depois da escolhida")
	assert_eq(w.selected, 1)
	w.select(1)
	assert_eq(w.selected, -1, "tocar de novo desfaz a escolha")
	_block(w, "Block_andar").pressed.emit()
	assert_eq(_texts(w)[-1], "andar", "sem escolha: no fim")
	assert_eq(w.current_answer()["program"].size(), 4)


func test_repita_corpo_fim_e_numero() -> void:
	var w := await _open(KEYS_ID)
	assert_true(w.count_label.visible)
	_block(w, "Block_repita").pressed.emit()
	assert_eq(_texts(w), ["repita 2 vezes", "fim"])
	# Com o repita escolhido, o bloco entra no corpo.
	_block(w, "Block_andar").pressed.emit()
	_block(w, "Block_pegar").pressed.emit()
	assert_eq(_texts(w), ["repita 2 vezes", "andar", "pegar", "fim"])
	assert_eq(w._rows[1].text, "    andar", "corpo recuado")
	# Com o fim escolhido, entra depois do repita.
	w.select(3)
	_block(w, "Block_andar").pressed.emit()
	assert_eq(_texts(w), ["repita 2 vezes", "andar", "pegar", "fim", "andar"])
	var p: Array = w.current_answer()["program"]
	assert_eq(p.size(), 2)
	assert_eq(p[0]["body"].size(), 2)
	# Número: 2 → 3 → … → 9 → 2.
	var times := w.find_child("Times_0", true, false) as Button
	assert_eq(times.text, "2")
	times.pressed.emit()
	assert_eq(w.current_answer()["program"][0]["times"], 3)
	for i in 6:
		w.cycle_times(0)
	assert_eq(w.current_answer()["program"][0]["times"], 9)
	w.cycle_times(0)
	assert_eq(w.current_answer()["program"][0]["times"], 2, "depois do 9 volta ao 2")
	assert_eq(w.count_label.text, ContentDB.text("prog_count") % [4, 5])


func test_repita_dentro_de_repita() -> void:
	var w := await _open(KEYS_ID)
	_block(w, "Block_repita").pressed.emit()
	_block(w, "Block_repita").pressed.emit()
	_block(w, "Block_andar").pressed.emit()
	assert_eq(_texts(w), ["repita 2 vezes", "repita 2 vezes", "andar", "fim", "fim"])
	assert_eq(w.current_answer()["program"][0]["body"][0]["body"], [{"do": "andar"}])


func test_apagar() -> void:
	var w := await _open(KEYS_ID)
	_block(w, "Block_andar").pressed.emit()
	_block(w, "Block_repita").pressed.emit()
	_block(w, "Block_pegar").pressed.emit()
	assert_eq(_texts(w), ["andar", "repita 2 vezes", "pegar", "fim"])
	_choose(w, 2)
	w.delete_button.pressed.emit()
	assert_eq(_texts(w), ["andar", "repita 2 vezes", "fim"])
	assert_eq(w.selected, 1, "a escolha vai para a linha de cima")
	_choose(w, 2)  # o fim apaga o repita
	w.delete_button.pressed.emit()
	assert_eq(_texts(w), ["andar"])
	_block(w, "Block_repita").pressed.emit()
	_block(w, "Block_pegar").pressed.emit()
	_choose(w, 1)  # o repita sai com o corpo
	w.delete_button.pressed.emit()
	assert_eq(_texts(w), ["andar"])
	_choose(w, 0)
	w.delete_button.pressed.emit()
	assert_eq(_texts(w), [])
	assert_eq(w.selected, -1)
	assert_true(w.delete_button.disabled)


# --- arrastar ---------------------------------------------------------------------

func test_arrastar_da_paleta_para_uma_linha() -> void:
	var w := await _open(PATH_ID)
	_block(w, "Block_andar").pressed.emit()
	_block(w, "Block_andar").pressed.emit()
	w.select(-1)
	var data = w._drag_block(Vector2.ZERO, {"do": "virar", "to": "direita"})
	assert_true(w._can_drop(Vector2.ZERO, data), "a linha aceita o bloco")
	w._drop_on_line(Vector2.ZERO, data, 0)
	assert_eq(_texts(w), ["andar", "virar à direita", "andar"], "entra depois da linha onde soltou")
	# Solto no espaço do programa (fora das linhas): vai para o fim.
	assert_true(w._can_drop_data(Vector2.ZERO, data))
	w._drop_data(Vector2.ZERO, data)
	assert_eq(_texts(w)[-1], "virar à direita")
	assert_false(w._can_drop_data(Vector2.ZERO, {"row": 1}), "outros dados não entram")


func test_arrasto_de_verdade_pela_janela() -> void:
	# Pressiona na paleta, move além do limiar e solta sobre a 1ª linha.
	var w := await _open(PATH_ID)
	_block(w, "Block_andar").pressed.emit()
	await wait_process_frames(2)
	var from := _block(w, "Block_virar_direita").get_global_rect().get_center()
	var to: Vector2 = w._rows[0].get_global_rect().get_center()
	_mouse(from, true)
	await wait_process_frames(1)
	for k in range(1, 11):
		_move(from.lerp(to, k / 10.0), (to - from) / 10.0)
		await wait_process_frames(1)
	assert_true(get_viewport().gui_is_dragging(), "virou arrasto")
	_mouse(to, false)
	await wait_process_frames(2)
	assert_eq(_texts(w), ["andar", "virar à direita"], "soltou na linha: entrou depois dela")
	assert_eq(screen.body.scroll_vertical, 0, "o arrasto não rolou a tela")


# --- rodar ------------------------------------------------------------------------

func test_rodar_certo_anima_e_conclui() -> void:
	var w := await _open(PATH_ID)
	for b in ["Block_andar", "Block_andar", "Block_andar", "Block_virar_direita", "Block_andar", "Block_andar"]:
		await _click(_block(w, b))
	assert_eq(_texts(w).size(), 6, "6 cliques de verdade, 6 linhas")
	await _click(w.run_button)
	assert_true(w.grid.is_playing(), "anima")
	assert_eq(w.run_button.text, ContentDB.text("prog_skip"))
	assert_true(_block(w, "Block_andar").disabled, "sem editar durante a animação")
	var lit := []
	for i in 400:
		if w.running >= 0 and not w.running in lit:
			lit.append(w.running)
		if not w.grid.is_playing():
			break
		await wait_process_frames(1)
	assert_eq(lit, [0, 1, 2, 3, 4, 5], "cada linha acende na sua vez")
	await wait_process_frames(1)
	assert_true(GameState.is_done(PATH_ID), "chegou à bandeira: concluído")
	assert_true(screen.continue_button.visible)
	assert_true(w.locked)
	assert_eq(w.grid.hero_pos, Vector2(4, 3))


func test_duas_solucoes_diferentes_concluem() -> void:
	# Critério 3 do roteiro: outra solução, montada na tela, também vale.
	var w := await _open(PATH_ID)
	for b in ["Block_virar_direita", "Block_andar", "Block_andar", "Block_virar_esquerda",
			"Block_andar", "Block_andar", "Block_andar"]:
		_block(w, b).pressed.emit()
	w.run_button.pressed.emit()
	w.run_button.pressed.emit()  # Pular: vai direto para o fim
	await _wait_run(w)
	assert_true(GameState.is_done(PATH_ID))


func test_rodar_errado_mostra_o_motivo_e_guarda_o_programa() -> void:
	var w := await _open(PATH_ID)
	for i in 4:
		_block(w, "Block_andar").pressed.emit()
	w.run_button.pressed.emit()
	await _wait_run(w)
	assert_false(GameState.is_done(PATH_ID))
	assert_eq(screen.message_label.text, ContentDB.text("prog_bump"), "o motivo, em português")
	assert_true(screen.hint_button.visible, "Dica depois do erro")
	assert_eq(_texts(w).size(), 4, "o programa não é apagado")
	assert_eq(w.grid.hero_pos, Vector2(4, 1), "o herói fica onde parou")
	# Editar volta o herói ao começo; Rodar de novo funciona.
	_choose(w, 3)
	w.delete_button.pressed.emit()
	assert_eq(w.grid.hero_pos, Vector2(1, 1))
	for b in ["Block_virar_direita", "Block_andar", "Block_andar"]:
		_block(w, b).pressed.emit()
	w.run_button.pressed.emit()
	w.run_button.pressed.emit()
	await _wait_run(w)
	assert_true(GameState.is_done(PATH_ID))


func test_motivos_de_erro() -> void:
	var w := await _open(KEYS_ID)
	var cases := {
		"prog_not_at_goal": [{"do": "repita", "times": 3, "body": [{"do": "andar"}, {"do": "pegar"}]}],
		"prog_nothing": [{"do": "pegar"}],
	}
	for key in cases:
		assert_eq(w.wrong_text({"program": cases[key]}), ContentDB.text(key), key)
	assert_eq(w.wrong_text({"program": [{"do": "repita", "times": 5, "body": [{"do": "andar"}]}]}),
		ContentDB.text("prog_keys_left") % [3])
	assert_eq(w.wrong_text({"program": [{"do": "repita", "times": 9, "body": [{"do": "andar"}]}]}),
		ContentDB.text("prog_bump"))
	# Laço que não acaba: o texto usa o limite do simulador (M8A-05).
	w.challenge["blocks"] = ProgramSim.BLOCKS
	w.challenge.erase("max_blocks")
	var d := {"do": "virar", "to": "direita"}
	var spin := [{"do": "repita", "times": 9, "body": [{"do": "repita", "times": 9, "body": [{"do": "repita", "times": 9, "body": [d]}]}]}]
	assert_eq(w.wrong_text({"program": spin}), ContentDB.text("prog_too_many") % [ProgramSim.MAX_STEPS])


func test_blocos_demais_avisa_sem_rodar() -> void:
	var w := await _open(KEYS_ID)
	for i in 3:
		_block(w, "Block_andar").pressed.emit()
		_block(w, "Block_pegar").pressed.emit()
	assert_eq(w.count_label.text, ContentDB.text("prog_count") % [6, 5])
	w.run_button.pressed.emit()
	await wait_process_frames(2)
	assert_false(w.grid.is_playing(), "não roda")
	assert_eq(screen.message_label.text, ContentDB.text("prog_too_many_blocks") % [5])
	assert_false(GameState.is_done(KEYS_ID))


func test_toque_durante_a_animacao_nao_muda_o_programa() -> void:
	var w := await _open(PATH_ID)
	_block(w, "Block_andar").pressed.emit()
	w.run_button.pressed.emit()
	assert_true(w.grid.is_playing())
	w.insert({"do": "andar"})
	w.select(0)
	w.delete_selected()
	w.cycle_times(0)
	assert_eq(_texts(w), ["andar"])
	await _wait_run(w)


# --- layout ------------------------------------------------------------------------

func test_cabe_na_tela_e_nada_cobre_os_botoes() -> void:
	for id in [PATH_ID, KEYS_ID]:
		var w := await _open(id)
		for i in 7:
			_block(w, "Block_andar").pressed.emit()
		await wait_process_frames(3)
		var view := Rect2(Vector2.ZERO, screen.get_viewport().get_visible_rect().size)
		assert_almost_eq(view.size.y, 270.0, 1.0)
		for b in w._palette + [w.run_button, w.delete_button, screen.exit_button]:
			assert_true(view.encloses(b.get_global_rect()), "%s: %s dentro da tela" % [id, b.name])
			assert_gte(b.size.y, float(ChallengeWidget.BUTTON_HEIGHT), b.name + " ≥ 48 pt")
			assert_eq(_blockers(screen, b), [], "nada por cima de " + b.name)
		var body := screen.body.get_global_rect()
		assert_true(body.grow(1).encloses(w.grid.get_global_rect()), id + ": grade à vista")
		assert_gte(w.grid.scale_factor, 1.0)
		for r in w._rows:
			assert_gte(r.size.y, float(ChallengeWidget.BUTTON_HEIGHT))
		assert_gt(w._scroll.get_v_scroll_bar().max_value, w._scroll.size.y, "programa longo: a lista rola")
		assert_true(view.encloses(w._scroll.get_global_rect()), "a lista do programa cabe na tela")
		var last: Button = w._rows[-1]
		assert_true(w._scroll.get_global_rect().grow(1).encloses(last.get_global_rect()), "o bloco novo fica à vista")
		screen.close()
		await wait_process_frames(2)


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


func test_dedo_rola_o_programa_e_a_grade_fica() -> void:
	var w := await _open(PATH_ID)
	for i in 8:
		_block(w, "Block_andar").pressed.emit()
	await wait_process_frames(3)
	w._scroll.scroll_vertical = 0
	var grid_at := w.grid.get_global_rect()
	var pos: Vector2 = w._scroll.get_global_rect().get_center()
	_mouse(pos, true)
	await wait_process_frames(1)
	for i in 20:  # dedo para cima: a lista desce
		pos.y -= 2
		_move(pos, Vector2(0, -2))
		await wait_process_frames(1)
	_mouse(pos, false)
	await wait_process_frames(2)
	assert_gt(w._scroll.scroll_vertical, 20, "a lista do programa rolou")
	assert_eq(screen.body.scroll_vertical, 0, "a área do desafio não rolou")
	assert_eq(w.grid.get_global_rect(), grid_at, "a grade ficou no lugar")
	assert_eq(w.selected, 7, "rolar não troca a linha escolhida")


func test_linha_que_roda_fica_a_vista() -> void:
	var w := await _open(KEYS_ID)
	for i in 3:
		_block(w, "Block_andar").pressed.emit()
		_block(w, "Block_pegar").pressed.emit()
	w.run_button.pressed.emit()  # 6 blocos > 5: não roda; tira o limite para ver a animação
	await wait_process_frames(2)
	w.challenge.erase("max_blocks")
	w._scroll.scroll_vertical = 0
	w.run_button.pressed.emit()
	var seen := 0
	for i in 600:
		if not w.grid.is_playing():
			break
		await wait_process_frames(1)
		if w.running >= 0:
			var box := w._scroll.get_global_rect().grow(1)
			assert_true(box.encloses(w._rows[w.running].get_global_rect()), "linha %d à vista" % [w.running])
			seen += 1
	assert_gt(seen, 10)


# --- auditoria M8A ------------------------------------------------------------------

## Toque de verdade (dedo [param index]) pela entrada do sistema, com o mouse
## emulado do 1º dedo, como no tablet e no iPhone.
func _finger(index: int, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.pressed = pressed
	ev.position = pos * SCALE
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await wait_process_frames(2)


func _drag_finger(index: int, from: Vector2, to: Vector2) -> void:
	for k in range(1, 6):
		var ev := InputEventScreenDrag.new()
		ev.index = index
		ev.position = from.lerp(to, k / 5.0) * SCALE
		ev.relative = (to - from) / 5.0 * SCALE
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await wait_process_frames(1)


func test_um_dedo_sozinho_insere() -> void:
	var w := await _open(PATH_ID)
	var at := _block(w, "Block_andar").get_global_rect().get_center()
	await _finger(0, at, true)
	await _finger(0, at, false)
	assert_eq(_texts(w), ["andar"], "o toque de um dedo vale")


func test_segundo_dedo_nao_insere() -> void:
	# M8A-01 (X2): dedo 0 segura andar, dedo 1 toca virar ←: nenhum dos dois vale.
	var w := await _open(PATH_ID)
	var a := _block(w, "Block_andar").get_global_rect().get_center()
	var e := _block(w, "Block_virar_esquerda").get_global_rect().get_center()
	await _finger(0, a, true)
	await _finger(1, e, true)
	await _finger(1, e, false)
	await _finger(0, a, false)
	assert_eq(_texts(w), [], "gesto de dois dedos não insere nada")
	# Depois, um toque normal volta a valer.
	await _finger(0, a, true)
	await _finger(0, a, false)
	assert_eq(_texts(w), ["andar"])


func test_segundo_dedo_durante_a_rolagem_nao_insere() -> void:
	# M8A-01 (X5): dedo 0 rolando a lista, dedo 1 toca a paleta.
	var w := await _open(PATH_ID)
	for i in 6:
		_block(w, "Block_andar").pressed.emit()
	await wait_process_frames(3)
	var before := _texts(w).size()
	var from: Vector2 = w._scroll.get_global_rect().get_center()
	await _finger(0, from, true)
	await _drag_finger(0, from, from + Vector2(0, -20))
	var e := _block(w, "Block_virar_esquerda").get_global_rect().get_center()
	await _finger(1, e, true)
	await _finger(1, e, false)
	await _finger(0, from + Vector2(0, -20), false)
	assert_eq(_texts(w).size(), before, "nada entrou no meio da rolagem")


func test_toque_que_escorrega_vale_como_toque() -> void:
	# M8A-02 (X6): o dedo escorrega e o arrasto é solto no próprio botão.
	var w := await _open(PATH_ID)
	var b := _block(w, "Block_virar_direita")
	var at := b.get_global_rect().get_center()
	_mouse(at, true)
	await wait_process_frames(1)
	for k in range(1, 7):
		_move(at + Vector2(4 * k, 0), Vector2(4, 0))
		await wait_process_frames(1)
	assert_true(get_viewport().gui_is_dragging(), "o escorregão virou arrasto")
	assert_true(b.get_global_rect().has_point(at + Vector2(24, 0)), "ainda dentro do botão")
	_mouse(at + Vector2(24, 0), false)
	await wait_process_frames(3)
	assert_eq(_texts(w), ["virar à direita"], "o bloco não se perde")
	# Arrastado para longe do botão e solto sobre a grade (que não aceita bloco): não insere.
	var a := _block(w, "Block_andar").get_global_rect().get_center()
	_mouse(a, true)
	await wait_process_frames(1)
	for k in range(1, 11):
		_move(a + Vector2(0, -8 * k), Vector2(0, -8))
		await wait_process_frames(1)
	_mouse(a + Vector2(0, -80), false)
	await wait_process_frames(3)
	assert_eq(_texts(w).size(), 1, "solto longe do botão: não vale como toque")


func test_toque_na_paleta_logo_depois_de_arrasto_e_ignorado() -> void:
	# M8A-03 (P3): a paleta respeita o tap_allowed.
	var w := await _open(PATH_ID)
	w._drag_end_msec = Time.get_ticks_msec()
	_block(w, "Block_andar").pressed.emit()
	assert_eq(_texts(w), [], "o soltar do arrasto não vira toque")


func test_rodar_de_novo_pula_para_o_fim() -> void:
	# M8A-03 (P12): o plano promete que Rodar durante a animação pula para o fim.
	var w := await _open(PATH_ID)
	for b in ["Block_andar", "Block_andar", "Block_andar", "Block_virar_direita", "Block_andar", "Block_andar"]:
		_block(w, b).pressed.emit()
	w.run_button.pressed.emit()
	await wait_process_frames(2)
	assert_true(w.grid.is_playing())
	w.run_button.pressed.emit()
	assert_false(w.grid.is_playing(), "pulou na hora")
	assert_eq(w.grid.hero_pos, Vector2(4, 3), "herói já na bandeira")
	await wait_process_frames(1)
	assert_true(GameState.is_done(PATH_ID))
