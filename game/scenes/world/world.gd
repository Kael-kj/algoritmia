class_name World
extends Node2D
## Raiz do mundo: carrega mapas a partir de JSON, posiciona o jogador, faz a
## transição com fade nas portas, conduz as conversas com NPCs e objetos e abre
## os desafios pedidos pelos diálogos (start_challenge).
## Módulo 6: o jogador anda em grade; o A age sobre o tile da frente e a porta
## leva a outro mapa quando o jogador termina o passo em cima dela.
## Módulo 7: começa do save (GameState.pending_save) ou do novo jogo, salva
## sozinho ao trocar de mapa, ao concluir um desafio e ao fim de uma conversa
## que mudou flags, e abre o menu de pausa (botão Menu, Esc/Tab ou Voltar).
## Módulo 10a: eventos de história (EventPlayer) ao entrar no mapa e ao pisar num tile.

## Fim de um duelo começado por um evento (true = vencido).
signal duel_ended(won: bool)

const MAP_DIR := "res://scenes/world/%s/%s.json"
const TITLE_SCENE := "res://scenes/title/title.tscn"
const DIALOGUE_DIR := "res://content/pt_BR/dialogues/%s.json"
const NPC_SCENE := preload("res://scenes/actors/npc/npc.tscn")
const PROP_SCRIPT := preload("res://scenes/actors/prop/prop.gd")
const FADE_TIME := 0.25

@export var start_map: String = "village"
@export var start_spawn: String = "start"
## Onde ficam os mapas (os testes usam mapas de fixture).
var map_pattern := MAP_DIR
## Troca de cena (os testes trocam por um registro, para não sair da cena do GUT).
var change_scene: Callable
var pause_menu: PauseMenu
var event_player: EventPlayer
## Conquistas e diário (Módulo 10b).
var journey_watcher: JourneyWatcher

var current: MapData
var dialogues: DialogueRunner
var _tile_set: TileSet
var _map_root: Node2D
var _busy := false
## tile → NPC ou objeto do mapa atual (o A age sobre o da frente)
var _things: Dictionary = {}
var _talking_to: Node2D = null
## id da porta trancada → dados da porta (o tile dela fica bloqueado)
var _locks: Dictionary = {}

# --- Duelos (Módulo 9) ---
var duel_screen: DuelScreen
## Rival ou guardião do duelo em andamento (do diálogo de desafio até a fala final).
var _duel_npc: Npc = null
## "" (sem duelo), "intro" (diálogo de desafio), "duel" (tela aberta), "win" ou
## "lose" (fala final).
var _duel_phase := ""
## Tiles que o rival andou até o herói (para voltar depois).
var _duel_walk: Array = []
## id do rival → true enquanto o herói continua na linha de visão depois de fugir:
## ele só desafia de novo quando o herói sair e voltar.
var _ignored: Dictionary = {}
## Nível novo ganho fora do duelo, a mostrar quando o desafio fechar (M9-06).
var _level_notice := 0

@onready var player: Player = $Player
@onready var hud = $Hud
@onready var fade: ColorRect = %Fade
@onready var dialogue_box: DialogueBox = %DialogueBox
@onready var challenge_screen: ChallengeScreen = %ChallengeScreen


