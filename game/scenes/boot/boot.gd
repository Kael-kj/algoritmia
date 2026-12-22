extends Control
## Tela inicial provisória: nome, versão, Jogar e o spike de plataformas (teste).


func _ready() -> void:
	%Version.text = "v%s · Godot %s" % [
		ProjectSettings.get_setting("application/config/version"),
		Engine.get_version_info().string,
	]
	%Play.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/world/world.tscn"))
	%Spike.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/spike/spike.tscn"))
	%Play.grab_focus()
