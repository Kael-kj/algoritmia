class_name AchievementsScreen
extends JourneyScreen
## Conquistas (Módulo 10b), locais e sem ranking: as ganhas com a descrição; as
## que faltam com o nome e "?", nunca a forma de conseguir.

var list: VBoxContainer


func _init() -> void:
	super()
	name = "AchievementsScreen"
	title_label.text = ContentDB.text("menu_achievements")
	list = scroll_box()


func refresh() -> void:
	JourneyScreen.clear(list)
	for a in ContentDB.achievements():
		var earned := GameState.has_flag(Achievements.ach_flag(a["id"]))
		var row := VBoxContainer.new()
		row.name = "Ach_" + str(a["id"])
		row.add_theme_constant_override("separation", 0)
		var n := JourneyScreen.label(12, GOLD if earned else DIM)
		n.name = "Name"
		n.text = a["name"]
		row.add_child(n)
		var d := JourneyScreen.label(10, TEXT if earned else DIM)
		d.name = "Description"
		d.text = a["description"] if earned else ContentDB.text("journey_locked")
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size.x = WIDTH - 40
		row.add_child(d)
		list.add_child(row)
