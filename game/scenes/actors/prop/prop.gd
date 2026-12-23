class_name Prop
extends Node2D
## Objeto do mapa que se examina (ex.: a Pedra do Selo). Ocupa o próprio tile
## (o MapData o marca como sólido); o jogador examina apertando A de frente
## para ele (Módulo 6). Montado em código a partir do MapData (props).

var prop_id: String = ""
var dialogue_id: String = ""


## [param data]: {"id", "sprite", "cell", "dialogue"} já validado pelo MapData.
func setup(data: Dictionary) -> void:
	prop_id = data["id"]
	dialogue_id = data["dialogue"]
	name = "Prop_" + prop_id
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = TileCatalog.prop_texture(data["sprite"])
	add_child(sprite)