func _ready() -> void:
	_tile_set = TileCatalog.build_tileset()
	EventBus.door_entered.connect(_on_door_entered)
	GameState.flag_changed.connect(func(_f: String, _v: bool) -> void: _refresh_locks())
	GameState.level_up.connect(func(l: int) -> void: _level_notice = 0 if _duel_npc != null else l)
	get_viewport().size_changed.connect(_update_camera_limits)
	player.mover.is_free = is_free
	# Para na porta e no tile em que um rival vê o herói (Módulo 9).
	player.mover.stops_at = func(c: Vector2i) -> bool: return not _door_data_at(c).is_empty() or _rival_seeing(c) != null
	player.arrived.connect(_on_player_arrived)
	dialogue_box.finished.connect(_on_dialogue_finished)
	challenge_screen.closed.connect(_on_challenge_closed)
	# M8B-02: a conclusão é salva na hora, sem esperar o Continuar.
	ChallengeService.challenge_completed.connect(_on_challenge_completed)
	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	pause_menu.closed.connect(_on_menu_closed)
	pause_menu.save_requested.connect(_on_menu_save)
	pause_menu.title_requested.connect(go_to_title)
	duel_screen = DuelScreen.new()
	duel_screen.name = "DuelScreen"
	duel_screen.challenge_screen = challenge_screen
	add_child(duel_screen)
	duel_screen.finished.connect(_on_duel_finished)
	journey_watcher = JourneyWatcher.new()
	journey_watcher.name = "JourneyWatcher"
	journey_watcher.world = self
	add_child(journey_watcher)
	event_player = EventPlayer.new()
	event_player.name = "EventPlayer"
	event_player.world = self
	add_child(event_player)
	hud.menu_pressed.connect(open_menu)
	add_to_group(GameInput.BACK_FALLBACK)
	fade.color.a = 1.0
	_busy = true
	var save: Dictionary = GameState.pending_save
	GameState.pending_save = {}
	GameState.counting = true
	if save.is_empty():
		await _load_map(start_map, start_spawn)
	else:
		GameState.load_flags(save["flags"])
		GameState.play_seconds = float(save["play_seconds"])
		GameState.xp = int(save["xp"])
		GameState.rest_map = str(save["rest_map"])
		GameState.rest_spawn = str(save["rest_spawn"])
		_reopen_won_doors()
		journey_watcher.check(true)
		var look: int = MovementMath.FACING_NAMES.find(save["facing"])
		await _load_map(save["map"], "", SaveData.cell_of(save), look)


func _exit_tree() -> void:
	GameState.counting = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo():
		if try_interact():
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("menu") and not event.is_echo():
		if open_menu():
			get_viewport().set_input_as_handled()


func _on_door_entered(map_id: String, spawn: String) -> void:
	# Durante a transição os controles ficam desligados, e o MapData garante que
	# nenhum spawn fica sobre uma porta: não é preciso janela de tempo.
	if _busy or _in_overlay():
		_log("porta ignorada → %s:%s" % [map_id, spawn])
		return
	_log("porta → %s:%s (jogador em %s)" % [map_id, spawn, player.position])
	_busy = true
	player.controls_enabled = false
	hud.set_controls_visible(false)
	await _fade_to(1.0)
	await _load_map(map_id, spawn)


# --- Conversa -----------------------------------------------------------

## A: conversa com o NPC, examina o objeto ou lê a porta trancada que está no
## tile da frente. Devolve true se abriu um diálogo.
func try_interact() -> bool:
	if _busy or _in_overlay() or event_player.running or player.is_moving() or current == null:
		return false
	var front := player.front_cell()
	if _things.has(front):
		var target: Node2D = _things[front]
		if target is Npc and not target.duel_id.is_empty():
			return _talk_to_duelist(target)
		return start_dialogue(target.dialogue_id, target)
	var door := _door_data_at(front)
	if not door.is_empty() and _locks.has(door["id"]):
		return start_dialogue(door["locked_dialogue"])
	return false


## O tile pode ser pisado? (chão, sem objeto sólido, NPC, porta trancada nem borda)
func is_free(cell: Vector2i) -> bool:
	if current == null or blocked(cell):
		return false
	var door := _door_data_at(cell)
	return door.is_empty() or not _locks.has(door["id"])



## Tile ocupado agora: terreno sólido, ou um NPC ou objeto que está no mapa.
func blocked(cell: Vector2i) -> bool:
	return current == null or current.blocks_terrain(cell) or _things.has(cell)

func _on_player_arrived(cell: Vector2i) -> void:
	var door := _door_data_at(cell)
	if not door.is_empty():
		EventBus.door_entered.emit(door["to"], door["spawn"])
		return
	if event_player.check_step(cell):
		return
	_check_rivals(cell)


## Abre o diálogo [param id] do mapa atual ([param target]: NPC, que vira para
## o jogador, ou objeto). [param runner]: outro diálogo (as falas de um duelo).
func start_dialogue(id: String, target: Node2D = null, runner: DialogueRunner = null) -> bool:
	var r := runner if runner != null else dialogues
	if _busy or _in_overlay() or r == null:
		return false
	if not dialogue_box.open(r, id):
		return false
	_log("diálogo %s" % id)
	player.controls_enabled = false
	hud.set_controls_visible(false)
	_talking_to = target
	if target is Npc:
		target.face_toward(player.global_position)
	return true


