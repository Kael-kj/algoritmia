extends GutTest
## Módulo 8b: as peças novas do montar o programa na tela de desafio, com o
## conteúdo real: se/senão, enquanto, variáveis, painel de condição, vários
## mapas, sim/não na animação, paleta em 2 linhas e layout em 480×270.
## Também as pendências do 8a: M8A-R1 (arrasto com 2 dedos) e M8A-R2 (foco).

const WORLD := preload("res://scenes/world/world.tscn")
const IF_ID := "lg.tutorial.desvio.001"
const WHILE_ID := "lg.tutorial.ate_chegar.001"
const COINS_ID := "lg.tutorial.moedas.001"
const PATH_ID := "lg.tutorial.caminho.001"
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
	assert_not_null(_gut_layer, "camada do GUT encontrada")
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
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	if screen and screen.is_open():
		screen.close()
	get_tree().root.size = _old_size


func _open(id: String) -> ProgramWidget:
	assert_true(world.open_challenge(id), "abre " + id)
	await wait_process_frames(3)
	var w := screen.widget as ProgramWidget
	assert_not_null(w)
	return w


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


func _choose(w: ProgramWidget, i: int) -> void:
	if w.selected != i:
		w.select(i)


func _wait_run(w: ProgramWidget) -> void:
	for i in 1200:
		if not w.grid.is_playing():
			break
		await wait_process_frames(1)
	await wait_process_frames(1)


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


# --- paleta e layout ------------------------------------------------------------------

func test_paleta_em_duas_linhas_so_quando_precisa() -> void:
	var cases := {IF_ID: true, COINS_ID: true, WHILE_ID: false, PATH_ID: false}
	for id in cases:
		var w := await _open(id)
		assert_eq(w.compact, cases[id], id)
		var rows := w.dock().get_children()
		assert_eq(rows.size(), 2 if cases[id] else 1, id + ": linhas da paleta")
		if cases[id]:
			for b in w._palette:
				assert_eq(b.get_parent(), rows[0], id + ": blocos na 1ª linha")
			assert_eq(w.run_button.get_parent(), rows[1], id + ": ações na 2ª linha")
		assert_eq(w.cond_button != null, id != PATH_ID, id + ": botão Condição")
		assert_eq(w.else_button != null, id in [IF_ID, COINS_ID], id + ": botão senão")
		assert_eq(w.map_button.visible, id != PATH_ID, id + ": botão Mapa")
		assert_eq(w.status_label.visible, id != PATH_ID, id + ": linha de estado reservada")
		screen.close()
		await wait_process_frames(2)


func test_cabe_na_tela_sem_rolar_e_nada_cobre_os_botoes() -> void:
	for id in [IF_ID, WHILE_ID, COINS_ID]:
		var w := await _open(id)
		w.program = ContentDB.get_challenge(id)["solution"].duplicate(true)
		w._rebuild()
		await wait_process_frames(3)
		var view := Rect2(Vector2.ZERO, screen.get_viewport().get_visible_rect().size)
		var buttons: Array = w._palette + [w.run_button, w.delete_button, w.map_button, w.cond_button, screen.exit_button]
		if w.else_button:
			buttons.append(w.else_button)
		for b in buttons:
			assert_true(view.encloses(b.get_global_rect()), "%s: %s dentro da tela" % [id, b.name])
			# 37 px × 1,30 (pior escala medida, M5A-04) ≈ 48 pt.
			assert_gte(b.size.y, float(ProgramWidget.COMPACT_BUTTON), "%s: %s ≥ 48 pt" % [id, b.name])
			assert_eq(_blockers(screen, b), [], "%s: nada por cima de %s" % [id, b.name])
		var body := screen.body.get_global_rect()
		assert_true(body.grow(1).encloses(w.grid.get_global_rect()), id + ": grade inteira à vista")
		assert_lte(screen.body.get_v_scroll_bar().max_value, screen.body.size.y + 1.0, id + ": a tela não precisa rolar")
		for r in w._rows:
			assert_true(r.clip_contents, id + ": o texto da linha não invade os vizinhos")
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


# --- se, senão, enquanto ----------------------------------------------------------------

