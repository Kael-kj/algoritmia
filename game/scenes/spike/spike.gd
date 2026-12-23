extends Node2D
## Spike de plataformas (Módulo 1): mede FPS, toque, áudio e teclado virtual
## no Android (APK e Chrome) e no Safari do iPhone. Não é cena do jogo final.

const TILE := 16
const MAP_W := 48
const MAP_H := 30
const SPEED := 70.0

const TOWN_TEX := preload("res://assets/art/kenney_tiny_town/tilemap_packed.png")
const DUNGEON_TEX := preload("res://assets/art/kenney_tiny_dungeon/tilemap_packed.png")
const CONFIRM_SFX := preload("res://assets/audio/kenney_interface_sounds/confirmation_001.ogg")

# Coordenadas no atlas do Tiny Town (tilemap_packed.png, 16 px, sem espaçamento).
const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const PATH := Vector2i(1, 2)
const TREE := Vector2i(4, 2)  # árvore verde com tronco (a 4,0 tem o miolo da cor da grama)
const TREE_AUTUMN := Vector2i(3, 2)
const ROCK := Vector2i(7, 3)
const SOLID := [TREE, TREE_AUTUMN, ROCK]
const HERO_REGION := Rect2(16 * 1, 16 * 7, 16, 16)  # Tiny Dungeon (1,7)

var _player: CharacterBody2D
var _joystick: TouchJoystick
var _fps_label: Label
var _info_label: Label
var _input: LineEdit
var _sfx: AudioStreamPlayer
var _fps_samples: PackedFloat32Array = []
var _sample_timer := 0.0


func _ready() -> void:
	_build_map()
	_build_player()
	_build_ui()
	_info_label.text = _platform_info()


func _physics_process(_delta: float) -> void:
	var dir: Vector2 = _joystick.output
	if dir == Vector2.ZERO:
		dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	_player.velocity = dir * SPEED
	_player.move_and_slide()


func _process(delta: float) -> void:
	_sample_timer += delta
	if _sample_timer < 0.5:
		return
	_sample_timer = 0.0
	_fps_samples.append(Engine.get_frames_per_second())
	if _fps_samples.size() > 20:  # janela de 10 s
		_fps_samples.remove_at(0)
	var lowest := _fps_samples[0]
	for s in _fps_samples:
		lowest = minf(lowest, s)
	_fps_label.text = "FPS %d  (mín. 10 s: %d)" % [Engine.get_frames_per_second(), lowest]
	if OS.has_feature("web"):
		_fps_label.text += "  ·  " + _web_audio_status()


# --- Mapa ---------------------------------------------------------------

func _build_map() -> void:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	tile_set.add_physics_layer()
	var source := TileSetAtlasSource.new()
	source.texture = TOWN_TEX
	source.texture_region_size = Vector2i(TILE, TILE)
	tile_set.add_source(source, 0)
	var h := TILE / 2.0
	var square := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	for coords in GRASS + [PATH] + SOLID:
		source.create_tile(coords)
		if coords in SOLID:
			var data := source.get_tile_data(coords, 0)
			data.add_collision_polygon(0)
			data.set_collision_polygon_points(0, 0, square)

	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = tile_set
	add_child(ground)
	var props := TileMapLayer.new()
	props.name = "Props"
	props.tile_set = tile_set
	add_child(props)

	var rng := RandomNumberGenerator.new()
	rng.seed = 42  # mapa igual em todo aparelho, para comparar FPS
	for y in MAP_H:
		for x in MAP_W:
			var cell := Vector2i(x, y)
			var on_path := y == MAP_H / 2 or x == MAP_W / 2
			if on_path:
				ground.set_cell(cell, 0, PATH)
			else:
				ground.set_cell(cell, 0, GRASS[0] if rng.randf() < 0.8 else GRASS[rng.randi_range(1, 2)])
			var border := x == 0 or y == 0 or x == MAP_W - 1 or y == MAP_H - 1
			if border:
				props.set_cell(cell, 0, TREE)
			elif not on_path and rng.randf() < 0.07 and cell.distance_to(Vector2i(MAP_W / 2, MAP_H / 2)) > 3:
				var r := rng.randf()
				props.set_cell(cell, 0, TREE if r < 0.6 else (TREE_AUTUMN if r < 0.85 else ROCK))


# --- Personagem -----------------------------------------------------------

