extends GutTest
## Módulo 10a: formato e regras dos eventos de história (EventData), contra o
## mapa real da Rota 1 e os diálogos dela.

var maps := {}
var runners := {}


func before_all() -> void:
	maps["route_1"] = MapData.load_file("res://scenes/world/route_1/route_1.json")
	runners["route_1"] = DialogueRunner.load_file("res://content/pt_BR/dialogues/route_1.json")
	assert_eq(maps["route_1"].error, "")
	assert_eq(runners["route_1"].error, "")


func _ok() -> Dictionary:
	return {"id": "cena", "map": "route_1", "trigger": {"enter": true},
		"steps": [{"turn": "hero", "to": "right"},
			{"move": "gabriel", "path": ["down", "down", "left"]},
			{"say": "gabriel_rota"}, {"wait": 0.5}, {"set_flag": "x"},
			{"clear_flag": "x"}, {"open_door": "y"}, {"duel": "caio"}]}


func _errors(ev: Dictionary) -> Array:
	return EventData.parse({"events": [ev]}, maps, runners)["errors"]


func test_o_caso_bom_passa_e_fica_no_mapa() -> void:
	var r := EventData.parse({"events": [_ok()]}, maps, runners)
	assert_eq(r["errors"], [])
	assert_eq(r["events"]["route_1"].size(), 1)
	var ev: Dictionary = r["events"]["route_1"][0]
	assert_eq(ev["repeat"], false)
	assert_eq(ev["if"], {})


func test_o_conteudo_real_passa() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://content/pt_BR/events.json"))
	assert_eq(EventData.parse(data, maps, runners)["errors"], [])


func test_cada_regra_reprova() -> void:
	var cases := {
		"campo estranho": func(e): e["quando"] = 1,
		"id inválido": func(e): e["id"] = "Cena 1",
		"mapa inexistente": func(e): e["map"] = "rota_9",
		"sem gatilho": func(e): e["trigger"] = {},
		"gatilho desconhecido": func(e): e["trigger"] = {"flag": "x"},
		"enter falso": func(e): e["trigger"] = {"enter": false},
		"step fora do mapa": func(e): e["trigger"] = {"step": [40, 2]},
		"step numa árvore": func(e): e["trigger"] = {"step": [0, 0]},
		"step mal escrito": func(e): e["trigger"] = {"step": "3,4"},
		"condição desconhecida": func(e): e["if"] = {"quando": "x"},
		"condição com valor inválido": func(e): e["if"] = {"flag": "Com Espaço"},
		"repeat não booleano": func(e): e["repeat"] = "sim",
		"sem passos": func(e): e["steps"] = [],
		"passos demais": func(e): e["steps"] = range(EventData.MAX_STEPS + 1).map(func(_i): return {"wait": 0.1}),
		"passo desconhecido": func(e): e["steps"] = [{"voar": "hero"}],
		"passo com duas coisas": func(e): e["steps"] = [{"say": "gabriel_rota", "wait": 1}],
		"campo estranho no passo": func(e): e["steps"] = [{"say": "gabriel_rota", "to": "up"}],
		"diálogo inexistente": func(e): e["steps"] = [{"say": "nada"}],
		"NPC inexistente no move": func(e): e["steps"] = [{"move": "ninguem", "path": ["up"]}],
		"caminho vazio": func(e): e["steps"] = [{"move": "gabriel", "path": []}],
		"caminho longo": func(e): e["steps"] = [{"move": "gabriel", "path": range(EventData.MAX_PATH + 1).map(func(_i): return "up")}],
		"direção inválida": func(e): e["steps"] = [{"move": "gabriel", "path": ["norte"]}],
		"caminho atravessa árvore": func(e): e["steps"] = [{"move": "gabriel", "path": ["up", "up", "up", "up"]}],
		"caminho sai do mapa": func(e): e["steps"] = [{"move": "caio", "path": ["up", "up", "up"]}],
		"NPC inexistente no turn": func(e): e["steps"] = [{"turn": "ninguem", "to": "up"}],
		"turn sem direção": func(e): e["steps"] = [{"turn": "hero", "to": "norte"}],
		"wait curto": func(e): e["steps"] = [{"wait": 0.05}],
		"wait longo": func(e): e["steps"] = [{"wait": 3.5}],
		"wait texto": func(e): e["steps"] = [{"wait": "1"}],
		"duelo de NPC sem duelo": func(e): e["steps"] = [{"duel": "gabriel"}],
		"duelo de NPC inexistente": func(e): e["steps"] = [{"duel": "ninguem"}],
		"ação com valor inválido": func(e): e["steps"] = [{"set_flag": "Com Espaço"}],
		"abrir desafio não é passo": func(e): e["steps"] = [{"start_challenge": "lg.tutorial.sequencia.001"}],
	}
	for k in cases:
		var e := _ok()
		cases[k].call(e)
		assert_eq(_errors(e).size(), 1, k)
	# Id repetido.
	assert_eq(EventData.parse({"events": [_ok(), _ok()]}, maps, runners)["errors"].size(), 1, "id repetido")
	# Raiz.
	assert_eq(EventData.parse({"eventos": []})["errors"].size(), 1, "sem 'events'")
	assert_eq(EventData.parse({"events": [], "x": 1})["errors"].size(), 1, "campo estranho na raiz")


