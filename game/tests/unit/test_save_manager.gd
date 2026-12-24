extends GutTest
## Módulo 7: gravação segura, backup, save corrompido e versão mais nova.

const DIR := "user://test_saves/"

var _old_dir: String


func before_each() -> void:
	_old_dir = SaveManager.dir
	SaveManager.dir = DIR
	SaveManager.warning = SaveManager.Warning.NONE
	SaveManager.read_only = false
	_wipe()


func after_each() -> void:
	_wipe()
	SaveManager.dir = _old_dir
	SaveManager.warning = SaveManager.Warning.NONE
	SaveManager.read_only = false


func _wipe() -> void:
	for name in ["save.json", "save.bak", "save.tmp", "save.bad"]:
		if FileAccess.file_exists(DIR + name):
			DirAccess.remove_absolute(DIR + name)


func _data(map := "village", flags := ["house_key"]) -> Dictionary:
	return SaveData.build(map, Vector2i(14, 12), "down", flags, 10)


func _put(name: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(DIR + name, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _text(name: String) -> String:
	return FileAccess.get_file_as_string(DIR + name)


func test_sem_save() -> void:
	assert_false(SaveManager.has_save())
	assert_eq(SaveManager.load_game(), {})
	assert_eq(SaveManager.warning, SaveManager.Warning.NONE, "sem save não é erro")


func test_gravar_e_ler() -> void:
	assert_true(SaveManager.save_game(_data()))
	assert_true(SaveManager.has_save())
	var d := SaveManager.load_game()
	assert_eq(d["map"], "village")
	assert_eq(d["flags"], ["house_key"])
	assert_false(FileAccess.file_exists(DIR + "save.tmp"), "o temporário não sobra")


func test_segunda_gravacao_guarda_backup() -> void:
	SaveManager.save_game(_data("village", ["a"]))
	SaveManager.save_game(_data("house", ["a", "b"]))
	assert_eq(JSON.parse_string(_text("save.json"))["map"], "house")
	assert_eq(JSON.parse_string(_text("save.bak"))["map"], "village", "o anterior vira backup")


func test_corrompido_vira_bad_e_carrega_o_backup() -> void:
	SaveManager.save_game(_data("village"))
	SaveManager.save_game(_data("house"))
	_put("save.json", "{ isto não é json")
	var d := SaveManager.load_game()
	assert_eq(d["map"], "village", "voltou ao backup")
	assert_eq(SaveManager.warning, SaveManager.Warning.DAMAGED_RESTORED)
	assert_true(FileAccess.file_exists(DIR + "save.bad"), "o danificado é guardado, não apagado")
	assert_true(FileAccess.file_exists(DIR + "save.bak"), "o backup continua lá")


func test_campo_invalido_conta_como_corrompido() -> void:
	SaveManager.save_game(_data("village"))
	SaveManager.save_game(_data("house"))
	var bad := _data("house")
	bad["flags"] = ["../hack"]
	_put("save.json", JSON.stringify(bad))
	assert_eq(SaveManager.load_game()["map"], "village")


func test_sem_backup_bom_comeca_do_zero_e_avisa() -> void:
	_put("save.json", "lixo")
	assert_eq(SaveManager.load_game(), {})
	assert_eq(SaveManager.warning, SaveManager.Warning.DAMAGED_LOST)


func test_temporario_de_gravacao_interrompida_e_ignorado() -> void:
	SaveManager.save_game(_data("village"))
	_put("save.tmp", JSON.stringify(_data("house")))  # o jogo fechou antes de trocar
	assert_eq(SaveManager.load_game()["map"], "village", "vale o último que terminou de gravar")
	assert_false(FileAccess.file_exists(DIR + "save.tmp"))


func test_versao_mais_nova_nao_e_apagada_nem_sobrescrita() -> void:
	var future := _data()
	future["schema_version"] = SaveData.SCHEMA_VERSION + 1
	var text := JSON.stringify(future)
	_put("save.json", text)
	assert_eq(SaveManager.load_game(), {})
	assert_eq(SaveManager.warning, SaveManager.Warning.TOO_NEW)
	assert_false(SaveManager.save_game(_data()), "não grava por cima")
	assert_eq(_text("save.json"), text, "o save da versão nova continua intacto")


func test_save_invalido_nao_e_gravado() -> void:
	var bad := _data()
	bad["map"] = "../fora"
	assert_false(SaveManager.save_game(bad))
	assert_push_error("Save recusado")
	assert_false(SaveManager.has_save())


func test_apagar() -> void:
	SaveManager.save_game(_data())
	SaveManager.save_game(_data())
	SaveManager.delete_save()
	assert_false(SaveManager.has_save())



## M7-01 (N1): a releitura do .tmp pega um disco que gravou errado; o save bom fica.
func test_gravacao_conferida_pela_releitura() -> void:
	assert_true(SaveManager.save_game(_data("house")))
	SaveManager.after_temp_write = func(file: String) -> void:
		var w := FileAccess.open(file, FileAccess.WRITE)
		w.store_string("{\"cortado")
		w.close()
	assert_false(SaveManager.save_game(_data("village")), "a releitura viu o erro")
	SaveManager.after_temp_write = Callable()
	assert_eq(SaveManager.warning, SaveManager.Warning.WRITE_FAILED)
	assert_false(FileAccess.file_exists(DIR + "save.tmp"), "o .tmp ruim some")
	assert_eq(SaveManager.load_game()["map"], "house", "o save anterior continua")


## M7-01 (N6): arquivo acima de 64 KB não é lido.
func test_arquivo_grande_demais_e_recusado() -> void:
	var w := FileAccess.open(DIR + "save.json", FileAccess.WRITE)
	w.store_string(" ".repeat(SaveData.MAX_BYTES + 1024) + JSON.stringify(_data()))
	w.close()
	assert_eq(SaveManager.load_game(), {})
	assert_eq(SaveManager.warning, SaveManager.Warning.DAMAGED_LOST)


## M7-08: BOM no começo (Bloco de Notas antigo) não estraga o save.
func test_save_com_bom_e_lido() -> void:
	var w := FileAccess.open(DIR + "save.json", FileAccess.WRITE)
	w.store_string(String.chr(0xFEFF) + JSON.stringify(_data("house")))
	w.close()
	assert_eq(SaveManager.load_game().get("map"), "house")


func test_save_v1_carrega_com_a_experiencia_dos_desafios() -> void:
	# M9-02, de ponta a ponta: arquivo schema 1 com um desafio feito.
	var v1 := _data("village", ["done.lg.tutorial.sequencia.001"])
	v1["schema_version"] = 1
	for k in ["xp", "rest_map", "rest_spawn"]:
		v1.erase(k)
	_put("save.json", JSON.stringify(v1))
	var d := SaveManager.load_game()
	assert_eq(int(d["xp"]), int(ContentDB.get_challenge("lg.tutorial.sequencia.001")["points"]))
