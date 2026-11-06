extends Control

@export var settings_scene: PackedScene
@export var saves_scene: PackedScene

func _ready() -> void:
	$VBoxContainer/Resume.pressed.connect(ScreenManager.close)
	$VBoxContainer/Settings.pressed.connect(ScreenManager.open.bind(settings_scene, &"game"))
	$VBoxContainer/Saves.pressed.connect(ScreenManager.open.bind(saves_scene, &"game"))
	$VBoxContainer/MainMenu.pressed.connect(GameManager.quit_to_menu)
