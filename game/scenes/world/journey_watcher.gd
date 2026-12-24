class_name JourneyWatcher
extends Node
## Concede as conquistas e libera as entradas do diário (Módulo 10b) quando o
## progresso muda, e mostra os avisos com o herói livre. Ganhar liga a flag
## ach.<id> / journal.<id>; o aviso mostrado liga ach_seen.<id> / journal_seen.<id>.
## As duas vão no save: o aviso ainda não visto volta depois de fechar o app
## (M10B-01), e o já visto nunca se repete.

const ACH_SEEN := "ach_seen."
const JOURNAL_SEEN := "journal_seen."

## O mundo que mostra os avisos (pelo HUD).
var world: World
## Avisos ganhos e ainda não vistos, na ordem do conteúdo.
var pending: Array[String]:
	get:
		return _unseen().map(func(u): return u["text"])
var _dirty := false


func _ready() -> void:
	GameState.flag_changed.connect(_on_flag_changed)
	GameState.level_up.connect(_on_level_up)


func _on_flag_changed(_flag: String, _value: bool) -> void:
	_dirty = true


func _on_level_up(_level: int) -> void:
	_dirty = true


## Confere tudo agora. [param silent]: o progresso veio de um save de antes do
## Módulo 10b, então ganha já marcado como visto (sem fila de avisos antigos).
func check(silent: bool) -> void:
	var s := Achievements.state(GameState.flags(), GameState.level())
	for a in Achievements.newly_earned(ContentDB.achievements(), s):
		GameState.set_flag(Achievements.ach_flag(a["id"]))
		if silent:
			GameState.set_flag(ACH_SEEN + a["id"])
	for e in Achievements.newly_unlocked(ContentDB.journal_entries(), s):
		GameState.set_flag(Achievements.journal_flag(e["id"]))
		if silent:
			GameState.set_flag(JOURNAL_SEEN + e["id"])
	_dirty = false


## Ganhos e não vistos: [{"text", "seen"}].
func _unseen() -> Array:
	var out := []
	for a in ContentDB.achievements():
		if GameState.has_flag(Achievements.ach_flag(a["id"])) and not GameState.has_flag(ACH_SEEN + a["id"]):
			out.append({"text": ContentDB.text("ach_notice") % [a["name"]], "seen": ACH_SEEN + a["id"]})
	for e in ContentDB.journal_entries():
		if GameState.has_flag(Achievements.journal_flag(e["id"])) and not GameState.has_flag(JOURNAL_SEEN + e["id"]):
			out.append({"text": ContentDB.text("journal_notice") % [e["title"]], "seen": JOURNAL_SEEN + e["id"]})
	return out


func _process(_delta: float) -> void:
	if _dirty:
		check(false)
	if world == null or not world.can_show_notice():
		return
	var unseen := _unseen()
	if unseen.is_empty():
		return
	world.hud.show_map_title(unseen[0]["text"])
	GameState.set_flag(unseen[0]["seen"])
	world.save_now()  # visto: não volta depois de fechar o app