func test_se_entra_com_painel_aberto_e_vira_texto() -> void:
	var w := await _open(IF_ID)
	await _click(_btn(w, "Block_se"))
	assert_true(w.is_editing(), "se novo abre o painel de condição")
	assert_true(w.cond_panel.visible)
	assert_false(w._top.visible, "o painel toma o lugar da grade")
	assert_false(_btn(w, "Block_andar").is_visible_in_tree(), "paleta some durante o painel")
	assert_true(w.run_button.disabled, "Rodar parado durante o painel")
	await _click(_btn(w, "Done"))
	assert_false(w.is_editing())
	assert_true(w._top.visible)
	assert_eq(_texts(w), ["se frente livre então", "fim"])
	assert_eq(w.program, [{"do": "se", "cond": {"sense": "frente_livre"}, "then": []}])


func test_corpo_senao_e_fim() -> void:
	var w := await _open(IF_ID)
	await _click(_btn(w, "Block_se"))
	await _click(_btn(w, "Done"))
	assert_eq(w.selected, 0, "o se novo fica escolhido")
	await _click(_btn(w, "Block_andar"))
	assert_eq(_texts(w), ["se frente livre então", "andar", "fim"], "com o se escolhido, entra no então")
	assert_true(w.else_button.disabled, "senão só com a linha do se escolhida")
	_choose(w, 0)
	assert_false(w.else_button.disabled)
	await _click(w.else_button)
	assert_eq(_texts(w), ["se frente livre então", "andar", "senão", "fim"])
	assert_eq(w.else_button.get_meta("state", ""), "selected", "o botão mostra que o senão está ligado")
	assert_eq(w.selected, 2, "ligou o senão: a linha senão fica escolhida (tablet)")
	_choose(w, 2)
	await _click(_btn(w, "Block_virar_direita"))
	assert_eq(_texts(w), ["se frente livre então", "andar", "senão", "virar à direita", "fim"], "com senão escolhido, entra no senão")
	assert_eq(w.program[0]["else"], [{"do": "virar", "to": "direita"}])
	_choose(w, 4)
	await _click(_btn(w, "Block_andar"))
	assert_eq(_texts(w)[-1], "andar", "com fim escolhido, entra depois do se")
	assert_eq(w.program.size(), 2)
	# Apagar a linha senão tira só o senão (e o que estava nele).
	_choose(w, 2)
	w.delete_selected()
	assert_eq(_texts(w), ["se frente livre então", "andar", "fim", "andar"])
	assert_false(w.program[0].has("else"))
	# Apagar o fim apaga o se inteiro.
	_choose(w, 2)
	w.delete_selected()
	assert_eq(_texts(w), ["andar"])


func test_repita_com_se_dentro_resolve_os_dois_mapas() -> void:
	var w := await _open(IF_ID)
	await _click(_btn(w, "Block_repita"))
	for i in 3:
		w.cycle_times(0)
	await _click(_btn(w, "Block_se"))
	await _click(_btn(w, "Done"))
	await _click(_btn(w, "Block_andar"))
	_choose(w, 1)
	await _click(w.else_button)
	_choose(w, 3)
	await _click(_btn(w, "Block_virar_direita"))
	assert_eq(_texts(w), ["repita 5 vezes", "se frente livre então", "andar", "senão", "virar à direita", "fim", "fim"])
	await _click(w.run_button)
	assert_true(w.grid.is_playing())
	await _wait_run(w)
	assert_true(GameState.is_done(IF_ID), "o mesmo programa nos 2 mapas")