func _build_player() -> void:
	_player = CharacterBody2D.new()
	_player.name = "Player"
	_player.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_player.position = Vector2(MAP_W / 2 * TILE + TILE / 2.0, MAP_H / 2 * TILE + TILE / 2.0)
	var sprite := Sprite2D.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = DUNGEON_TEX
	atlas.region = HERO_REGION
	sprite.texture = atlas
	_player.add_child(sprite)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5.0
	shape.shape = circle
	shape.position = Vector2(0, 3)
	_player.add_child(shape)
	var cam := Camera2D.new()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = MAP_W * TILE
	cam.limit_bottom = MAP_H * TILE
	cam.position_smoothing_enabled = true
	_player.add_child(cam)
	add_child(_player)


# --- Interface ---------------------------------------------------------

func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)

	_fps_label = _label(root, Vector2(6, 4), 10)
	_info_label = _label(root, Vector2(6, 18), 7)

	var back := Button.new()
	back.text = "Voltar"
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	back.position += Vector2(-6, 4)
	back.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/title/title.tscn"))
	root.add_child(back)

	_joystick = TouchJoystick.new()
	_joystick.custom_minimum_size = Vector2(96, 96)
	_joystick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.size = Vector2(96, 96)
	_joystick.position = Vector2(8, -104)
	root.add_child(_joystick)

	var panel := VBoxContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.position += Vector2(-8, -8)
	panel.custom_minimum_size = Vector2(150, 0)
	root.add_child(panel)

	_input = LineEdit.new()
	_input.placeholder_text = "Toque e digite..."
	_input.virtual_keyboard_enabled = true
	panel.add_child(_input)

	if OS.has_feature("web"):
		var fallback := Button.new()
		fallback.text = "Digitar (fallback)"
		fallback.pressed.connect(_web_prompt)
		panel.add_child(fallback)

	_sfx = AudioStreamPlayer.new()
	_sfx.stream = CONFIRM_SFX
	add_child(_sfx)
	var sound := Button.new()
	sound.text = "Tocar som"
	sound.pressed.connect(_sfx.play)
	panel.add_child(sound)

	if OS.has_feature("web"):
		# Diagnóstico do iOS: toca um bip pela Web Audio, sem passar pelo Godot.
		# Se o bip toca e o "Tocar som" não, o problema está no áudio do Godot;
		# se nenhum toca, é a chave de silencioso ou o desbloqueio do navegador.
		var beep := Button.new()
		beep.text = "Bip (navegador)"
		beep.pressed.connect(_web_beep)
		panel.add_child(beep)


func _label(parent: Control, pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


# texto técnico: início (JavaScript para o JavaScriptBridge)
## Fallback do teclado virtual no navegador: usa o prompt() nativo do
## navegador, que sempre abre o teclado do sistema (inclusive no iOS).
func _web_prompt() -> void:
	var typed = JavaScriptBridge.eval("(function(){try{return window.prompt('Digite um texto:', '') ?? '';}catch(e){return '';}})()", true)
	if typed is String:
		_input.text = typed


## Estado dos AudioContext registrados pelo script de html/head_include
## (export_presets.cfg) e o tipo da sessão de áudio do iOS.
func _web_audio_status() -> String:
	var js := "(function(){var a=window.__algoAudio||[];" \
		+ "var s=a.map(function(c){return c.state;}).join(',')||'nenhum';" \
		+ "var t=navigator.audioSession?navigator.audioSession.type:'n/d';" \
		+ "return 'áudio: '+s+' | sessão: '+t;})()"
	return str(JavaScriptBridge.eval(js, true))


func _web_beep() -> void:
	JavaScriptBridge.eval("(function(){var c=(window.__algoAudio||[])[0];if(!c){return;}" \
		+ "var o=c.createOscillator();var g=c.createGain();g.gain.value=0.2;" \
		+ "o.frequency.value=660;o.connect(g);g.connect(c.destination);" \
		+ "o.start();o.stop(c.currentTime+0.25);})()", true)
# texto técnico: fim


func _platform_info() -> String:
	var lines := PackedStringArray()
	var v := Engine.get_version_info()
	lines.append("Godot %s | %s | %s" % [v.string, OS.get_name(), RenderingServer.get_video_adapter_name()])
	lines.append("Tela %s | Viewport %s" % [DisplayServer.screen_get_size(), get_viewport_rect().size])
	if OS.has_feature("web"):
		var ua = JavaScriptBridge.eval("navigator.userAgent", true)
		lines.append(str(ua).substr(0, 110))
	return "\n".join(lines)
