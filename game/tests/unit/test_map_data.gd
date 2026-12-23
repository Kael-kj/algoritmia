extends GutTest
## Módulo 2: leitura e validação de mapas, e checagens nos mapas reais do jogo.

const MAPS := ["village", "house"]


func _valid() -> Dictionary:
	return {
		"id": "t",
		"legend": {".": {"ground": "grass"}, "T": {"ground": "grass", "object": "tree"},
			"D": {"ground": "path", "object": "door"}},
		"rows": ["TTDTT", "T...T", "TTTTT"],
		"spawns": {"start": [2, 1]},
		"doors": [{"cell": [2, 0], "to": "x", "spawn": "y"}],
	}


func test_mapa_valido() -> void:
	var m := MapData.parse(_valid())
	assert_eq(m.error, "")
	assert_eq(m.size, Vector2i(5, 3))
	assert_eq(m.objects[Vector2i(0, 0)], "tree")
	assert_false(m.objects.has(Vector2i(1, 1)))
	assert_eq(m.spawns["start"], Vector2i(2, 1))
	assert_true(m.is_blocked(Vector2i(0, 0)))
	assert_false(m.is_blocked(Vector2i(2, 0)), "porta não bloqueia")
	assert_true(m.is_blocked(Vector2i(-1, 0)), "fora do mapa bloqueia")


func test_linha_com_largura_diferente() -> void:
	var d := _valid()
	d["rows"][1] = "T..T"
	assert_string_contains(MapData.parse(d).error, "linha 1")


func test_caractere_fora_da_legenda() -> void:
	var d := _valid()
	d["rows"][1] = "T.?.T"
	assert_string_contains(MapData.parse(d).error, "'?'")


func test_tile_desconhecido() -> void:
	var d := _valid()
	d["legend"]["."] = {"ground": "lava"}
	assert_string_contains(MapData.parse(d).error, "lava")


func test_spawn_em_celula_solida() -> void:
	var d := _valid()
	d["spawns"] = {"start": [0, 0]}
	assert_string_contains(MapData.parse(d).error, "sólida")


func test_porta_sem_destino() -> void:
	var d := _valid()
	d["doors"] = [{"cell": [2, 0], "to": ""}]
	assert_string_contains(MapData.parse(d).error, "porta")


func test_centro_da_celula() -> void:
	assert_eq(MapData.cell_center(Vector2i(2, 3)), Vector2(40, 56))


# --- Mapas reais ---------------------------------------------------------

func _load(id: String) -> MapData:
	return MapData.load_file("res://scenes/world/%s/%s.json" % [id, id])


func test_mapas_reais_sao_validos() -> void:
	for id in MAPS:
		assert_eq(_load(id).error, "", "mapa " + id)


func test_perimetro_fechado_exceto_portas() -> void:
	# Critério 1 do Módulo 2: não dá para sair pelas bordas.
	for id in MAPS:
		var m := _load(id)
		var door_cells := m.doors.map(func(d): return d["cell"])
		for x in m.size.x:
			for y in m.size.y:
				var border := x == 0 or y == 0 or x == m.size.x - 1 or y == m.size.y - 1
				var cell := Vector2i(x, y)
				if border and not door_cells.has(cell):
					assert_true(m.is_blocked(cell), "%s: borda aberta em %s" % [id, cell])


func test_portas_levam_a_spawns_existentes() -> void:
	# Critério 2: ida e volta pela porta. Toda porta aponta para um spawn real,
	# e o spawn de volta fica ao lado da porta de onde o jogador saiu.
	for id in MAPS:
		for door in _load(id).doors:
			var target := _load(door["to"])
			assert_eq(target.error, "", "destino %s" % door["to"])
			assert_true(target.spawns.has(door["spawn"]), "%s → %s:%s" % [id, door["to"], door["spawn"]])
			var back := false
			for d2 in target.doors:
				if d2["to"] == id:
					var spawn_back: Vector2i = _load(id).spawns[d2["spawn"]]
					back = back or spawn_back.distance_to(door["cell"]) <= 1.0
			assert_true(back, "%s: voltar pela porta %s deve chegar ao lado dela" % [id, door["cell"]])


func test_todas_as_portas_sao_alcancaveis_a_pe() -> void:
	for id in MAPS:
		var m := _load(id)
		for spawn_name in m.spawns:
			var seen := _flood(m, m.spawns[spawn_name])
			for door in m.doors:
				assert_true(seen.has(door["cell"]), "%s: porta %s inalcançável de '%s'" % [id, door["cell"], spawn_name])


func _flood(m: MapData, start: Vector2i) -> Dictionary:
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + step
			if m.contains(n) and not seen.has(n) and not m.is_blocked(n):
				seen[n] = true
				queue.append(n)
	return seen


