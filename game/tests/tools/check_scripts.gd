extends Node
## Carrega todos os .gd do jogo (fora de addons/) com os autoloads ativos e
## sai com código 1 se algum não compilar. Usado por tools/build-game.ps1 e
## pelo CI: a importação do projeto só compila scripts usados por cenas.
## Uso: godot --headless --path game res://tests/tools/check_scripts.tscn

const SKIP_DIRS := ["res://addons", "res://.godot", "res://build"]


func _ready() -> void:
	var files: Array[String] = []
	_collect("res://", files)
	var failed := 0
	for path in files:
		var script := load(path) as GDScript
		if script == null or not script.can_instantiate():
			printerr("SCRIPT CHECK FAILED: ", path)
			failed += 1
		else:
			print("ok  ", path)
	print("%d scripts, %d com erro" % [files.size(), failed])
	get_tree().quit(1 if failed > 0 else 0)


func _collect(dir_path: String, out: Array[String]) -> void:
	if dir_path.trim_suffix("/") in SKIP_DIRS:
		return
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_collect(dir_path.path_join(sub), out)
	for f in dir.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
