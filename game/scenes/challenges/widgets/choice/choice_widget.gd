class_name ChoiceWidget
extends ChallengeWidget
## Botões de opção de multiple_choice e predict_output (e dos consertos do
## achar o bug). Estados: normal, errado (✗ vermelho, desativado) e certo
## (✓ verde). Ícone E cor (RNF-12). Não valida: só avisa a escolha.

## Escolha feita: {"option": "<id>"} (o mesmo que [signal ChallengeWidget.answered]).
signal chosen(answer: Dictionary)

## id da opção → Button
var buttons: Dictionary = {}


func _build() -> void:
	build_options(challenge["options"], shuffle, font_size,
		mono if challenge.get("type", "") == "predict_output" else null)


func shows_code() -> bool:
	return true


## Monta os botões de [param options]. [param shuffle] embaralha a ordem;
## [param font] (opcional) é a fonte do texto (código, em prever a saída).
func build_options(options: Array, p_shuffle: bool, p_font_size: int, font: Font = null) -> void:
	for b: Button in buttons.values():
		if is_instance_valid(b) and b.get_parent() == self:
			remove_child(b)
			b.queue_free()
	buttons.clear()
	font_size = p_font_size
	add_theme_constant_override("separation", 3)
	var list := options.duplicate()
	if p_shuffle:
		list.shuffle()
	for o: Dictionary in list:
		var id := str(o["id"])
		var b := make_button(str(o["text"]), font)
		b.name = "Option_" + id
		b.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.set_meta("option_id", id)
		b.pressed.connect(_on_pressed.bind(id))
		add_child(b)
		buttons[id] = b


func _on_pressed(id: String) -> void:
	if not tap_allowed():
		return
	var answer := {"option": id}
	chosen.emit(answer)
	answered.emit(answer)


func show_wrong(answer: Dictionary) -> void:
	mark_wrong(str(answer.get("option", "")))


func show_right(answer: Dictionary) -> void:
	super.show_right(answer)
	mark_right(str(answer.get("option", "")))


func mark_wrong(id: String) -> void:
	if not buttons.has(id):
		return
	mark(buttons[id], "wrong")
	buttons[id].disabled = true


func mark_right(id: String) -> void:
	if buttons.has(id):
		mark(buttons[id], "right")
	for b: Button in buttons.values():
		b.disabled = true