func test_caminho_segue_a_posicao_do_npc() -> void:
	# Depois de descer 2, o Gabriel está no caminho (6, 6): pode andar para a esquerda.
	var e := _ok()
	e["steps"] = [{"move": "gabriel", "path": ["down", "down"]}, {"move": "gabriel", "path": ["left", "left", "left", "left"]}]
	assert_eq(_errors(e), [])
	# Sem descer antes, o mesmo "left" ×5 de (6, 4) bate na borda de árvores.
	e["steps"] = [{"move": "gabriel", "path": ["left", "left", "left", "left", "left", "left"]}]
	assert_eq(_errors(e).size(), 1)


func test_dialogo_que_abre_desafio_nao_vale_na_cena() -> void:
	var r := DialogueRunner.parse({"dialogues": {"pedra": {"variants": [{"lines": [{"text": "x"}],
		"actions": [{"start_challenge": "lg.tutorial.sequencia.001"}]}]}}})
	var e := _ok()
	e["steps"] = [{"say": "pedra"}]
	assert_eq(EventData.parse({"events": [e]}, maps, {"route_1": r})["errors"].size(), 1)


func test_so_formato_sem_mapas() -> void:
	# O jogo carrega sem os mapas: confere o formato, não as referências.
	var e := _ok()
	e["map"] = "outro"
	e["steps"] = [{"say": "qualquer"}, {"move": "alguem", "path": ["up"]}]
	assert_eq(EventData.parse({"events": [e]})["errors"], [])


func test_roda_uma_vez_e_condicoes() -> void:
	var flags := {}
	var has := func(f: String) -> bool: return flags.has(f)
	var ev := EventData._normalize(_ok())
	assert_true(EventData.should_run(ev, has))
	flags[EventData.done_flag("cena")] = true
	assert_false(EventData.should_run(ev, has), "já rodou")
	ev["repeat"] = true
	assert_true(EventData.should_run(ev, has), "repeat roda de novo")
	ev["if"] = {"won": "caio_rota_1"}
	assert_false(EventData.should_run(ev, has))
	flags[DuelData.won_flag("caio_rota_1")] = true
	assert_true(EventData.should_run(ev, has))
	ev["if"] = {"not_won": "caio_rota_1", "flag": "x"}
	assert_false(EventData.should_run(ev, has))
	ev["if"] = {"done": "lg.tutorial.sequencia.001"}
	assert_false(EventData.should_run(ev, has))
	flags["done.lg.tutorial.sequencia.001"] = true
	assert_true(EventData.should_run(ev, has))


func test_npc_com_condicao_no_mapa() -> void:
	var m: MapData = maps["route_1"]
	var g = m.npcs.filter(func(n): return n["id"] == "gabriel")[0]
	assert_eq(g["if"], {"not_flag": "rota_1_conselho"})
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://scenes/world/route_1/route_1.json"))
	d["npcs"][0]["if"] = {"quando": "x"}
	assert_ne(MapData.parse(d).error, "", "condição inválida no NPC")
	d["npcs"][0]["if"] = "x"
	assert_ne(MapData.parse(d).error, "", "'if' não é objeto")


func test_onde_o_npc_pode_parar() -> void:
	# M10A-02: nunca numa porta, num ponto de chegada nem no tile de uma cena.
	var cena_tile := {"id": "tile", "map": "route_1", "trigger": {"step": [10, 6]}, "steps": [{"wait": 0.1}]}
	var cases := {
		"termina na porta": ["down", "down", "left", "left", "left", "left", "left", "left"],
		"termina no ponto de chegada": ["down", "down", "left", "left", "left", "left", "left"],
		"termina no tile da cena": ["down", "down", "right", "right", "right", "right"],
	}
	for k in cases:
		var e := _ok()
		e["steps"] = [{"move": "gabriel", "path": cases[k]}]
		assert_eq(EventData.parse({"events": [e, cena_tile]}, maps, runners)["errors"].size(), 1, k)
	# Passar pela porta e seguir é proibido pelo terreno? Não: só o fim conta.
	var e := _ok()
	e["steps"] = [{"move": "gabriel", "path": ["down", "down", "left", "left", "left"]}]
	assert_eq(EventData.parse({"events": [e, cena_tile]}, maps, runners)["errors"], [], "para em (3, 6): pode")


func test_caminho_nao_atravessa_objeto_examinavel() -> void:
	# M10A-03: a placa da Rota 1 fica em (22, 6).
	var e := _ok()
	e["steps"] = [{"move": "caio", "path": ["down", "down", "down", "right", "right", "right", "right", "right", "right", "right", "right"]}]
	assert_eq(_errors(e).size(), 1, "pela estrada até a placa")
	e["steps"] = [{"move": "caio", "path": ["down", "down", "down", "right", "right", "right", "right", "right", "right", "right"]}]
	assert_eq(_errors(e), [], "parando antes da placa: pode")


func test_condicao_de_duelo_existe() -> void:
	# M10A-04: com a lista de duelos, "won"/"not_won" precisam citar um que existe.
	var e := _ok()
	e["if"] = {"won": "caio_rota_1"}
	assert_eq(EventData.parse({"events": [e]}, maps, runners, ["caio_rota_1"])["errors"], [])
	e["if"] = {"not_won": "caio_rota_9"}
	assert_eq(EventData.parse({"events": [e]}, maps, runners, ["caio_rota_1"])["errors"].size(), 1)
