class_name EventPlayer
extends Node
## Roda os eventos de história do mapa atual (Módulo 10a; formato em EventData).
## Durante a cena o herói não anda, o menu não abre e o jogo não salva. No fim,
## o evento liga a flag "event.<id>" (se não for "repeat") e o mundo salva.
## Se a cena for interrompida (derrota ou fuga num duelo, troca de mapa), nada
## é marcado: ela roda de novo na próxima vez que o gatilho valer.

# texto técnico: início (mensagens de log)

signal event_finished(id: String, completed: bool)

## Tempo máximo de um passo de espera (o "wait" já é limitado pelo verificador).
const STEP_TIMEOUT := 5.0

var world: World
var running := false
var current_id := ""


## Entrou no mapa: roda o primeiro evento "enter" que valer.
func check_enter() -> bool:
	return _try(func(ev: Dictionary) -> bool: return ev["trigger"].has("enter"))


## O herói pisou em [param cell]: roda o primeiro evento "step" desse tile que valer.
func check_step(cell: Vector2i) -> bool:
	return _try(func(ev: Dictionary) -> bool: return ev["trigger"].get("step") == cell)


func _try(trigger: Callable) -> bool:
	if running or world.current == null:
		return false
	for ev: Dictionary in ContentDB.events_for(world.current.id):
		if trigger.call(ev) and EventData.should_run(ev, GameState.has_flag):
			play(ev)
			return true
	return false


## Roda [param ev] passo a passo (não espera: use o sinal event_finished).
func play(ev: Dictionary) -> void:
	running = true
	current_id = ev["id"]
	var map_id: String = world.current.id
	world.lock_controls()
	world.log_event("evento %s começou" % [current_id])
	var ok := true
	for s: Dictionary in ev["steps"]:
		ok = await _step(s)
		if not ok or world.current == null or world.current.id != map_id:
			ok = false
			break
	running = false
	if ok and not ev["repeat"]:
		GameState.set_flag(EventData.done_flag(ev["id"]))
	world.log_event("evento %s %s" % [current_id, "terminou" if ok else "interrompido"])
	current_id = ""
	if world.current != null and world.current.id == map_id:
		world.unlock_controls()
		world.save_now()
	event_finished.emit(ev["id"], ok)


## Um passo; false se a cena deve parar.
func _step(s: Dictionary) -> bool:
	if s.has("say"):
		if not world.event_dialogue(str(s["say"])):
			return true  # diálogo sumiu: segue a cena (o verificador já confere)
		await world.dialogue_box.finished
		await get_tree().process_frame  # o toque que fechou a fala não cai em outra coisa
		return true
	if s.has("move"):
		var n := world.npc(str(s["move"]))
		if n == null:
			return true
		for dir: String in s["path"]:
			var f: MovementMath.Facing = MovementMath.FACING_NAMES.find(dir)
			var from := world.cell_of(n)
			var to := from + MovementMath.vector_of(f)
			if world.blocked(to) or to == world.player.cell():
				world.log_event("evento %s: %s parou em %s (caminho ocupado)" % [current_id, n.npc_id, from])
				n.set_rest_facing(f)
				break
			world.move_thing(from, to)
			await n.walk([MapData.cell_center(to)], f)
			n.set_rest_facing(f)
		return true
	if s.has("turn"):
		var f: MovementMath.Facing = MovementMath.FACING_NAMES.find(str(s["to"]))
		if s["turn"] == EventData.HERO:
			world.player.teleport(world.player.position, f)
		else:
			var n := world.npc(str(s["turn"]))
			if n != null:
				n.set_rest_facing(f)
		return true
	if s.has("wait"):
		await get_tree().create_timer(minf(float(s["wait"]), STEP_TIMEOUT)).timeout
		return true
	if s.has("duel"):
		var n := world.npc(str(s["duel"]))
		if n == null:
			return true
		if not world.event_duel(n):
			return true  # já vencido: a cena segue
		var won: bool = await world.duel_ended
		return won
	GameState.apply_actions([s])
	return true
# texto técnico: fim