func _on_dialogue_finished(actions: Array) -> void:
	if event_player.running and _duel_phase.is_empty():
		# Fala de uma cena: aplica as ações e o evento segue (os controles continuam presos).
		GameState.apply_actions(actions.filter(func(a): return not a.has("start_challenge")))
		_talking_to = null
		return
	if not _duel_phase.is_empty():
		_talking_to = null
		await get_tree().process_frame  # o toque que fechou a fala não cai num botão
		_duel_talk_done()
		return
	var challenge := ""
	var state_actions := []
	for a: Dictionary in actions:
		if a.has("start_challenge"):
			challenge = a["start_challenge"]
		else:
			state_actions.append(a)
	GameState.apply_actions(state_actions)
	if _talking_to is Npc and is_instance_valid(_talking_to):
		_talking_to.restore_facing()
	_talking_to = null
	if not state_actions.is_empty():
		save_now()  # também quando a conversa abre um desafio (M7-04)
	if challenge.is_empty():
		player.controls_enabled = true
	# Um quadro depois: o mesmo toque que fechou o diálogo não pode cair num botão
	# (nem no "Falar" nem numa opção do desafio).
	await get_tree().process_frame
	if not challenge.is_empty() and open_challenge(challenge):
		return
	player.controls_enabled = true
	hud.set_controls_visible(true)


## Abre a tela do desafio [param id]; os controles do mundo ficam desligados.
func open_challenge(id: String) -> bool:
	if _busy or challenge_screen.is_open() or not challenge_screen.open(id):
		return false
	_log("desafio %s" % [id])
	player.controls_enabled = false
	hud.set_controls_visible(false)
	return true


func _on_challenge_completed(_id: String, _answer: Dictionary) -> void:
	save_now(true)


## App em segundo plano ou janela fechando: salva, se o mundo está parado (M8B-02).
## No celular, o app pode ser encerrado sem aviso depois disso.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		if is_node_ready():
			save_now(true)  # com o save danificado (somente leitura), o SaveManager recusa


func _on_challenge_closed(id: String, completed: bool) -> void:
	_log("desafio %s fechado (%s)" % [id, "resolvido" if completed else "sem resolver"])
	if duel_screen.visible:
		return  # golpe de um duelo: o duelo continua
	# Um quadro depois, pelo mesmo motivo do diálogo.
	await get_tree().process_frame
	player.controls_enabled = true
	hud.set_controls_visible(true)
	if completed:
		save_now()
	if _level_notice > 0:
		hud.show_map_title(ContentDB.text("duel_level_up") % [_level_notice])
		_level_notice = 0


func _in_overlay() -> bool:
	return dialogue_box.is_open() or challenge_screen.is_open() or pause_menu.is_open() or duel_screen.visible


# --- Duelos (Módulo 9) ---------------------------------------------------------

## Rival ainda não vencido, fora de _ignored, que vê o tile [param cell]; null se nenhum.
func _rival_seeing(cell: Vector2i) -> Npc:
	if current == null:
		return null
	for c: Vector2i in _things:
		var n = _things[c]
		if n is Npc and not _ignored.has(n.npc_id) and _sees(n, c, cell):
			return n
	return null


## O rival [param n], parado em [param home], vê [param cell]? (guardião e rival já
## vencido não veem ninguém)
func _sees(n: Npc, home: Vector2i, cell: Vector2i) -> bool:
	if n.duel_id.is_empty():
		return false
	var d := ContentDB.get_duel(n.duel_id)
	if d.get("kind") != "rival" or GameState.has_flag(DuelData.won_flag(n.duel_id)):
		return false
	return SightMath.sees(home, MovementMath.vector_of(n.home_facing()), int(d["sight"]), cell, blocked)


## Depois de cada passo: quem tinha sido deixado (fuga) volta a valer quando o herói
## sai da linha de visão; um rival que vê o herói vem desafiar.
func _check_rivals(cell: Vector2i) -> void:
	for c: Vector2i in _things:
		var n = _things[c]
		if n is Npc and _ignored.has(n.npc_id) and not _sees(n, c, cell):
			_ignored.erase(n.npc_id)
	if _busy or _in_overlay() or not _duel_phase.is_empty() or event_player.running:
		return
	var rival: Npc = _rival_seeing(cell)
	if rival != null:
		_rival_spotted(rival)