func test_sim_e_nao_na_animacao() -> void:
	var w := await _open(IF_ID)
	w.program = [{"do": "repita", "times": 5, "body": [{"do": "se", "cond": {"sense": "frente_livre"}, "then": [{"do": "andar"}], "else": [{"do": "virar", "to": "direita"}]}]}]
	w._rebuild()
	_choose(w, 1)  # a linha do se: o botão senão fica marcado
	assert_eq(w.else_button.get_meta("state", ""), "selected")
	assert_true(w.status_label.is_visible_in_tree(), "a linha de estado já ocupa seu espaço antes de rodar (tablet)")
	await wait_process_frames(2)
	var list_rect: Rect2 = w._scroll.get_global_rect()
	w.run()
	var seen := {}
	var jumps := 0
	for i in 900:
		# Só durante a animação: no acerto, a mensagem (mais alta) faz a tela rolar.
		if w.grid.is_playing() and not w._scroll.get_global_rect().is_equal_approx(list_rect):
			jumps += 1
		if w.running == 1:
			var state: String = w._rows[1].get_meta("state", "")
			seen[w.running_test] = state
			if w.running_test != "":
				assert_string_contains(w.status_label.text, ContentDB.text("prog_" + w.running_test))
		if not w.grid.is_playing():
			break
		await wait_process_frames(1)
	assert_eq(seen.get("yes"), "right", "teste verdadeiro: linha verde")
	assert_eq(seen.get("no"), "wrong", "teste falso: linha vermelha")
	await _wait_run(w)
	assert_eq(jumps, 0, "a lista não muda de lugar quando o sim/não aparece (tablet)")
	assert_true(GameState.is_done(IF_ID))
	for b in [w.else_button, w.cond_button, w.delete_button]:
		assert_true(b.disabled, b.name + " desativado no acerto")
		assert_false(b.has_theme_color_override("font_disabled_color"), b.name + " parece desativado (tablet)")


func test_enquanto_nos_3_corredores_e_o_nao_do_painel() -> void:
	var w := await _open(WHILE_ID)
	await _click(_btn(w, "Block_enquanto"))
	assert_true(w.is_editing())
	assert_eq(_btn(w, "Atom_0").text, "na bandeira")
	await _click(_btn(w, "Not_0"))
	assert_eq(w._cond_label.text, "não na bandeira")
	await _click(_btn(w, "Done"))
	await _click(_btn(w, "Block_andar"))
	assert_eq(_texts(w), ["enquanto não na bandeira faça", "andar", "fim"])
	await _click(w.run_button)
	await _wait_run(w)
	assert_true(GameState.is_done(WHILE_ID))


func test_laco_sem_fim_avisa() -> void:
	var w := await _open(WHILE_ID)
	w.program = [{"do": "enquanto", "cond": {"not": {"sense": "na_bandeira"}}, "body": []}]
	w._rebuild()
	w.run()
	w.run()  # Pular
	await _wait_run(w)
	assert_false(GameState.is_done(WHILE_ID))
	assert_eq(screen.message_label.text, ContentDB.text("prog_on_map") % [1, ContentDB.text("prog_too_many") % [ProgramSim.MAX_STEPS]])


# --- painel de condição -------------------------------------------------------------------

func test_painel_monta_e_ou_nao_com_duas_partes() -> void:
	var w := await _open(COINS_ID)
	await _click(_btn(w, "Block_se"))
	assert_eq(w.program[0]["cond"], {"sense": "ha_moeda"}, "começa no 1º sensor")
	assert_null(w.cond_panel.find_child("Atom_1", true, false), "sem e/ou: só uma parte")
	await _click(_btn(w, "Comb"))
	await wait_process_frames(1)
	assert_eq(_btn(w, "Comb").text, "e")
	await _click(_btn(w, "Atom_1"))  # ha_moeda → na_bandeira
	await _click(_btn(w, "Not_1"))
	assert_eq(w.program[0]["cond"], {"and": [{"sense": "ha_moeda"}, {"not": {"sense": "na_bandeira"}}]})
	assert_eq(w._cond_label.text, "há moeda aqui e não na bandeira")
	await _click(_btn(w, "Comb"))
	assert_eq(w.program[0]["cond"], {"or": [{"sense": "ha_moeda"}, {"not": {"sense": "na_bandeira"}}]})
	# A parte com variável ganha operador e número.
	await _click(_btn(w, "Atom_0"))  # → na_bandeira
	await _click(_btn(w, "Atom_0"))  # → moedas = 0
	assert_eq(_btn(w, "Atom_0").text, "moedas")
	for i in 2:
		await _click(_btn(w, "Op_0"))
	for i in 3:
		await _click(_btn(w, "Value_0"))
	assert_eq(w.program[0]["cond"]["or"][0], {"var": "moedas", "op": ">", "value": 3})
	assert_eq(w._cond_label.text, "moedas > 3 ou não na bandeira")
	# De volta a uma parte.
	await _click(_btn(w, "Comb"))
	assert_eq(w.program[0]["cond"], {"var": "moedas", "op": ">", "value": 3})
	await _click(_btn(w, "Done"))
	assert_eq(_texts(w)[0], "se moedas > 3 então")
	# Toda condição do painel é aceita pelo simulador (no máximo 2 partes).
	assert_eq(ProgramSim.check_cond(w.program[0]["cond"], w.sensors, w.variables), "")


