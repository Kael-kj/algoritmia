extends Node
## Save local (Módulo 7): um único espaço, em JSON, só no aparelho (ADR-018).
## No navegador o Godot guarda user:// no armazenamento do site (IndexedDB).
##
## Gravação segura: grava save.tmp, relê e confere, guarda o save anterior como
## save.bak e só então troca o save.tmp por save.json. Save corrompido vira
## save.bad e o backup é carregado; sem backup, o jogo começa do zero. Um save
## de versão mais nova que o jogo nunca é apagado nem sobrescrito.

enum Warning { NONE, DAMAGED_RESTORED, DAMAGED_LOST, TOO_NEW, WRITE_FAILED }

const MAIN := "save.json"
const BACKUP := "save.bak"
const TEMP := "save.tmp"
const BAD := "save.bad"

## Pasta do save (os testes usam uma pasta própria).
var dir := "user://"
## Aviso para mostrar ao jogador (a tela de título lê e limpa).
var warning: Warning = Warning.NONE
## Save de versão mais nova encontrado: nada é gravado nesta sessão.
var read_only := false
## Só para testes: chamado com o caminho do .tmp logo depois de gravá-lo (simula
## um disco que grava errado, para provar que a releitura pega).
var after_temp_write: Callable


func path(name: String) -> String:
	return dir.path_join(name)


func has_save() -> bool:
	return FileAccess.file_exists(path(MAIN)) or FileAccess.file_exists(path(BACKUP))


## Lê o save (migrado e validado). Devolve {} se não há save utilizável; nesse
## caso [member warning] diz o motivo.
func load_game() -> Dictionary:
	_clear_temp()
	var main := _read(path(MAIN))
	if main["result"] == SaveMigrator.Result.OK:
		return main["data"]
	if main["result"] == SaveMigrator.Result.TOO_NEW:
		warning = Warning.TOO_NEW
		read_only = true
		return {}
	var main_exists := FileAccess.file_exists(path(MAIN))
	if main_exists:
		_log("save danificado: %s" % main["reason"])
		_move(MAIN, BAD)
	var backup := _read(path(BACKUP))
	if backup["result"] == SaveMigrator.Result.OK:
		if main_exists:
			warning = Warning.DAMAGED_RESTORED
		return backup["data"]
	if backup["result"] == SaveMigrator.Result.TOO_NEW:
		warning = Warning.TOO_NEW
		read_only = true
		return {}
	if main_exists or FileAccess.file_exists(path(BACKUP)):
		warning = Warning.DAMAGED_LOST
	return {}


## Grava [param data] com segurança. Devolve se gravou.
func save_game(data: Dictionary) -> bool:
	if read_only:
		return false
	var why := SaveData.validate(data)
	if not why.is_empty():
		push_error("Save recusado: " + why)
		return false
	var text := JSON.stringify(data, "", false)
	if text.to_utf8_buffer().size() > SaveData.MAX_BYTES:
		push_error("Save recusado: maior que %d bytes" % SaveData.MAX_BYTES)
		return false
	DirAccess.make_dir_recursive_absolute(dir)
	var wrote := _write(path(TEMP), text)
	if wrote and after_temp_write.is_valid():
		after_temp_write.call(path(TEMP))
	if not wrote or _read_text(path(TEMP)) != text:
		warning = Warning.WRITE_FAILED
		_clear_temp()
		return false
	if FileAccess.file_exists(path(MAIN)):
		_move(MAIN, BACKUP)
	if DirAccess.rename_absolute(path(TEMP), path(MAIN)) != OK:
		warning = Warning.WRITE_FAILED
		return false
	return true


## Apaga o save e o backup. Só os testes usam: o Novo jogo não apaga (a 1ª
## gravação dele substitui o save antigo).
func delete_save() -> void:
	for name in [MAIN, BACKUP, TEMP]:
		if FileAccess.file_exists(path(name)):
			DirAccess.remove_absolute(path(name))
	read_only = false


func _read(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {"result": SaveMigrator.Result.INVALID, "reason": "não existe", "data": {}}
	var text := _read_text(file)
	if text.to_utf8_buffer().size() > SaveData.MAX_BYTES:
		return {"result": SaveMigrator.Result.INVALID, "reason": "grande demais", "data": {}}
	# JSON.new().parse não registra erro do motor para texto inválido.
	var json := JSON.new()
	var parsed: Variant = json.data if json.parse(text) == OK else null
	var r := SaveMigrator.migrate(parsed, _points)
	if r["result"] != SaveMigrator.Result.OK:
		return {"result": r["result"], "reason": "JSON inválido ou versão sem migração", "data": {}}  # texto técnico
	var why := SaveData.validate(r["data"])
	if not why.is_empty():
		return {"result": SaveMigrator.Result.INVALID, "reason": why, "data": {}}
	return {"result": SaveMigrator.Result.OK, "reason": "", "data": r["data"]}


func _read_text(file: String) -> String:
	var f := FileAccess.open(file, FileAccess.READ)
	if f == null:
		return ""
	# Sem o BOM que alguns editores de texto põem no começo (M7-08).
	return f.get_as_text().trim_prefix(String.chr(0xFEFF))


func _write(file: String, text: String) -> bool:
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return true


## Renomeia dentro da pasta do save, trocando o destino se ele existir.
func _move(from: String, to: String) -> void:
	if FileAccess.file_exists(path(to)):
		DirAccess.remove_absolute(path(to))
	DirAccess.rename_absolute(path(from), path(to))


## Um save.tmp que sobrou de uma gravação interrompida nunca vale: o save.json
## (ou o backup) é o último que terminou de gravar.
func _clear_temp() -> void:
	if FileAccess.file_exists(path(TEMP)):
		DirAccess.remove_absolute(path(TEMP))


func _log(message: String) -> void:
	if OS.is_debug_build():
		print("[save] " + message)


## Pontos de um desafio (para a migração recalcular a experiência, M9-02).
static func _points(id: String) -> int:
	return int(ContentDB.get_challenge(id).get("points", 0)) if ContentDB.has_challenge(id) else 0