## O rival viu o herói: balão de alerta, anda até o lado dele e o desafia.
func _rival_spotted(n: Npc) -> void:
	_busy = true
	player.controls_enabled = false
	hud.set_controls_visible(false)
	_duel_npc = n
	_duel_phase = "intro"
	_log("rival %s viu o herói" % [n.npc_id])
	var home := Vector2i((n.position / TileCatalog.TILE_SIZE).floor())
	var dir := MovementMath.vector_of(n.home_facing())
	await n.show_alert()
	_duel_walk = SightMath.path_to(home, dir, player.cell()).map(func(c: Vector2i) -> Vector2: return MapData.cell_center(c))
	_duel_walk.push_front(n.position)  # para a volta terminar em casa
	await n.walk(_duel_walk.slice(1), n.home_facing())
	player.teleport(MapData.cell_center(player.cell()), MovementMath.facing_of(-dir))
	_busy = false
	if not start_dialogue("intro", n, DuelData.runner(ContentDB.get_duel(n.duel_id))):
		_end_duel(false)


## A com um rival ou guardião na frente: desafia (ou só conversa, se já foi vencido).
func _talk_to_duelist(n: Npc) -> bool:
	var d := ContentDB.get_duel(n.duel_id)
	if d.is_empty():
		return false
	var r := DuelData.runner(d)
	if GameState.has_flag(DuelData.won_flag(n.duel_id)):
		return start_dialogue("after", n, r)
	if not start_dialogue("intro", n, r):
		return false
	_duel_npc = n
	_duel_phase = "intro"
	_duel_walk = []
	return true


## Terminou uma fala do duelo: depois do desafio vem o duelo; depois da fala final, o fim.
func _duel_talk_done() -> void:
	match _duel_phase:
		"intro":
			if _duel_npc == null or not is_instance_valid(_duel_npc):
				_end_duel(false)
				return
			_duel_phase = "duel"
			_log("duelo %s" % [_duel_npc.duel_id])
			duel_screen.start(ContentDB.get_duel(_duel_npc.duel_id), GameState.level())
		"lose":
			_end_duel(true)
		_:
			_end_duel(false)


## A tela do duelo fechou: aplica o resultado e mostra a fala final.
func _on_duel_finished(id: String, state: int) -> void:
	var d := ContentDB.get_duel(id)
	var r := DuelData.runner(d)
	_log("duelo %s: %s" % [id, DuelRules.State.keys()[state]])
	match state:
		DuelRules.State.WON:
			GameState.set_flag(DuelData.won_flag(id))
			if d.has("seal"):
				GameState.set_flag(DuelData.seal_flag(int(d["seal"])))
			GameState.apply_actions(d.get("on_win", []))
			GameState.add_xp(int(Progression.DUEL_XP[d["kind"]]))
			# Salva já: fechar o app na fala final não perde a vitória (M9-03).
			_write_save()
			_duel_phase = "win"
			if not start_dialogue("win", _duel_npc, r):
				_end_duel(false)
		DuelRules.State.LOST:
			_duel_phase = "lose"
			if not start_dialogue("lose", _duel_npc, r):
				_end_duel(true)
		_:
			_end_duel(false)


## Fim do duelo: o rival volta para o lugar dele; na derrota, o herói vai descansar.
func _end_duel(lost: bool) -> void:
	var n: Npc = _duel_npc
	_duel_phase = ""
	_duel_npc = null
	var won := n != null and is_instance_valid(n) and GameState.has_flag(DuelData.won_flag(n.duel_id))
	if lost:
		_duel_walk = []
		await _go_to_rest()
		duel_ended.emit(false)
		return
	if n != null and is_instance_valid(n):
		if not GameState.has_flag(DuelData.won_flag(n.duel_id)):
			_ignored[n.npc_id] = true  # fugiu: só desafia de novo depois de sair da vista
		if _duel_walk.size() > 1:
			var back := _duel_walk.duplicate()
			back.reverse()
			back.pop_front()
			var dir := MovementMath.vector_of(n.home_facing())
			await n.walk(back, MovementMath.facing_of(-dir))
		n.restore_facing()
	_duel_walk = []
	if event_player.running:
		duel_ended.emit(won)
		return
	player.controls_enabled = true
	hud.set_controls_visible(true)
	save_now()