func test_painel_cabe_na_tela_e_nada_o_cobre() -> void:
	for id in [IF_ID, WHILE_ID, COINS_ID]:
		var w := await _open(id)
		await _click(_btn(w, "Block_se" if id != WHILE_ID else "Block_enquanto"))
		var one := w._atom_options().size() < 2
		assert_eq(_btn(w, "Comb").disabled, one, id + ": e/ou só com mais de uma escolha (M8B-04)")
		await _click(_btn(w, "Comb"))
		await wait_process_frames(2)
		var body := screen.body.get_global_rect()
		var names := ["Done", "Comb", "Not_0", "Atom_0"] + ([] if one else ["Not_1", "Atom_1"])
		for n in names:
			var b := _btn(w, n)
			assert_true(body.grow(1).encloses(b.get_global_rect()), "%s: %s à vista" % [id, n])
			assert_eq(_blockers(screen, b), [], "%s: nada por cima de %s" % [id, n])
		assert_lte(screen.body.get_v_scroll_bar().max_value, screen.body.size.y + 1.0, id + ": o painel não precisa rolar")
		await _click(_btn(w, "Done"))
		assert_true(_btn(w, "Block_andar").is_visible_in_tree(), id + ": a paleta volta")
		screen.close()
		await wait_process_frames(2)


func test_condicao_reabre_pela_linha_escolhida() -> void:
	var w := await _open(COINS_ID)
	await _click(_btn(w, "Block_enquanto"))
	await _click(_btn(w, "Done"))
	await _click(_btn(w, "Block_andar"))
	assert_true(w.cond_button.disabled, "andar escolhido: sem condição")
	_choose(w, 2)
	assert_true(w.cond_button.disabled, "fim escolhido: sem condição")
	_choose(w, 0)
	assert_false(w.cond_button.disabled)
	assert_true(w.else_button.disabled, "enquanto não tem senão")
	await _click(w.cond_button)
	assert_true(w.is_editing())
	await _click(_btn(w, "Not_0"))
	await _click(_btn(w, "Done"))
	assert_eq(_texts(w)[0], "enquanto não há moeda aqui faça")


# --- variáveis -----------------------------------------------------------------------------

func test_atribuir_troca_o_valor() -> void:
	var w := await _open(COINS_ID)
	await _click(_btn(w, "Block_atribuir"))
	assert_eq(_texts(w), ["moedas ← 0"])
	var seen := []
	for i in ProgramWidget.ASSIGN_CHOICES:
		await _click(_btn(w, "Assign_0"))
		seen.append(_texts(w)[0])
	assert_eq(seen.slice(0, 3), ["moedas ← 1", "moedas ← 2", "moedas ← 3"])
	assert_eq(seen.slice(8), ["moedas ← 9", "moedas ← moedas + 1", "moedas ← moedas - 1", "moedas ← 0"])
	assert_eq(w.program[0], {"do": "atribuir", "var": "moedas", "value": 0})
	assert_null(w.find_child("Var_0", true, false), "1 variável: sem botão de trocar")


func test_contar_moedas_mostra_o_valor_e_conclui() -> void:
	var w := await _open(COINS_ID)
	w.program = ContentDB.get_challenge(COINS_ID)["solution"].duplicate(true)
	w._rebuild()
	assert_eq(w.status_label.text, "moedas = 0")
	w.run()
	var values := {}
	for i in 900:
		values[w.status_label.text.get_slice("  ·  ", 0)] = true
		if not w.grid.is_playing():
			break
		await wait_process_frames(1)
	assert_true(values.has("moedas = 1"), "o valor muda durante a animação")
	await _wait_run(w)
	assert_true(GameState.is_done(COINS_ID))
	assert_string_starts_with(w.status_label.text, "moedas = 2", "no fim, o valor do mapa que rodou")
	# Editar o programa volta as variáveis a 0.
	w.locked = false
	w.insert({"do": "andar"})
	assert_eq(w.status_label.text, "moedas = 0", "editou: as variáveis voltam a 0")


