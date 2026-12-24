class_name JournalScreen
extends JourneyScreen
## Diário de conceitos (Módulo 10b, RF-29): a lista de títulos; tocar num título
## liberado abre a explicação e o exemplo, com o realce dos desafios. Voltar na
## entrada volta para a lista.

var list: VBoxContainer
var detail: VBoxContainer
var detail_text: Label
var detail_code: RichTextLabel
var _list_scroll: Control
var _detail_scroll: ScrollContainer


func _init() -> void:
	super()
	name = "JournalScreen"
	title_label.text = ContentDB.text("menu_journal")
	list = scroll_box()
	_list_scroll = list.get_parent()
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.name = "DetailScroll"
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_detail_scroll)
	detail = VBoxContainer.new()
	detail.name = "Detail"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 6)
	_detail_scroll.add_child(detail)
	detail_text = JourneyScreen.label(11, TEXT)
	detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_text.custom_minimum_size.x = WIDTH - 40
	detail.add_child(detail_text)
	detail_code = RichTextLabel.new()
	detail_code.name = "Code"
	detail_code.bbcode_enabled = true
	detail_code.fit_content = true
	detail_code.scroll_active = false
	detail_code.autowrap_mode = TextServer.AUTOWRAP_OFF
	detail_code.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mono := FontVariation.new()
	mono.base_font = load(ChallengeScreen.MONO_PATH)  # a mesma fonte do código dos desafios
	var ts := TextServerManager.get_primary_interface()
	mono.opentype_features = {ts.name_to_tag("calt"): 0, ts.name_to_tag("liga"): 0}
	detail_code.add_theme_font_override("normal_font", mono)
	detail_code.add_theme_font_size_override("normal_font_size", ChallengeScreen.CODE_FONT_SIZE)
	detail_code.add_theme_color_override("default_color", SyntaxTheme.DEFAULT)
	detail.add_child(detail_code)


func is_detail_open() -> bool:
	return _detail_scroll.visible


func refresh() -> void:
	_show_list()
	JourneyScreen.clear(list)
	for e in ContentDB.journal_entries():
		var b := Button.new()
		b.name = "Entry_" + str(e["id"])
		b.custom_minimum_size = Vector2(0, ChallengeWidget.BUTTON_HEIGHT)
		b.add_theme_font_size_override("font_size", 13)
		if GameState.has_flag(Achievements.journal_flag(e["id"])):
			b.text = e["title"]
			b.pressed.connect(open_entry.bind(e))
		else:
			b.text = ContentDB.text("journey_locked")
			b.disabled = true
		list.add_child(b)


## Mostra a explicação e o exemplo de [param e].
func open_entry(e: Dictionary) -> void:
	title_label.text = e["title"]
	detail_text.text = e["text"]
	detail_code.text = SyntaxTheme.to_bbcode(SyntaxTheme.tokens_for(e["example"], "logica"))
	_list_scroll.visible = false
	_detail_scroll.visible = true
	_detail_scroll.scroll_vertical = 0
	back_button.grab_focus()


func back() -> void:
	if is_detail_open():
		_show_list()
		var first := list.get_children().filter(func(b): return not b.disabled)
		if not first.is_empty():
			first[0].grab_focus()
		return
	super()


func _show_list() -> void:
	title_label.text = ContentDB.text("menu_journal")
	_list_scroll.visible = true
	_detail_scroll.visible = false
