extends Node

@export var menu_scene: PackedScene
var menu: Node


func _ready() -> void:
	LevelManager.register_holder($LevelHolder)
	show_menu()

func show_menu() -> void:
	AudioManager.play_music(&"menu")
	GameManager.enter_menu()
	$PlayerGUI/CanvasLayer.visible = false
	menu = menu_scene.instantiate()
	add_child(menu)
	menu.start_requested.connect(func() -> void:
		leave_menu()
		GameManager.start_game()
		# stop all other sounds
		AudioManager.stop_music()
		# play level music
		AudioManager.play_music(&"level")
		LevelManager.load_level(0))

func leave_menu() -> void:
	if menu:
		menu.queue_free()
		menu = null
	$PlayerGUI/CanvasLayer.visible = true
