class_name CharacterFrames
extends RefCounted
## Animações de personagem a partir da folha 48x64 de tools/art/make-character.ps1:
## colunas = parado, passo A, passo B; linhas = baixo, cima, esquerda, direita.

const FRAME := 16
const SHEET_PATH := "res://assets/art/characters/%s.png"


static func sheet_path(sprite_id: String) -> String:
	return SHEET_PATH % sprite_id


static func build(sheet: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for row in MovementMath.FACING_NAMES.size():
		var dir_name: String = MovementMath.FACING_NAMES[row]
		var idle := "idle_" + dir_name
		var walk := "walk_" + dir_name
		frames.add_animation(idle)
		frames.add_frame(idle, frame(sheet, 0, row))
		frames.add_animation(walk)
		frames.set_animation_speed(walk, 8.0)
		for col in [1, 0, 2, 0]:
			frames.add_frame(walk, frame(sheet, col, row))
	return frames


static func frame(sheet: Texture2D, col: int, row: int) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = sheet
	t.region = Rect2(col * FRAME, row * FRAME, FRAME, FRAME)
	return t


## Retrato para a caixa de diálogo: cabeça do quadro "parado, de frente".
static func portrait(sheet: Texture2D) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = sheet
	t.region = Rect2(2, 1, 12, 10)
	return t
