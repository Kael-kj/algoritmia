extends Node
## Roda o ContentLinter sobre todo o conteúdo real do jogo (manifesto, regiões,
## diálogos, mapas e scripts .gd) e sai com código 1 se houver erro.
## Usado por tools/build-game.ps1 e pelo CI (tools/ci-lint-content.sh).
## Uso: godot --headless --path game res://tests/tools/lint_content.tscn


func _ready() -> void:
	var bundle := ContentLinter.load_project()
	var errors := ContentLinter.new().lint_bundle(bundle)
	for e in errors:
		printerr("CONTENT LINT FAILED: ", ContentLinter.format(e))
	print("conteúdo: %d região(ões), %d arquivo(s) de diálogo, %d mapa(s), %d script(s); %d erro(s)" % [
		bundle["regions"].size(), bundle["dialogues"].size(), bundle["maps"].size(),
		bundle["sources"].size(), errors.size()])
	get_tree().quit(1 if not errors.is_empty() else 0)
