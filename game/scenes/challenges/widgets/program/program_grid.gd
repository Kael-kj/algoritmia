class_name ProgramGrid
extends Control
## Grade pequena do "montar o programa" (Módulo 8a): desenha o cenário (grama,
## árvores, chaves, alvo, moedas e a fila de NPCs do 8c, com "recebido/pedido" em cima
## de cada um) e o herói, e anima os passos do ProgramSim.
## Escala em múltiplos de 0,25: na tela do celular (escala 4) cada pixel da arte
## vira um número inteiro de pixels, sem borrar.

const TILE := TileCatalog.TILE_SIZE
const TOWN := "res://assets/art/kenney_tiny_town/tilemap_packed.png"
const KEY_ATLAS := Vector2i(9, 9)
const GOAL_ATLAS := Vector2i(11, 7)
const COIN_ATLAS := Vector2i(9, 7)
## NPCs da fila (8c): moradores do Kenney Tiny Dungeon (CC0), alternando.
const DUNGEON := "res://assets/art/kenney_tiny_dungeon/tilemap_packed.png"
const NPC_ATLAS := [Vector2i(1, 7), Vector2i(3, 8), Vector2i(4, 9)]
const COUNT_FONT_SIZE := 8
const MAX_W := 200.0
const MAX_H := 132.0

## Tempos da animação (o andar é o mesmo do mundo, Módulo 6).
const STEP_TIME := GridMover.STEP_TIME
const TURN_TIME := 0.15
const PICK_TIME := 0.2
const BUMP_TIME := 0.3
## Teste de condição (8b): tempo de ver o "sim" ou o "não" na linha.
const TEST_TIME := 0.3

## Um passo da animação terminou: índice do passo.
signal step_started(index: int)
## A animação acabou (ou foi pulada).
signal finished

var scenario: Dictionary = {}
var scale_factor := 1.0
var hero_pos := Vector2.ZERO  # em tiles (fracionário durante o passo)
var hero_facing := "right"
var keys: Array = []
## Entregas a cada NPC da fila, no passo mostrado (8c).
var given: Array = []

var _town: Texture2D
var _dungeon: Texture2D
var _hero_frames: Dictionary = {}  # facing → [parado, passo A, passo B]
var _steps: Array = []
var _index := -1
var _t := 0.0
var _from := Vector2.ZERO
var _walk_frame := 0
## Animando (não dá para usar is_processing: o Godot liga o _process ao entrar na árvore).
var _playing := false
## Altura máxima da grade (o montar o programa compacto usa menos).
var max_h := MAX_H
## Escala mínima (o compacto aceita 0,75: no tablet, 3 pixels de tela por pixel da arte).
var min_scale := 1.0


func setup(parsed: Dictionary) -> void:
	_town = load(TOWN)
	_dungeon = load(DUNGEON)
	var sheet: Texture2D = load(CharacterFrames.sheet_path("hero"))
	for row in MovementMath.FACING_NAMES.size():
		_hero_frames[MovementMath.FACING_NAMES[row]] = [
			CharacterFrames.frame(sheet, 0, row), CharacterFrames.frame(sheet, 1, row), CharacterFrames.frame(sheet, 2, row)]
	scenario = parsed
	var size: Vector2i = parsed["size"]
	var fit := minf(MAX_W / (size.x * TILE), max_h / (size.y * TILE))
	scale_factor = clampf(floorf(fit * 4.0) / 4.0, min_scale, 3.0)
	custom_minimum_size = Vector2(size) * TILE * scale_factor
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	reset()


## Volta ao começo do cenário (herói no início, chaves no chão).
func reset() -> void:
	_playing = false
	_steps = []
	_index = -1
	hero_pos = Vector2(scenario["hero"])
	hero_facing = scenario["facing"]
	keys = scenario["keys"].duplicate()
	given = []
	given.resize(scenario.get("npcs", []).size())
	given.fill(0)
	_walk_frame = 0
	queue_redraw()


func is_playing() -> bool:
	return _playing


## Anima [param steps] (do ProgramSim.run) a partir do começo.
func play(steps: Array) -> void:
	reset()
	_steps = steps
	if steps.is_empty():
		finished.emit()
		return
	_playing = true
	_start(0)


## Pula para o fim da animação.
func skip() -> void:
	if not is_playing():
		return
	for i in range(maxi(_index, 0), _steps.size()):
		_apply(_steps[i])
	_index = _steps.size()
	_end()


