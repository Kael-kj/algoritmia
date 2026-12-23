extends GutTest
## Módulo 5c: cores do realce. Contraste AA contra todo fundo em que o código
## aparece (lidos do próprio jogo) e a cor nos 4 lugares, com o conteúdo real.

const WORLD := preload("res://scenes/world/world.tscn")
const PREDICT := "py.tutorial.print.001"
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


## Fundo opaco de um StyleBox (o semitransparente é somado ao painel de código).
func _bg(box: StyleBox) -> Color:
	var under := ChallengeWidget.CODE_BG
	if not box is StyleBoxFlat:
		return under
	var c: Color = box.bg_color
	return Color(lerpf(under.r, c.r, c.a), lerpf(under.g, c.g, c.a), lerpf(under.b, c.b, c.a))


## Todos os fundos em que há código colorido, com nome.
func _backgrounds() -> Dictionary:
	var out := {"painel de código": ChallengeWidget.CODE_BG}
	var w := ChallengeWidget.new()
	add_child_autofree(w)
	var b := w.make_button("x")
	add_child_autofree(b)
	for s in ["normal", "hover", "pressed", "disabled"]:
		out["botão " + s] = _bg(b.get_theme_stylebox(s))
	for state in ["selected", "right", "wrong"]:
		ChallengeWidget.mark(b, state)
		for s in ["normal", "hover", "pressed"]:
			out["botão %s %s" % [state, s]] = _bg(b.get_theme_stylebox(s))
	var order := OrderLinesWidget.new()
	add_child_autofree(order)
	for state in ["", "selected", "right"]:
		out["linha do ordenar " + state] = _bg(order._row_box(state))
	return out


func test_contraste_aa_de_toda_cor_contra_todo_fundo() -> void:
	var colors := SyntaxTheme.COLORS.duplicate()
	colors["texto comum"] = SyntaxTheme.DEFAULT
	var bgs := _backgrounds()
	assert_gt(bgs.size(), 10)
	for kind in colors:
		for where in bgs:
			var ratio := SyntaxTheme.contrast(colors[kind], bgs[where])
			assert_gte(ratio, SyntaxTheme.MIN_CONTRAST, "%s sobre %s: %.2f" % [kind, where, ratio])


func test_contraste_conhecido() -> void:
	assert_almost_eq(SyntaxTheme.contrast(Color.WHITE, Color.BLACK), 21.0, 0.01)
	assert_almost_eq(SyntaxTheme.contrast(Color("777777"), Color.WHITE), 4.48, 0.01)


func test_colchete_nunca_vira_marcacao() -> void:
	var bb := SyntaxTheme.to_bbcode(SyntaxTokenizer.tokenize("x = [1, \"[b]\"]  # [i]", "python")["tokens"])
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.text = bb
	add_child_autofree(r)
	assert_eq(r.get_parsed_text(), "x = [1, \"[b]\"]  # [i]", "o texto aparece igual ao código")


func test_linguagem_sem_cor() -> void:
	assert_eq(SyntaxTheme.tokens_for("int x = 1;", "csharp"), [], "C# e Kotlin só nos testes (FUT)")
	assert_false(SyntaxTheme.tokens_for("andar", "logica").is_empty())


# --- os 4 lugares ----------------------------------------------------------------

func _colored(n: Node) -> RichTextLabel:
	return n.get_node_or_null(ChallengeWidget.SYNTAX)


