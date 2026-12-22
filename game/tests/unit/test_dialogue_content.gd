extends GutTest
## Módulo 3: conteúdo de diálogo real. Critério 4: nenhum texto de fala no código.

const DIALOGUE_DIR := "res://content/pt_BR/dialogues/"
const MAPS := ["village", "house"]


func _files() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(DIALOGUE_DIR):
		if f.ends_with(".json"):
			out.append(DIALOGUE_DIR + f)
	return out


func test_arquivos_de_dialogo_validos() -> void:
	assert_gt(_files().size(), 0)
	for path in _files():
		assert_eq(DialogueRunner.load_file(path).error, "", path)


func test_mapas_citam_dialogos_e_sprites_existentes() -> void:
	for id in MAPS:
		var m := MapData.load_file("res://scenes/world/%s/%s.json" % [id, id])
		if m.dialogue_file.is_empty():
			continue
		var r := DialogueRunner.load_file(DIALOGUE_DIR + m.dialogue_file + ".json")
		assert_eq(r.error, "", id)
		for npc in m.npcs:
			assert_true(r.has_dialogue(npc["dialogue"]), "%s: NPC %s → %s" % [id, npc["id"], npc["dialogue"]])
			assert_true(ResourceLoader.exists(CharacterFrames.sheet_path(npc["sprite"])), "sprite " + npc["sprite"])
		for door in m.doors:
			if not door["locked_dialogue"].is_empty():
				assert_true(r.has_dialogue(door["locked_dialogue"]), "%s: porta %s" % [id, door["id"]])
		for sp in r.speakers.values():
			if not sp["sprite"].is_empty():
				assert_true(ResourceLoader.exists(CharacterFrames.sheet_path(sp["sprite"])), "retrato " + sp["sprite"])


func test_nenhuma_fala_no_codigo() -> void:
	var texts := []
	for path in _files():
		var r := DialogueRunner.load_file(path)
		for variants in r.dialogues.values():
			for v in variants:
				for line in v["lines"]:
					texts.append(line["text"])
	assert_gt(texts.size(), 0)
	var sources := _gd_files("res://")
	assert_gt(sources.size(), 5)
	for src in sources:
		var code := FileAccess.get_file_as_string(src)
		for t: String in texts:
			# Basta um trecho: pega cópia parcial da fala.
			assert_false(code.contains(t.substr(0, 24)), "fala no código: %s em %s" % [t.substr(0, 24), src])


func _gd_files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for sub in DirAccess.get_directories_at(dir):
		if sub in ["addons", ".godot", "build"] or sub.begins_with("."):
			continue
		out.append_array(_gd_files(dir.path_join(sub)))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") or f.ends_with(".tscn"):
			out.append(dir.path_join(f))
	return out