# --- Eventos de história (Módulo 10a) ------------------------------------------

func lock_controls() -> void:
	player.controls_enabled = false
	hud.set_controls_visible(false)


func unlock_controls() -> void:
	player.controls_enabled = true
	hud.set_controls_visible(true)


func log_event(message: String) -> void:
	_log(message)


## Abre a fala [param id] do mapa numa cena (sem NPC virando).
func event_dialogue(id: String) -> bool:
	return dialogues != null and dialogue_box.open(dialogues, id)


## NPC [param id] que está no mapa agora; null se não está.
func npc(id: String) -> Npc:
	for c: Vector2i in _things:
		if _things[c] is Npc and _things[c].npc_id == id:
			return _things[c]
	return null


## Tile em que [param thing] está no mapa.
func cell_of(thing: Node2D) -> Vector2i:
	return _things.find_key(thing)


## Um NPC andou de [param from] para [param to] (o tile ocupado anda junto).
func move_thing(from: Vector2i, to: Vector2i) -> void:
	_things[to] = _things[from]
	_things.erase(from)


## Duelo pedido por uma cena: abre a fala de desafio. false se o NPC já foi vencido.
func event_duel(n: Npc) -> bool:
	if GameState.has_flag(DuelData.won_flag(n.duel_id)):
		return false
	var r := DuelData.runner(ContentDB.get_duel(n.duel_id))
	if not dialogue_box.open(r, "intro"):
		return false
	_talking_to = n
	n.face_toward(player.global_position)
	_duel_npc = n
	_duel_phase = "intro"
	_duel_walk = []
	return true


## Save antigo (M10A-01): toda porta que o "on_win" de um duelo já vencido abre
## fica aberta, mesmo que o conteúdo tenha mudado depois da vitória (ex.: a 0.9.0
## ligava "route_1_open"; a 0.10.0 abre a porta "route_1"). Só portas: abrir é
## idempotente e nenhuma porta volta a trancar; flags o enredo pode desligar.
func _reopen_won_doors() -> void:
	for id: String in ContentDB.duel_ids():
		if not GameState.has_flag(DuelData.won_flag(id)):
			continue
		var doors: Array = ContentDB.get_duel(id).get("on_win", []).filter(func(a): return a.has("open_door"))
		GameState.apply_actions(doors)

## Derrota: tela escura e o herói acorda no ponto de descanso, com tudo o que tinha.
func _go_to_rest() -> void:
	_busy = true
	player.controls_enabled = false
	hud.set_controls_visible(false)
	await _fade_to(1.0)
	var map_id := GameState.rest_map if not GameState.rest_map.is_empty() else start_map
	var spawn := GameState.rest_spawn if not GameState.rest_spawn.is_empty() else start_spawn
	if map_id != start_map and (not MapData.is_valid_id(map_id) \
			or not MapData.load_file(map_pattern % [map_id, map_id]).spawns.has(spawn)):
		push_warning("descanso inválido (%s:%s): volta ao início" % [map_id, spawn])
		map_id = start_map
		spawn = start_spawn
	_log("descanso em %s:%s" % [map_id, spawn])
	await _load_map(map_id, spawn)


# --- Save e menu (Módulo 7) -------------------------------------------------

## Salva agora, se o mundo está parado (sem transição, overlay ou passo). Devolve
## se gravou. [param allow_challenge]: aceita a tela de desafio aberta (o herói está
## parado diante da pedra; usado na conclusão e ao ir para o segundo plano, M8B-02).
func save_now(allow_challenge := false) -> bool:
	if _busy or current == null or player.is_moving() or dialogue_box.is_open():
		return false
	# Durante um duelo ou uma cena não se salva: fechar o app no meio é como fugir
	# (plano do 9, §6); a cena recomeça (plano do 10, §2.1).
	if duel_screen.visible or not _duel_phase.is_empty() or event_player.running:
		return false
	if challenge_screen.is_open() and not allow_challenge:
		return false
	return _write_save()


