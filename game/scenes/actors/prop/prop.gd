class_name Prop
extends StaticBody2D
## Objeto do mapa que se examina (ex.: a Pedra do Selo). Sólido, com uma área
## que avisa o mundo quando o jogador chega perto (botão "Examinar").
## Montado em código a partir do MapData (props).

signal player_nearby(prop: Prop, near: bool)

const TALK_RADIUS := 20.0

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
	var body := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14, 12)
	body.shape = rect
	body.position = Vector2(0, 2)
	add_child(body)
	var zone := Area2D.new()
	zone.name = "TalkZone"
	zone.collision_layer = 0
	zone.monitorable = false
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = TALK_RADIUS
	shape.shape = circle
	zone.add_child(shape)
	add_child(zone)
	zone.body_entered.connect(func(b: Node2D) -> void:
		if b is Player:
			player_nearby.emit(self, true))
	zone.body_exited.connect(func(b: Node2D) -> void:
		if b is Player:
			player_nearby.emit(self, false))
