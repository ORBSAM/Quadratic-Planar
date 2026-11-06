extends Node

signal start_requested

# =====
# MAIN MENU
# Handles all main menu logic.
# =====

# @export var showcase_scene = PackedScene	  
# e.g. floor_03.tscn, whichever level looks best

# set it as a string, for now
@export_file("*.tscn") var showcase_path := "res://world/levels/Level_01.tscn"

@export var credits_scene: PackedScene
@export var saves_scene: PackedScene
@export var settings_scene: PackedScene

@export var view_size := 16.0          # ortho size; raise to see more of the level
@export var drift := Vector2(1.2, 0.4) # sideways, up/down

@onready var cam: Camera3D = $Showcase/Camera3D
@onready var curtain: ColorRect = $UI/Curtain

var _t := 0.0
var _base_pos: Vector3
var _look_target: Vector3

func _ready() -> void:
	var lvl: Level = load(showcase_path).instantiate()
	lvl.spawn_player = false
	$Showcase.add_child(lvl)

	# Reuse the level's own camera angle, then hide it
	var shot := lvl.get_node_or_null("MenuShot") as Node3D
	if shot:
		cam.global_transform = shot.global_transform
	_base_pos = cam.global_position


	$UI/Buttons/NewGame.pressed.connect(_start)
	$UI/Buttons/Quit.pressed.connect(get_tree().quit)
	
	$UI/Buttons/Credits.pressed.connect(_open.bind(credits_scene))
	$UI/Buttons/Saves.pressed.connect(_open.bind(saves_scene))
	$UI/Buttons/Options.pressed.connect(_open.bind(settings_scene))
	$UI/Buttons/LevelSelect.visible = SettingsManager.game_beaten
	
	ScreenManager.emptied.connect(func() -> void:
		$UI/Buttons.show())

# _process
# handle button physics
func _process(delta: float) -> void:
	_t += delta
	var right := cam.global_basis.x
	var up := cam.global_basis.y
	cam.global_position = _base_pos \
		+ right * sin(_t * 0.15) * drift.x \
		+ up * sin(_t * 0.10) * drift.y

func _open(scene: PackedScene) -> void:
	await ScreenManager.open(scene, &"menu")
	$UI/Buttons.hide()

# _hover
# make the buttons hover
#func _hover(b: Button, on: bool) -> void:
#	var tw := create_tween().set_parallel(true)
#	tw.tween_property(b, "position:x", 16.0 if on else 0.0, 0.15)
#	tw.tween_property(b, "modulate:a", 1.0 if on else 0.6, 0.15)

# _start
# start the button tweening
func _start() -> void:
	var tw := create_tween()
	tw.tween_property(curtain, "color:a", 1.0, 0.4)
	await tw.finished
	start_requested.emit()
