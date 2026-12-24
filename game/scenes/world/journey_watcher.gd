class_name JourneyWatcher
extends Node
## Concede as conquistas e libera as entradas do diário (Módulo 10b) quando o
## progresso muda, e guarda os avisos para o mundo mostrar com o herói livre.
## Ganhar liga a flag ach.<id> / journal.<id>: o aviso sai uma vez só.

## O mundo que mostra os avisos (pelo HUD).
var world: World
## Avisos esperando o herói ficar livre (sem diálogo, desafio, duelo, cena ou menu).
var pending: Array[String] = []
var _dirty := false


func _ready() -> void:
	GameState.flag_changed.connect(_on_flag_changed)
	GameState.level_up.connect(_on_level_up)


func _on_flag_changed(_flag: String, _value: bool) -> void:
	_dirty = true


func _on_level_up(_level: int) -> void:
	_dirty = true


## Confere tudo agora. [param silent]: o progresso veio do save (já estava lá
## antes desta versão), então ganha sem aviso.
func check(silent: bool) -> void:
	var s := Achievements.state(GameState.flags(), GameState.level())
	for a in Achievements.newly_earned(ContentDB.achievements(), s):
		GameState.set_flag(Achievements.ach_flag(a["id"]))
		if not silent:
			pending.append(ContentDB.text("ach_notice") % [a["name"]])
	for e in Achievements.newly_unlocked(ContentDB.journal_entries(), s):
		GameState.set_flag(Achievements.journal_flag(e["id"]))
		if not silent:
			pending.append(ContentDB.text("journal_notice") % [e["title"]])
	_dirty = false


func _process(_delta: float) -> void:
	if _dirty:
		check(false)
	if not pending.is_empty() and world != null and world.can_show_notice():
		world.hud.show_map_title(pending.pop_front())
