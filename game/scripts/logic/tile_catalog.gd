class_name TileCatalog
extends RefCounted
## Nomes de tiles usados nos mapas → coordenada no atlas do Tiny Town
## (assets/art/kenney_tiny_town/tilemap_packed.png, 16 px, sem espaçamento)
## e se o tile bloqueia o movimento.

const TILE_SIZE := 16
const ATLAS_PATH := "res://assets/art/kenney_tiny_town/tilemap_packed.png"

const TILES := {
	# chão
	"grass": {"atlas": Vector2i(0, 0), "solid": false},
	"grass_flowers": {"atlas": Vector2i(2, 0), "solid": false},
	"grass_sprout": {"atlas": Vector2i(1, 0), "solid": false},
	"path": {"atlas": Vector2i(1, 2), "solid": false},
	"floor": {"atlas": Vector2i(1, 9), "solid": false},
	# natureza
	"tree": {"atlas": Vector2i(4, 2), "solid": true},
	"tree_autumn": {"atlas": Vector2i(3, 2), "solid": true},
	"rocks": {"atlas": Vector2i(7, 3), "solid": true},
	"sign": {"atlas": Vector2i(11, 6), "solid": true},
	"fence": {"atlas": Vector2i(9, 6), "solid": true},
	# casa (telhado vermelho, parede de madeira)
	"roof_top_left": {"atlas": Vector2i(4, 4), "solid": true},
	"roof_top": {"atlas": Vector2i(5, 4), "solid": true},
	"roof_top_right": {"atlas": Vector2i(6, 4), "solid": true},
	"roof_left": {"atlas": Vector2i(4, 5), "solid": true},
	"roof": {"atlas": Vector2i(5, 5), "solid": true},
	"roof_right": {"atlas": Vector2i(6, 5), "solid": true},
	"wall_left": {"atlas": Vector2i(0, 6), "solid": true},
	"wall": {"atlas": Vector2i(1, 6), "solid": true},
	"wall_right": {"atlas": Vector2i(3, 6), "solid": true},
	"window": {"atlas": Vector2i(0, 7), "solid": true},
	"door": {"atlas": Vector2i(1, 7), "solid": false},
}


## Objetos que se examinam (props dos mapas): folha e célula no atlas, 16x16.
const PROPS := {
	"seal_stone": {"sheet": "res://assets/art/kenney_tiny_dungeon/tilemap_packed.png", "atlas": Vector2i(5, 5)},
	"sign": {"sheet": ATLAS_PATH, "atlas": Vector2i(11, 6)},
}


## Textura de um prop (recorte 16x16 da folha).
static func prop_texture(prop_name: String) -> AtlasTexture:
	var p: Dictionary = PROPS[prop_name]
	var t := AtlasTexture.new()
	t.atlas = load(p["sheet"])
	t.region = Rect2(Vector2(p["atlas"] * TILE_SIZE), Vector2.ONE * TILE_SIZE)
	return t


static func has(tile_name: String) -> bool:
	return TILES.has(tile_name)


static func atlas_of(tile_name: String) -> Vector2i:
	return TILES[tile_name]["atlas"]


static func is_solid(tile_name: String) -> bool:
	return TILES[tile_name]["solid"]


## TileSet com um atlas e uma camada de física; tiles sólidos ganham um
## quadrado de colisão do tamanho do tile.
static func build_tileset() -> TileSet:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	tile_set.add_physics_layer()
	var source := TileSetAtlasSource.new()
	source.texture = load(ATLAS_PATH)
	source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	tile_set.add_source(source, 0)
	var h := TILE_SIZE / 2.0
	var square := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	var created := {}
	for tile_name in TILES:
		var coords: Vector2i = TILES[tile_name]["atlas"]
		if created.has(coords):
			continue
		created[coords] = true
		source.create_tile(coords)
		if TILES[tile_name]["solid"]:
			var data := source.get_tile_data(coords, 0)
			data.add_collision_polygon(0)
			data.set_collision_polygon_points(0, 0, square)
	return tile_set