func test_valor_errado_diz_o_mapa_e_os_numeros() -> void:
	var w := await _open(COINS_ID)
	var fixed := [{"do": "atribuir", "var": "moedas", "value": 2},
		{"do": "enquanto", "cond": {"not": {"sense": "na_bandeira"}}, "body": [{"do": "andar"}]}]
	var inner := ContentDB.text("prog_wrong_value") % ["moedas", 2, 3]
	assert_eq(w.wrong_text({"program": fixed}), ContentDB.text("prog_on_map") % [2, inner])
	w.program = fixed
	w._rebuild()
	w.run()
	assert_eq(w.shown, 1, "anima o mapa que falhou")
	await _wait_run(w)
	assert_eq(screen.message_label.text, ContentDB.text("prog_on_map") % [2, inner])


# --- mapas -------------------------------------------------------------------------------------

func test_botao_mapa_troca_o_cenario() -> void:
	var w := await _open(WHILE_ID)
	assert_eq(w.map_button.text, ContentDB.text("prog_map") % [1, 3])
	var sizes := []
	for i in 3:
		sizes.append(w.grid.scenario["size"])
		await _click(w.map_button)
	assert_eq(w.shown, 0, "volta ao 1º")
	assert_eq(sizes, [Vector2i(5, 3), Vector2i(8, 3), Vector2i(6, 3)])
	w.program = [{"do": "andar"}]
	w._rebuild()
	w.run()
	assert_true(w.map_button.disabled, "sem trocar de mapa durante a animação")
	await _wait_run(w)


# --- pendências do 8a ----------------------------------------------------------------------------

func test_arrasto_com_dois_dedos_nao_comeca() -> void:
	# M8A-R1: o dedo 0 arrasta um bloco da paleta enquanto o dedo 1 está na tela.
	var w := await _open(PATH_ID)
	var a := w.dock().find_child("Block_andar", true, false) as Button
	var at := a.get_global_rect().get_center()
	await _finger(0, at, true)
	await _finger(1, at + Vector2(0, -120), true)
	assert_true(w._multi_touch)
	assert_null(w._drag_block(Vector2.ZERO, {"do": "andar"}, a), "a guarda recusa o arrasto")
	await _drag_finger(0, at, at + Vector2(0, -90))
	assert_false(get_viewport().gui_is_dragging(), "nenhum arrasto começou")
	await _finger(0, at + Vector2(0, -90), false)
	await _finger(1, at + Vector2(0, -120), false)
	assert_eq(_texts(w), [], "nada entrou")


func test_perder_o_foco_zera_os_dedos() -> void:
	# M8A-R2: um dedo que nunca foi solto (app em segundo plano) não prende o gesto.
	# O dedo 1 fica na tela quando o app vai para o segundo plano e nunca é solto.
	var w := await _open(PATH_ID)
	var a := (w.dock().find_child("Block_andar", true, false) as Button).get_global_rect().get_center()
	var far: Vector2 = w.grid.get_global_rect().get_center()
	for what in [Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_PAUSED]:
		await _finger(0, far, true)
		await _finger(1, far, true)
		await _finger(0, far, false)
		assert_eq(w._touches.size(), 1, "o dedo 1 ficou")
		w.notification(what)
		assert_eq(w._touches.size(), 0, "a contagem zera (%d)" % [what])
		# De volta ao app: um toque normal com o dedo 0 vale.
		var before := _texts(w).size()
		await _finger(0, a, true)
		assert_false(w._multi_touch, "o toque seguinte não conta o dedo perdido")
		await _finger(0, a, false)
		assert_eq(_texts(w).size(), before + 1, "e vale (%d)" % [what])


# --- Voltar, 2 variáveis e o pior caso ---------------------------------------------------------

