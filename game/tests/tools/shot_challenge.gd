extends Node
## Capturas da tela de desafio para conferência visual (fora do jogo exportado).
## Uso (com janela, não headless):
##   godot --path game res://tests/tools/shot_challenge.tscn -- <pasta> [largura altura]
## Gera, para cada desafio do tutorial, <pasta>/<id>_1_aberto.png,
## _2_erro_dica.png e _3_acerto.png (achar o bug: também _2b_conserto.png), e
## limite_<tipo>.png com o conteúdo no tamanho máximo aceito pelo linter.

const WORLD := preload("res://scenes/world/world.tscn")
const IDS := ["lg.tutorial.sequencia.001", "py.tutorial.print.001", "py.tutorial.variavel.001",
	"lg.tutorial.ordem.001", "py.tutorial.bug.001", "lg.tutorial.caminho.001", "lg.tutorial.chaves.001",
	"lg.tutorial.desvio.001", "lg.tutorial.ate_chegar.001", "lg.tutorial.moedas.001",
	"lg.tutorial.contornar.001", "lg.tutorial.fila.001", "lg.tutorial.fila_arvores.001"]

var screen: ChallengeScreen
var out := ""


func _ready() -> void:
	SaveSandbox.enter()  # o mundo salva sozinho (M7-05)
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else OS.get_user_data_dir()
	if args.size() >= 3:
		DisplayServer.window_set_size(Vector2i(int(args[1]), int(args[2])))
	var world = WORLD.instantiate()
	add_child(world)
	await EventBus.map_loaded
	EventBus.door_entered.emit("house", "entry")
	await EventBus.map_loaded
	screen = world.challenge_screen
	for id in IDS:
		var c := ContentDB.get_challenge(id)
		# Ordenar: embaralhado (sem embaralhar, já estaria na ordem certa).
		screen.shuffle = c["type"] == "order_lines"
		world.open_challenge(id)
		await _frames(3)
		_shot(id, "1_aberto")
		_answer_wrong(c)
		screen.show_hint()
		await _frames(3)
		_shot(id, "2_erro_dica")
		if c["type"] == "build_program":  # Módulo 8a: a animação no meio
			var w: ProgramWidget = screen.widget
			w.program = c["solution"].duplicate(true)
			w._rebuild()
			for i in w.lines.size():  # Módulo 8b: o painel de condição
				if w.lines[i]["kind"] == "block" and w.lines[i]["block"]["do"] in ["se", "enquanto"]:
					w.open_condition(i)
					await _frames(3)
					_shot(id, "2c_condicao")
					w.close_condition()
					await _frames(2)
					break
			_shot(id, "2b_programa")
			w.run()
			await get_tree().create_timer(0.9).timeout
			_shot(id, "2a_rodando")
			if w.grid.is_playing() and not w.item_name.is_empty():  # 8c: a fila recebendo
				await get_tree().create_timer(3.0).timeout
				_shot(id, "2d_entregando")
			w.grid.skip()
			await _frames(3)
			_shot(id, "3_acerto")
			screen.close()
			await _frames(3)
			continue
		if c["type"] == "find_bug":
			screen.on_step({"line": c["answer"]["line"]})
			await _frames(3)
			_shot(id, "2b_conserto")
		_answer_right(c)
		await _frames(3)
		_shot(id, "3_acerto")
		screen.close()
		await _frames(3)
	screen.shuffle = false
	for c in _limits():
		screen.show_challenge("fx.limite", c, ChallengeService.SUPPORTED[c["type"]])
		await _frames(3)
		_shot("limite", c["type"])
		screen.close()
		await _frames(2)
	get_tree().quit()


func _answer_wrong(c: Dictionary) -> void:
	var w := screen.widget
	match c["type"]:
		"multiple_choice", "predict_output":
			for o in ChoiceValidator.option_ids(c):
				if o != c["answer"]["option"]:
					screen.choose({"option": o})
					return
		"fill_blanks":
			var right: Array = c["answer"]["blanks"]
			for t in FillBlanksValidator.token_ids(c):
				if t != right[0]:
					w.place(t)
					break
			for i in range(1, right.size()):
				w.place(right[i])
			screen.check()
		"order_lines":
			screen.check()
		"build_program":
			var p := []
			for i in 8:
				p.append({"do": "andar"} if i % 2 == 0 or not "pegar" in c["blocks"] else {"do": "pegar"})
			w.program = p
			w._rebuild()
			w.run()
			w.run()
		"find_bug":
			for l in FindBugValidator.line_ids(c):
				if l != c["answer"]["line"]:
					screen.on_step({"line": l}) if FindBugValidator.has_fixes(c) else screen.choose({"line": l})
					return


func _answer_right(c: Dictionary) -> void:
	var w := screen.widget
	match c["type"]:
		"fill_blanks":
			var blanks: Array = c["answer"]["blanks"]
			for i in blanks.size():
				w.select(i)
				w.place(blanks[i])
			screen.check()
		"order_lines":
			var want: Array = c["answer"]["order"]
			for i in want.size():
				var from: int = w.order.find(want[i])
				if from != i:
					w.move(from, i)
			screen.check()
		_:
			var a: Dictionary = c["answer"].duplicate()
			a.erase("alternatives")
			screen.choose(a)


## Desafios sintéticos com cada texto no limite do linter.
func _limits() -> Array:
	var line := "x".repeat(ContentLinter.MAX_CODE_LINE)
	var lines := []
	for i in ContentLinter.MAX_CODE_LINES:
		lines.append({"id": "l%d" % [i], "text": line})
	var tokens := []
	for i in 12:
		tokens.append({"id": "t%d" % [i], "text": "t".repeat(ContentLinter.MAX_OPTION / 8)})
	var fixes := []
	for id in ["a", "b", "c", "d"]:
		fixes.append({"id": id, "text": id.repeat(ContentLinter.MAX_OPTION)})
	var code_lines := []
	for i in ContentLinter.MAX_CODE_LINES:
		code_lines.append("x".repeat(ContentLinter.MAX_CODE_LINE - 8) + " " + ContentLinter.BLANK)
	var base := {"prompt": "P".repeat(ContentLinter.MAX_PROMPT), "explanation": "E", "hints": ["H"]}
	return [
		base.merged({"type": "fill_blanks", "code": "\n".join(PackedStringArray(code_lines)),
			"tokens": tokens, "answer": {"blanks": ["t0"]}}),
		base.merged({"type": "order_lines", "lines": lines, "answer": {"order": []}}),
		base.merged({"type": "find_bug", "lines": lines, "fixes": fixes, "answer": {"line": "l0", "fix": "a"}}),
	]


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(id: String, step: String) -> void:
	var path := out.path_join("%s_%s.png" % [id, step])
	get_viewport().get_texture().get_image().save_png(path)
	print("captura: ", path)
