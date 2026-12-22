extends Control
## Tela inicial provisória: nome, versão e acesso ao spike de plataformas.


func _ready() -> void:
	%Version.text = "v%s · Godot %s" % [
		ProjectSettings.get_setting("application/config/version"),
		Engine.get_version_info().string,
	]
	%Start.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/spike/spike.tscn"))
	%Start.grab_focus()