func test_voltar_desfaz_o_painel() -> void:
	var w := await _open(COINS_ID)
	await _click(_btn(w, "Block_enquanto"))
	await _click(_btn(w, "Done"))
	var before: Dictionary = w.program[0]["cond"].duplicate(true)
	_choose(w, 0)
	await _click(w.cond_button)
	await _click(_btn(w, "Not_0"))
	await _click(_btn(w, "Comb"))
	assert_ne(w.program[0]["cond"], before, "o painel muda na hora")
	await _click(_btn(w, "Back"))
	assert_false(w.is_editing(), "Voltar fecha o painel")
	assert_eq(w.program[0]["cond"], before, "e desfaz o que mudou")
	assert_eq(_texts(w)[0], "enquanto há moeda aqui faça")
	assert_true(_btn(w, "Block_andar").is_visible_in_tree(), "a paleta volta")


## Desafio sintético com TODOS os blocos, 4 sensores, 2 variáveis e 2 mapas.
func _worst() -> Dictionary:
	var c := ContentDB.get_challenge(COINS_ID)
	# Os 8 blocos do 8b (o máximo da paleta, ProgramSim.MAX_PALETTE).
	c["blocks"] = ["andar", "virar", "pegar", "repita", "se", "enquanto", "atribuir"]
	c["sensors"] = ProgramSim.SENSORS.duplicate()
	c["variables"] = ["moedas", "passos"]
	c["max_blocks"] = 20
	c["scenarios"] = [
		{"rows": ["########", "#HM.K..#", "#.####.#", "#......#", "#.MM..G#", "########"], "facing": "right"},
		{"rows": ["########", "#H....G#", "########"], "facing": "right"},
	]
	return c


func test_pior_caso_cabe_em_480x270() -> void:
	var c := _worst()
	c["prompt"] = "Conte as moedas e os passos."  # 1 linha (guia de conteúdo §4.6)
	screen.show_challenge("fx.pior", c, ChallengeService.SUPPORTED[c["type"]])
	await wait_process_frames(3)
	var w := screen.widget as ProgramWidget
	assert_true(w.compact)
	w.program = [{"do": "repita", "times": 2, "body": [
		{"do": "enquanto", "cond": {"and": [{"not": {"sense": "na_bandeira"}}, {"var": "passos", "op": "<", "value": 9}]}, "body": [
			{"do": "se", "cond": {"or": [{"sense": "ha_moeda"}, {"sense": "ha_chave"}]}, "then": [
				{"do": "atribuir", "var": "moedas", "add": 1}], "else": [{"do": "atribuir", "var": "passos", "add": 1}]}]}]}]
	w._rebuild()
	await wait_process_frames(3)
	var view := Rect2(Vector2.ZERO, screen.get_viewport().get_visible_rect().size)
	assert_almost_eq(view.size.y, 270.0, 1.0)
	for b in w._palette + [w.run_button, w.delete_button, w.map_button, w.cond_button, w.else_button, screen.exit_button]:
		assert_true(view.encloses(b.get_global_rect()), b.name + " dentro da tela")
		assert_gte(b.size.y, float(ProgramWidget.COMPACT_BUTTON), b.name + " ≥ 48 pt")
		assert_gte(b.size.x, float(ProgramWidget.COMPACT_BUTTON), b.name + " largo o bastante")
		assert_eq(_blockers(screen, b), [], "nada por cima de " + b.name)
	assert_true(screen.body.get_global_rect().grow(1).encloses(w.grid.get_global_rect()), "grade 8×6 inteira à vista")
	assert_lte(screen.body.get_v_scroll_bar().max_value, screen.body.size.y + 1.0, "a tela não precisa rolar")
	assert_true(view.encloses(w._scroll.get_global_rect()), "a lista do programa cabe")
	assert_gte(w._scroll.size.y, 2.0 * ChallengeWidget.BUTTON_HEIGHT, "2 linhas do programa à vista")
	# Enunciado de 2 linhas: a tela rola um pouco, mas com a grade inteira à vista
	# no topo e nada por cima dos botões (que ficam fora da rolagem).
	screen.prompt_label.text = ContentDB.get_challenge(COINS_ID)["prompt"]
	await wait_process_frames(3)
	screen.body.scroll_vertical = 0
	await wait_process_frames(1)
	assert_true(screen.body.get_global_rect().grow(1).encloses(w.grid.get_global_rect()), "2 linhas de enunciado: grade à vista no topo")
	for b in w._palette + [w.run_button, w.cond_button]:
		assert_eq(_blockers(screen, b), [], "2 linhas de enunciado: nada por cima de " + b.name)
	screen.prompt_label.text = c["prompt"]
	await wait_process_frames(2)
	# O painel, com 2 partes de variável (4 botões cada), também cabe.
	_choose(w, 1)
	w.open_condition(1)
	await wait_process_frames(3)
	for n in ["Back", "Done", "Comb", "Not_0", "Atom_0", "Not_1", "Atom_1", "Op_1", "Value_1"]:
		var b := _btn(w, n)
		assert_true(screen.body.get_global_rect().grow(1).encloses(b.get_global_rect()), n + " à vista")
		assert_gte(b.size.y, float(ChallengeWidget.BUTTON_HEIGHT), n + " ≥ 48 pt")
	w.close_condition()
	# 2 variáveis: o botão troca qual variável recebe o valor.
	w.program = [{"do": "atribuir", "var": "moedas", "value": 0}]
	w._rebuild()
	await wait_process_frames(2)  # layout das linhas novas antes do toque
	await _click(_btn(w, "Var_0"))
	assert_eq(_texts(w), ["passos ← 0"])
	await _click(_btn(w, "Var_0"))
	assert_eq(_texts(w), ["moedas ← 0"])
	assert_eq(w.status_label.text, "moedas = 0  ·  passos = 0")


