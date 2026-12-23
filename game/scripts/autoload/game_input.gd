extends Node
## Ações de entrada do jogo. Registradas em código para não depender de
## objetos InputEventKey serializados no project.godot.
## Teclado (Módulo 6): WASD ou setas para andar (vale a última apertada);
## A = Z, Enter, Espaço ou E (interagir); B = X ou Backspace (segurado: correr).

const BINDINGS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"interact": [KEY_Z, KEY_E, KEY_SPACE, KEY_ENTER],
	"run": [KEY_X, KEY_BACKSPACE],
	"menu": [KEY_ESCAPE, KEY_TAB],
	"ui_accept": [KEY_Z],  # Z também aciona botões de menu (plano do Módulo 7, §6)
}

## Grupo dos overlays que tratam o Voltar do Android (métodos is_open(), back() e just_closed()).
## Sem nenhum aberto, o Voltar vai para quem está no grupo BACK_FALLBACK (o mundo
## abre o menu de pausa, Módulo 7); sem ninguém (tela de título), sai do jogo.
const BACK_HANDLERS := "back_handlers"
## Quem trata o Voltar quando nenhum overlay está aberto: método on_back() -> bool.
const BACK_FALLBACK := "back_fallback"
## O Android manda o Voltar como tecla (ui_cancel) e como aviso; o segundo, logo
## depois de um overlay fechar, não pode sair do jogo.
const BACK_DEBOUNCE_MSEC := 400
## Como o Voltar sai do jogo; os testes trocam por um contador (um quit() no meio
## do GUT encerra os testes sem resumo; auditoria M5A-S1).
var quit_game: Callable = func() -> void: get_tree().quit()

## Controles de toque do mundo (o HUD registra aqui); pode ser nulo.
var touch_controls: TouchControls = null

const MOVE_ACTIONS := {
	"move_up": Vector2i.UP, "move_down": Vector2i.DOWN,
	"move_left": Vector2i.LEFT, "move_right": Vector2i.RIGHT,
}
## Ações de andar apertadas no teclado, da mais antiga para a mais nova.
var _key_order: Array[String] = []


func _ready() -> void:
	for action in BINDINGS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for key in BINDINGS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)


## Direção apertada: uma das 4 ou ZERO. O D-pad de toque vence quando está em
## uso; no teclado vale a última tecla apertada (soltar volta à anterior).
func held_direction() -> Vector2i:
	if is_instance_valid(touch_controls) and touch_controls.direction != Vector2i.ZERO:
		return touch_controls.direction
	_sync_keys()
	return MOVE_ACTIONS[_key_order.back()] if not _key_order.is_empty() else Vector2i.ZERO


## B segurado (tecla ou botão de toque): correr.
func is_running() -> bool:
	if is_instance_valid(touch_controls) and touch_controls.b_held:
		return true
	return Input.is_action_pressed("run")


func _sync_keys() -> void:
	for action in MOVE_ACTIONS:
		var down := Input.is_action_pressed(action)
		if down and not action in _key_order:
			_key_order.append(action)
		elif not down and action in _key_order:
			_key_order.erase(action)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()


## Voltar: fecha o overlay aberto ou, sem nenhum, sai do jogo. Devolve true se fechou um.
func handle_back() -> bool:
	for node in get_tree().get_nodes_in_group(BACK_HANDLERS):
		if node.is_open():
			node.back()
			return true
		if node.just_closed():
			return true
	for node in get_tree().get_nodes_in_group(BACK_FALLBACK):
		if node.on_back():
			return true
	quit_game.call()
	return false