func _start(i: int) -> void:
	_index = i
	_t = 0.0
	_from = hero_pos
	var s: Dictionary = _steps[i]
	if s["do"] == "virar":
		hero_facing = s["facing"]
	step_started.emit(i)


func _duration(s: Dictionary) -> float:
	if s.get("test", false):
		return TEST_TIME
	match s["do"]:
		"andar":
			return BUMP_TIME if s["bump"] else STEP_TIME
		"virar":
			return TURN_TIME
	return PICK_TIME


func _process(delta: float) -> void:
	if not _playing or _index < 0 or _index >= _steps.size():
		return
	var s: Dictionary = _steps[_index]
	_t += delta
	var k := clampf(_t / _duration(s), 0.0, 1.0)
	if s["do"] == "andar":
		var dir := Vector2(ProgramSim.DIRS[hero_facing])
		if s["bump"]:
			hero_pos = _from + dir * 0.3 * sin(k * PI)  # encosta e volta
		else:
			hero_pos = _from.lerp(Vector2(s["cell"]), k)
		_walk_frame = 1 + int(k * 2.0) % 2 if k < 1.0 else 0
	queue_redraw()
	if k >= 1.0:
		_apply(s)
		if _index + 1 < _steps.size():
			_start(_index + 1)
		else:
			_index = _steps.size()
			_end()


func _apply(s: Dictionary) -> void:
	hero_pos = Vector2(s["cell"])
	hero_facing = s["facing"]
	if s["picked"]:
		keys.erase(s["cell"])
	if s.has("given"):
		given = s["given"].duplicate()


func _end() -> void:
	_playing = false
	_walk_frame = 0
	queue_redraw()
	finished.emit()


func _draw() -> void:
	if scenario.is_empty():
		return
	var size: Vector2i = scenario["size"]
	var t := TILE * scale_factor
	for y in size.y:
		for x in size.x:
			var at := Rect2(Vector2(x, y) * t, Vector2(t, t))
			_tile(at, TileCatalog.atlas_of("grass"))
			var c := Vector2i(x, y)
			if scenario["walls"].has(c) and not c in scenario.get("npcs", []):
				_tile(at, TileCatalog.atlas_of("tree"))
	if scenario["goal"] != Vector2i(-1, -1):
		_tile(Rect2(Vector2(scenario["goal"]) * t, Vector2(t, t)), GOAL_ATLAS)
	for m: Vector2i in scenario.get("coins", []):
		_tile(Rect2(Vector2(m) * t, Vector2(t, t)), COIN_ATLAS)
	for k: Vector2i in keys:
		_tile(Rect2(Vector2(k) * t, Vector2(t, t)), KEY_ATLAS)
	var frames: Array = _hero_frames.get(hero_facing, _hero_frames["down"])
	draw_texture_rect(frames[_walk_frame], Rect2(hero_pos * t, Vector2(t, t)), false)
	_draw_queue(t)


func _tile(at: Rect2, atlas: Vector2i) -> void:
	draw_texture_rect_region(_town, at, Rect2(Vector2(atlas) * TILE, Vector2(TILE, TILE)))


## A fila (8c): cada NPC com "recebido/pedido" numa etiqueta escura em cima.
func _draw_queue(t: float) -> void:
	var npcs: Array = scenario.get("npcs", [])
	var font := get_theme_default_font()
	var fs := maxi(COUNT_FONT_SIZE, int(COUNT_FONT_SIZE * scale_factor / 2.0))
	for i in npcs.size():
		var at := Rect2(Vector2(npcs[i]) * t, Vector2(t, t))
		var atlas: Vector2i = NPC_ATLAS[i % NPC_ATLAS.size()]
		draw_texture_rect_region(_dungeon, at, Rect2(Vector2(atlas) * TILE, Vector2(TILE, TILE)))
		var text := "%d/%d" % [int(given[i]) if i < given.size() else 0, int(scenario["list"][i])]
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var box := Rect2(at.position.x + (t - w) / 2.0 - 1, at.position.y, w + 2, fs + 1)
		draw_rect(box, Color(0, 0, 0, 0.7))
		var done := i < given.size() and int(given[i]) == int(scenario["list"][i])
		draw_string(font, Vector2(box.position.x + 1, box.position.y + fs - 1), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, fs, SyntaxTheme.color_of(SyntaxTokenizer.STRING) if done else SyntaxTheme.DEFAULT)