## Grava o estado de agora (o herói parado na célula dele).
func _write_save() -> bool:
	journey_watcher.check(false)  # a conquista ganha agora vai junto no save
	var data := SaveData.build(current.id, player.cell(), MovementMath.FACING_NAMES[player.facing],
		GameState.flags(), GameState.play_seconds, GameState.xp, GameState.rest_map, GameState.rest_spawn)
	var ok := SaveManager.save_game(data)
	_log("save %s" % ["ok" if ok else "falhou"])
	return ok


## Abre o menu de pausa, se nada está em andamento. Devolve se abriu.
func open_menu() -> bool:
	if _busy or _in_overlay() or event_player.running or player.is_moving() or current == null:
		return false
	player.controls_enabled = false
	hud.set_controls_visible(false)
	GameState.counting = false
	pause_menu.open()
	return true


## Voltar do Android sem overlay aberto (GameInput.BACK_FALLBACK): abre o menu
## em vez de sair do jogo. Durante transição ou passo, só ignora.
func on_back() -> bool:
	open_menu()
	return true


func _on_menu_closed() -> void:
	player.controls_enabled = true
	hud.set_controls_visible(true)
	GameState.counting = true


func _on_menu_save() -> void:
	if SaveManager.read_only:
		pause_menu.show_notice(ContentDB.text("save_read_only"))
		return
	var ok := save_now()
	pause_menu.show_notice(ContentDB.text("saved" if ok else "save_failed"))


## Salva e volta à tela de título.
func go_to_title() -> void:
	save_now()
	GameState.counting = false
	if change_scene.is_valid():
		change_scene.call(TITLE_SCENE)
	else:
		get_tree().change_scene_to_file(TITLE_SCENE)


# --- Mapas ----------------------------------------------------------------

## [param at] e [param look] (do save): tile e direção de chegada no lugar do spawn;
## se o tile não estiver livre, vale o primeiro spawn do mapa.
func _load_map(map_id: String, spawn: String, at := Vector2i(-1, -1), look := -1) -> void:
	var data := MapData.load_file(map_pattern % [map_id, map_id]) if MapData.is_valid_id(map_id) \
		else MapData.invalid("id de mapa inválido: '%s'" % map_id)
	var dlg: DialogueRunner = null
	if data.error.is_empty() and not data.dialogue_file.is_empty():
		dlg = DialogueRunner.load_file(DIALOGUE_DIR % data.dialogue_file)
		if not dlg.error.is_empty():
			data = MapData.invalid("diálogos de %s: %s" % [map_id, dlg.error])
	if not data.error.is_empty():
		push_error("Mapa inválido: " + data.error)
		if current == null and map_id != start_map:
			# Ainda não há mapa (save apontando para um mapa que sumiu): novo começo.
			await _load_map(start_map, start_spawn)
			return
		# Fica no mapa atual, parado em cima da porta (o passo para nela, M6-01);
		# ela só dispara de novo quando ele sair e voltar a pisar.
		await _fade_to(0.0)
		player.controls_enabled = true
		hud.set_controls_visible(true)
		_busy = false
		return
	if at == Vector2i(-1, -1) and not data.spawns.has(spawn):
		push_error("Mapa %s não tem o spawn '%s'" % [map_id, spawn])
		spawn = data.spawns.keys()[0]

	if is_instance_valid(_map_root):
		_map_root.queue_free()
	_things.clear()
	_locks.clear()
	_ignored.clear()
	current = data
	dialogues = dlg
	# Passar por um mapa com descanso guarda o ponto (Módulo 9, RF-84).
	if not data.rest.is_empty():
		GameState.rest_map = data.id
		GameState.rest_spawn = data.rest
	_map_root = _build_map(data)
	add_child(_map_root)
	move_child(_map_root, 0)
	_refresh_locks()

	# Se há uma porta colada no ponto de chegada, o jogador veio por ela: olha
	# para o lado oposto (para dentro do mapa; Módulo 10a: portas nas laterais).
	# Senão, olha para baixo.
	var spawn_cell: Vector2i
	var facing := MovementMath.Facing.DOWN
	if at != Vector2i(-1, -1) and is_free(at):
		spawn_cell = at
		if look >= 0 and look < MovementMath.FACING_NAMES.size():
			facing = look as MovementMath.Facing
	else:
		if at != Vector2i(-1, -1):
			_log("tile do save ocupado: %s" % [at])
			spawn = start_spawn if data.spawns.has(start_spawn) else data.spawns.keys()[0]
		spawn_cell = data.spawns[spawn]
		for v: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
			if _door_at(data, spawn_cell + v):
				facing = MovementMath.facing_of(-v)
				break
	player.teleport(MapData.cell_center(spawn_cell), facing)
	_update_camera_limits()
	_log("mapa %s carregado, spawn %s em %s" % [map_id, spawn, player.position])

	await get_tree().process_frame
	await _fade_to(0.0)
	player.controls_enabled = true
	hud.show_map_title(data.display_name)
	_busy = false  # antes do sinal: quem ouve map_loaded já vê o mundo pronto
	hud.set_controls_visible(true)
	save_now()
	EventBus.map_loaded.emit(map_id)
	event_player.check_enter()


