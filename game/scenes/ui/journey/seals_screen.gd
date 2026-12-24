class_name SealsScreen
extends JourneyScreen
## Os 8 Selos (Módulo 10b): o ganho aparece colorido, com nome e conceito; o que
## falta aparece apagado, com "?". Os Selos são as flags seal.<n> (Módulo 9).

const SLOT := Vector2(104, 76)
const ICON := 22

var grid: GridContainer


func _init() -> void:
	super()
	name = "SealsScreen"
	title_label.text = ContentDB.text("menu_seals")
	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(grid)


func refresh() -> void:
	JourneyScreen.clear(grid)
	for s in ContentDB.seals():
		grid.add_child(_slot(s, GameState.has_flag(DuelData.seal_flag(int(s["n"])))))


func _slot(s: Dictionary, earned: bool) -> Control:
	var slot := VBoxContainer.new()
	slot.name = "Seal%d" % [int(s["n"])]
	slot.custom_minimum_size = SLOT
	slot.add_theme_constant_override("separation", 1)
	var icon := PanelContainer.new()
	icon.name = "Icon"
	icon.custom_minimum_size = Vector2(ICON, ICON)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var st := StyleBoxFlat.new()
	st.bg_color = GOLD if earned else Color("3a3446")
	st.border_color = Color("fff1c2") if earned else DIM
	st.set_border_width_all(2)
	st.set_corner_radius_all(ICON / 2)
	icon.add_theme_stylebox_override("panel", st)
	var number := JourneyScreen.label(11, Color("2a2238") if earned else DIM)
	number.text = str(int(s["n"])) if earned else ContentDB.text("journey_locked")
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.add_child(number)
	slot.add_child(icon)
	var n := JourneyScreen.label(10, GOLD if earned else DIM)
	n.name = "Name"
	n.text = s["name"] if earned else ContentDB.text("seal_number") % [int(s["n"])]
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size.x = SLOT.x
	slot.add_child(n)
	var c := JourneyScreen.label(9, TEXT if earned else DIM)
	c.name = "Concept"
	c.text = s["concept"] if earned else ContentDB.text("journey_locked")
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.custom_minimum_size.x = SLOT.x
	slot.add_child(c)
	return slot