# --- correções da auditoria ------------------------------------------------------------------

func _cancel_key() -> void:
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await wait_process_frames(2)
	var up := InputEventAction.new()
	up.action = "ui_cancel"
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await wait_process_frames(1)


func test_voltar_do_android_fecha_so_o_painel() -> void:
	# M8B-01: com o painel aberto, Voltar (tecla e aviso do sistema) não fecha o desafio.
	for order in ["tecla primeiro", "sistema primeiro"]:
		var w := await _open(COINS_ID)
		await _click(_btn(w, "Block_enquanto"))
		await _click(_btn(w, "Done"))
		var before: Dictionary = w.program[0]["cond"].duplicate(true)
		w.open_condition(0)
		await _click(_btn(w, "Not_0"))
		if order == "tecla primeiro":
			await _cancel_key()
			GameInput.handle_back()  # o mesmo Voltar, como aviso do sistema
		else:
			GameInput.handle_back()
			await _cancel_key()
		await wait_process_frames(2)
		assert_true(screen.is_open(), order + ": o desafio continua aberto")
		assert_false(w.is_editing(), order + ": o painel fechou")
		assert_eq(w.program[0]["cond"], before, order + ": e desfez o que mudou")
		assert_eq(_texts(w).size(), 2, order + ": o programa montado continua (enquanto + fim)")
		# Um Voltar novo, depois, já fecha o desafio.
		await get_tree().create_timer(GameInput.BACK_DEBOUNCE_MSEC / 1000.0 + 0.1).timeout
		GameInput.handle_back()
		await wait_process_frames(2)
		assert_false(screen.is_open(), order + ": sem painel, Voltar fecha o desafio")
		await get_tree().create_timer(GameInput.BACK_DEBOUNCE_MSEC / 1000.0 + 0.1).timeout


func test_programa_grande_demais_explica() -> void:
	# M8B-03: passar do limite de blocos ou de níveis dá uma mensagem própria.
	var w := await _open(WHILE_ID)
	var nf := {"not": {"sense": "na_bandeira"}}
	var deep: Array = [{"do": "andar"}]
	for i in ProgramSim.MAX_DEPTH:
		deep = [{"do": "enquanto", "cond": nf, "body": deep}]
	var text := ContentDB.text("prog_too_big") % [ProgramSim.MAX_NODES, ProgramSim.MAX_DEPTH - 1]
	assert_eq(w.wrong_text({"program": deep}), text, "níveis demais")
	var long := []
	for i in ProgramSim.MAX_NODES + 1:
		long.append({"do": "andar"})
	assert_eq(w.wrong_text({"program": long}), text, "blocos demais")
	assert_eq(w.wrong_text({"program": [{"do": "voar"}]}), ContentDB.text("prog_invalid"), "malformado continua genérico")
	# Pela tela: Rodar mostra a mensagem.
	w.program = deep
	w._rebuild()
	w.run()
	await wait_process_frames(2)
	assert_eq(screen.message_label.text, text)