func _build_map(data: MapData) -> Node2D:
	var root := Node2D.new()
	root.name = "Map_" + data.id
	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = _tile_set
	var objects := TileMapLayer.new()
	objects.name = "Objects"
	objects.tile_set = _tile_set
	for cell in data.ground:
		ground.set_cell(cell, 0, TileCatalog.atlas_of(data.ground[cell]))
	for cell in data.objects:
		objects.set_cell(cell, 0, TileCatalog.atlas_of(data.objects[cell]))
	root.add_child(ground)
	root.add_child(objects)
	for door in data.doors:
		if not door["locked_dialogue"].is_empty():
			_locks[door["id"]] = door

	for npc_data in data.npcs:
		if not EventData.matches(npc_data["if"], GameState.has_flag):
			continue  # NPC com condição que não vale agora
		var path := CharacterFrames.sheet_path(npc_data["sprite"])
		if not ResourceLoader.exists(path):
			push_error("NPC %s: sprite inexistente %s" % [npc_data["id"], path])
			continue
		if npc_data["duel"].is_empty() and not dialogues.has_dialogue(npc_data["dialogue"]):
			push_error("NPC %s: diálogo inexistente '%s'" % [npc_data["id"], npc_data["dialogue"]])
			continue
		var npc: Npc = NPC_SCENE.instantiate()
		npc.position = MapData.cell_center(npc_data["cell"])
		root.add_child(npc)
		npc.setup(npc_data, load(path))
		_things[npc_data["cell"]] = npc

	for prop_data in data.props:
		if not dialogues.has_dialogue(prop_data["dialogue"]):
			push_error("Objeto %s: diálogo inexistente '%s'" % [prop_data["id"], prop_data["dialogue"]])
			continue
		var prop: Prop = PROP_SCRIPT.new()
		prop.position = MapData.cell_center(prop_data["cell"])
		prop.setup(prop_data)
		root.add_child(prop)
		_things[prop_data["cell"]] = prop
	return root


## Tira as trancas das portas que o GameState já abriu.
func _refresh_locks() -> void:
	for id in _locks.keys():
		if GameState.is_door_open(id):
			_locks.erase(id)
			_log("porta %s destrancada" % id)


func is_door_locked(id: String) -> bool:
	return _locks.has(id)


func _update_camera_limits() -> void:
	if current != null:
		player.set_camera_limits(MovementMath.camera_limits(current.pixel_size(), get_viewport_rect().size))


func _door_at(data: MapData, cell: Vector2i) -> bool:
	for door in data.doors:
		if door["cell"] == cell:
			return true
	return false


## Dados da porta no [param cell] do mapa atual (vazio se não há porta).
func _door_data_at(cell: Vector2i) -> Dictionary:
	if current != null:
		for door in current.doors:
			if door["cell"] == cell:
				return door
	return {}


func _fade_to(alpha: float) -> void:
	var t := create_tween()
	t.tween_property(fade, "color:a", alpha, FADE_TIME)
	await t.finished


func _log(message: String) -> void:
	if OS.is_debug_build():
		print("[world] " + message)


## Pode mostrar um aviso da jornada (Módulo 10b)? Só com o herói livre e parado
## (o "visto" é salvo na hora; M10B-03) e o letreiro do HUD parado.
func can_show_notice() -> bool:
	return not _busy and current != null and not _in_overlay() and not event_player.running \
		and player.controls_enabled and not player.is_moving() and not hud.title_busy()
