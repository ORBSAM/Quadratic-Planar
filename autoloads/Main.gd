extends Node

@export var menu_scene: PackedScene

func _ready() -> void:
	LevelManager.register_holder($LevelHolder)
	_show_menu()

func _show_menu() -> void:
	GameManager.enter_menu()
	$UI.visible = false                      # hide HUD while in the menu
	var menu := menu_scene.instantiate()
	add_child(menu)
	menu.start_requested.connect(func() -> void:
		menu.queue_free()
		$UI.visible = true
		GameManager.start_game()
		LevelManager.load_level(0))