func test_id_de_destino_invalido() -> void:
	var d := _valid()
	d["doors"] = [{"cell": [2, 0], "to": "../segredo", "spawn": "y"}]
	assert_string_contains(MapData.parse(d).error, "destino inválido")


func test_id_do_mapa_invalido() -> void:
	var d := _valid()
	d["id"] = "Vila Nova"
	assert_string_contains(MapData.parse(d).error, "id de mapa inválido")


func test_porta_que_nao_e_objeto() -> void:
	var d := _valid()
	d["doors"] = ["porta"]
	assert_string_contains(MapData.parse(d).error, "objeto")
	d["doors"] = {"cell": [2, 0]}
	assert_string_contains(MapData.parse(d).error, "lista")


func test_mapa_grande_demais() -> void:
	var d := _valid()
	var rows := []
	for i in MapData.MAX_SIDE + 1:
		rows.append(".")
	d["rows"] = rows
	assert_string_contains(MapData.parse(d).error, "linhas")


func test_porta_em_cima_de_spawn() -> void:
	var d := _valid()
	d["spawns"] = {"start": [2, 0]}
	assert_string_contains(MapData.parse(d).error, "em cima de um spawn")


# --- Módulo 3: NPCs, portas trancadas ------------------------------------

func _with_npc() -> Dictionary:
	var d := _valid()
	d["rows"] = ["TTDTTTT", "T.....T", "T.....T", "TTTTTTT"]
	d["spawns"] = {"start": [5, 2]}
	d["dialogues"] = "teste"
	d["npcs"] = [{"id": "ana", "sprite": "mentor", "cell": [3, 2], "facing": "left", "dialogue": "oi"}]
	return d


func test_npc_valido_e_solido() -> void:
	var m := MapData.parse(_with_npc())
	assert_eq(m.error, "")
	assert_eq(m.npcs[0]["cell"], Vector2i(3, 2))
	assert_true(m.is_blocked(Vector2i(3, 2)), "NPC bloqueia")


func test_npc_invalido() -> void:
	var cases := {
		"célula sólida": func(d): d["npcs"][0]["cell"] = [0, 0],
		"spawn ou porta": func(d): d["npcs"][0]["cell"] = [5, 2],
		"colado numa porta": func(d): d["npcs"][0]["cell"] = [2, 1],
		"direção inválida": func(d): d["npcs"][0]["facing"] = "norte",
		"exige 'dialogues'": func(d): d.erase("dialogues"),
		"repetido": func(d): d["npcs"].append(d["npcs"][0].duplicate()),
		"precisa de 'sprite'": func(d): d["npcs"][0]["sprite"] = "../x",
	}
	for expected in cases:
		var d := _with_npc()
		cases[expected].call(d)
		assert_string_contains(MapData.parse(d).error, expected)


func test_porta_trancada() -> void:
	var d := _with_npc()
	d["doors"][0]["id"] = "casa"
	d["doors"][0]["locked"] = {"dialogue": "trancada"}
	var m := MapData.parse(d)
	assert_eq(m.error, "")
	assert_eq(m.doors[0]["locked_dialogue"], "trancada")
	d["doors"][0].erase("id")
	assert_string_contains(MapData.parse(d).error, "precisa de 'id'")


# --- Módulo 5a: objetos que se examinam (props) -------------------------

func _with_prop() -> Dictionary:
	var d := _with_npc()
	d["props"] = [{"id": "pedra", "sprite": "seal_stone", "cell": [4, 1], "dialogue": "pedra"}]
	return d


func test_prop_valido_e_solido() -> void:
	var m := MapData.parse(_with_prop())
	assert_eq(m.error, "")
	assert_eq(m.props[0], {"id": "pedra", "sprite": "seal_stone", "cell": Vector2i(4, 1), "dialogue": "pedra"})
	assert_true(m.is_blocked(Vector2i(4, 1)), "objeto bloqueia")


func test_prop_invalido() -> void:
	var cases := {
		"célula sólida": func(d): d["props"][0]["cell"] = [0, 0],
		"spawn ou porta": func(d): d["props"][0]["cell"] = [5, 2],
		"colado numa porta": func(d): d["props"][0]["cell"] = [2, 1],
		"sprite desconhecido": func(d): d["props"][0]["sprite"] = "estatua",
		"repetido": func(d): d["props"][0]["id"] = "ana",
		"precisa de 'dialogue'": func(d): d["props"][0].erase("dialogue"),
		"'props' deve ser uma lista": func(d): d["props"] = {"x": 1},
		"fora do mapa": func(d): d["props"][0]["cell"] = [3, 2],
	}
	for expected in cases:
		var d := _with_prop()
		cases[expected].call(d)
		assert_string_contains(MapData.parse(d).error, expected)
