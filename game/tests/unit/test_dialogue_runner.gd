extends GutTest
## Módulo 3: DialogueRunner (escolha por flag, ações, fim, erros claros).

var flags := {}


func _has(f: String) -> bool:
	return flags.get(f, false)


func _data() -> Dictionary:
	return {
		"speakers": {"ana": {"name": "Ana", "sprite": "mentor"}},
		"dialogues": {
			"oi": {"variants": [
				{"if": {"flag": "chave"}, "lines": [{"who": "ana", "text": "Depois"}]},
				{"if": {"not_flag": "visitou"}, "lines": [{"who": "ana", "text": "Primeira"}, {"text": "Narrador"}],
					"actions": [{"set_flag": "chave"}, {"open_door": "casa"}]},
				{"lines": [{"who": "ana", "text": "Padrão"}]},
			]},
		},
	}


func before_each() -> void:
	flags = {}


func _all(r: DialogueRunner) -> Array:
	var out := []
	var line := r.next()
	while not line.is_empty():
		out.append(line["text"])
		line = r.next()
	return out


func test_parse_valido() -> void:
	var r := DialogueRunner.parse(_data())
	assert_eq(r.error, "")
	assert_true(r.has_dialogue("oi"))
	assert_false(r.has_dialogue("tchau"))


func test_escolhe_variante_pela_flag() -> void:
	var r := DialogueRunner.parse(_data())
	assert_true(r.start("oi", _has))
	assert_eq(_all(r), ["Primeira", "Narrador"])
	flags["chave"] = true
	r.start("oi", _has)
	assert_eq(_all(r), ["Depois"], "fala muda depois da flag")


func test_not_flag_e_variante_padrao() -> void:
	var r := DialogueRunner.parse(_data())
	flags["visitou"] = true
	r.start("oi", _has)
	assert_eq(_all(r), ["Padrão"])


func test_dados_da_fala_e_narrador() -> void:
	var r := DialogueRunner.parse(_data())
	r.start("oi", _has)
	var first := r.next()
	assert_eq(first["name"], "Ana")
	assert_eq(first["sprite"], "mentor")
	var second := r.next()
	assert_eq(second["name"], "", "sem 'who' é narrador")
	assert_eq(second["sprite"], "")


func test_acoes_no_fim() -> void:
	var r := DialogueRunner.parse(_data())
	r.start("oi", _has)
	_all(r)
	assert_true(r.is_finished())
	assert_eq(r.actions(), [{"set_flag": "chave"}, {"open_door": "casa"}])
	assert_eq(r.next(), {}, "depois do fim continua vazio")


func test_reiniciar_volta_ao_comeco() -> void:
	var r := DialogueRunner.parse(_data())
	r.start("oi", _has)
	_all(r)
	r.start("oi", _has)
	assert_false(r.is_finished())
	assert_eq(r.next()["text"], "Primeira")


func test_dialogo_inexistente() -> void:
	var r := DialogueRunner.parse(_data())
	assert_false(r.start("tchau", _has))
	assert_string_contains(r.error, "tchau")


func _err(mutate: Callable) -> String:
	var d := _data()
	mutate.call(d)
	return DialogueRunner.parse(d).error


func test_falante_desconhecido() -> void:
	assert_string_contains(_err(func(d): d["dialogues"]["oi"]["variants"][2]["lines"][0]["who"] = "bia"), "falante desconhecido 'bia'")


func test_acao_desconhecida_e_reservada() -> void:
	assert_string_contains(_err(func(d): d["dialogues"]["oi"]["variants"][1]["actions"] = [{"voar": "x"}]), "ação desconhecida 'voar'")
	assert_string_contains(_err(func(d): d["dialogues"]["oi"]["variants"][1]["actions"] = [{"start_challenge": "x"}]), "Módulo 5")


func test_ultima_variante_sem_condicao() -> void:
	assert_string_contains(_err(func(d): d["dialogues"]["oi"]["variants"][2]["if"] = {"flag": "x"}), "última variante")


func test_fala_vazia_ou_longa() -> void:
	assert_string_contains(_err(func(d): d["dialogues"]["oi"]["variants"][2]["lines"][0]["text"] = "  "), "fala vazia")
	assert_string_contains(_err(func(d): d["dialogues"]["oi"]["variants"][2]["lines"][0]["text"] = "a".repeat(DialogueRunner.MAX_TEXT + 1)), "fala vazia")


func test_variante_sem_falas_e_ids_invalidos() -> void:
	assert_string_contains(_err(func(d): d["dialogues"]["oi"]["variants"][2]["lines"] = []), "sem falas")
	assert_string_contains(_err(func(d): d["dialogues"]["../x"] = d["dialogues"]["oi"]), "id de diálogo inválido")
	assert_string_contains(_err(func(d): d["dialogues"]["oi"]["variants"][1]["actions"] = [{"open_door": "../x"}]), "valor inválido")
