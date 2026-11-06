extends Node

@export var menu_scene: PackedScene
var menu: Node


func _ready() -> void:
	LevelManager.register_holder($LevelHolder)
	show_menu()

func show_menu() -> void:
	GameManager.enter_menu()
	$PlayerGUI/CanvasLayer.visible = false
	menu = menu_scene.instantiate()
	add_child(menu)
	menu.start_requested.connect(func() -> void:
		leave_menu()
		GameManager.start_game()
		LevelManager.load_level(0))

func leave_menu() -> void:
	if menu:
		menu.queue_free()
		menu = null
	$PlayerGUI/CanvasLayer.visible = true