func test_painel_de_codigo_colorido() -> void:
	await _open(PREDICT)
	var r := _colored(screen.code_label)
	assert_not_null(r, "painel com cor")
	assert_eq(r.get_parsed_text(), screen.code_label.text, "mesmo texto")
	assert_string_contains(r.text, "[color=#%s]print" % [SyntaxTheme.color_of("command").to_html(false)])
	assert_eq(screen.code_label.get_theme_color("font_color").a, 0.0, "o texto de baixo fica invisível")
	assert_eq(r.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_painel_cabe_no_mesmo_lugar() -> void:
	await _open(PREDICT)
	await wait_process_frames(2)
	var r := _colored(screen.code_label)
	assert_eq(r.size, screen.code_label.size, "por cima, do mesmo tamanho")
	# As linhas caem nas mesmas posições do rótulo de baixo: o RichTextLabel só põe o
	# espaço entre linhas também depois da última (vazio).
	var gap := screen.code_label.get_theme_constant("line_spacing")
	var lines := screen.code_label.get_line_count()
	assert_eq(r.get_line_count(), lines, "mesmas linhas")
	assert_almost_eq(r.get_content_height(), screen.code_label.get_minimum_size().y + gap, 1.0, "mesmo passo de linha")
	assert_lte(r.get_content_width(), screen.code_label.size.x + 1.0)


func test_lacunas_coloridas_em_volta_da_lacuna() -> void:
	await _open(BLANKS)
	var w := screen.widget as FillBlanksWidget
	var parsed := ""
	var count := 0
	for l in w.find_children("*", "Label", true, false):
		var r := _colored(l)
		if r:
			count += 1
			parsed += r.get_parsed_text()
			assert_eq(r.get_parsed_text(), l.text)
	assert_gt(count, 2, "os pedaços de código têm cor")
	assert_string_contains(parsed, "print(vidas)")


func test_ordenar_colorido() -> void:
	await _open(ORDER)
	var w := screen.widget as OrderLinesWidget
	for r in w.rows:
		assert_not_null(_colored(r.label), "linha com cor: " + r.label.text)
		assert_eq(_colored(r.label).get_parsed_text(), r.label.text)


func test_achar_o_bug_colorido_e_clicavel() -> void:
	await _open(BUG)
	var w := screen.widget as FindBugWidget
	for id in w.line_buttons:
		var b: Button = w.line_buttons[id]
		var r := _colored(b)
		assert_not_null(r, "linha-botão com cor")
		assert_eq(r.get_parsed_text(), b.text)
		assert_eq(r.mouse_filter, Control.MOUSE_FILTER_IGNORE, "o toque chega ao botão")
		assert_eq(b.get_theme_color("font_color").a, 0.0)


func test_marcar_botao_mantem_a_cor_por_cima() -> void:
	await _open(BUG)
	var w := screen.widget as FindBugWidget
	var b: Button = w.line_buttons.values()[0]
	var r := _colored(b)
	var left := r.offset_left
	ChallengeWidget.mark(b, "wrong")
	assert_eq(b.get_theme_color("font_color").a, 0.0, "o texto de baixo continua invisível")
	assert_gt(r.offset_left, left, "a cor anda para depois do ícone ✗")
	ChallengeWidget.mark(b, "")
	assert_eq(r.offset_left, left, "e volta sem o ícone")


func test_opcoes_de_prever_a_saida_sem_cor() -> void:
	await _open(PREDICT)
	for b in screen.widget.find_children("*", "Button", true, false):
		assert_null(_colored(b), "a saída do programa não é código: " + b.text)


## A linha é lida inteira: o pedaço depois de uma lacuna dentro do texto continua
## com a cor de texto (lido sozinho, ` mundo"` pareceria aspas sem fechar).
func test_lacuna_no_meio_do_texto() -> void:
	screen.show_challenge("fx.lacuna", {"type": "fill_blanks", "language": "python", "prompt": "P",
		"explanation": "E", "code": "print(\"Olá [__] mundo\")",
		"tokens": [{"id": "a", "text": "lindo"}, {"id": "b", "text": "feio"}],
		"answer": {"blanks": ["a"]}}, "fill_blanks")
	await wait_process_frames(2)
	var string_color := SyntaxTheme.color_of(SyntaxTokenizer.STRING).to_html(false)
	var after: Label
	for l in screen.widget.find_children("*", "Label", true, false):
		if l.text.begins_with(" mundo"):
			after = l
	assert_not_null(after, "pedaço depois da lacuna")
	assert_string_contains(_colored(after).text, "[color=#%s] mundo\"" % [string_color])
	screen.close()


## M5C-02: o achar o bug desativa as linhas; o texto de baixo não reaparece, e a
## cor fica centralizada na altura do botão, como o texto do botão.
func test_botao_desativado_e_cor_centralizada() -> void:
	await _open(BUG)
	var w := screen.widget as FindBugWidget
	var b: Button = w.line_buttons.values()[0]
	for state in ["", "wrong", "right", "selected"]:
		ChallengeWidget.mark(b, state)
		b.disabled = true
		for c in ["font_color", "font_disabled_color", "font_hover_color", "font_pressed_color",
				"font_focus_color", "font_hover_pressed_color"]:
			assert_eq(b.get_theme_color(c).a, 0.0, "%s invisível (%s, desativado)" % [c, state])
		b.disabled = false
	var r := _colored(b)
	assert_eq(r.vertical_alignment, VERTICAL_ALIGNMENT_CENTER)
	await wait_process_frames(2)
	var mid_text := r.get_global_rect().get_center().y
	assert_almost_eq(mid_text, b.get_global_rect().get_center().y, 1.0, "no meio da altura do botão")
