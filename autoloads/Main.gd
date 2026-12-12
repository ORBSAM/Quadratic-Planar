extends Node

# =======
# MAIN
# Handles all starting logic, and some menu navigation. Helpful for menu tracking, especially
# when the game is paused.
# =========

@export var menu_scene: PackedScene
var menu: Node

# _ready
# start the level manager
func _ready() -> void:
	LevelManager.register_holder($LevelHolder)
	show_menu()

# show_menu
# show the main menu
func show_menu() -> void:
	# called elsewhere
	# AudioManager.play_music(&"menu")
	GameManager.enter_menu()
	$PlayerGUI/CanvasLayer.visible = false
	menu = menu_scene.instantiate()
	add_child(menu)
	menu.start_requested.connect(func() -> void:
		leave_menu()
		GameManager.start_game()
		# reset all run stats	
		GameManager.reset_run_stats() 
		# stop all other sounds
		AudioManager.stop_music()
		# play level music
		AudioManager.play_music(&"level")
		LevelManager.load_level(0))

# leave_menu
# when the player leaves a menu
func leave_menu() -> void:
	if menu:
		menu._leaving = true
		menu.queue_free()
		menu = null
	$PlayerGUI/CanvasLayer.visible = true
