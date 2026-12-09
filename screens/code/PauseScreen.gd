extends Control

# =======
# PAUSE SCREEN
# Handles the pause screen. User can resume, go to options, view saves, or exit
# if they so desire.
# =========

@export var settings_scene: PackedScene
@export var saves_scene: PackedScene

@onready var resumeButton : Button = $VBoxContainer/Resume
@onready var settingsButton : Button = $VBoxContainer/Settings
@onready var savesButton : Button = $VBoxContainer/Saves
@onready var mainMenuButton : Button = $VBoxContainer/MainMenu

func _ready() -> void:
	apply_style()
	resumeButton.pressed.connect(ScreenManager.close)
	settingsButton.pressed.connect(ScreenManager.open.bind(settings_scene, &"game"))
	savesButton.pressed.connect(ScreenManager.open.bind(saves_scene, &"game"))
	mainMenuButton.pressed.connect(GameManager.quit_to_menu)

func apply_style() -> void:
	Keycap.apply(resumeButton)
	Keycap.apply(settingsButton)
	Keycap.apply(savesButton)
	Keycap.apply(mainMenuButton)
