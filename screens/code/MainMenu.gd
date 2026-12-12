extends Node

signal start_requested

# =====
# MAIN MENU
# Handles all main menu logic.
# =====

# @export var showcase_scene = PackedScene	  
# e.g. floor_03.tscn, whichever level looks best

# set it as a string, for now
@export_file("*.tscn") var showcase_path := "res://world/levels/Level_04.tscn"

# the various screen scenes
@export var credits_scene: PackedScene
@export var saves_scene: PackedScene
@export var settings_scene: PackedScene
@export var level_select_scene: PackedScene

# store the last level being showcased
static var _last_showcase := ""

@export var view_size := 16.0          # ortho size; raise to see more of the level
@export var drift := Vector2(1.2, 0.4) # sideways, up/down

@onready var cam: Camera3D = $Showcase/Camera3D
@onready var curtain: ColorRect = $UI/Curtain

var _t := 0.0
var _base_pos: Vector3
var _look_target: Vector3

var _leaving := false


# _refresh_buttons
# refresh the buttons to see if the game has been beaten
func _refresh_buttons() -> void:
	# only if the game's beaten, then does the level select appear
	$UI/Buttons/LevelSelect.visible = SettingsManager.game_beaten
	# continue works if there's a save
	$UI/Buttons/Continue.visible = SaveManager.latest_slot() != -1

# _ready
# start the main menu. especially the showcase camera.
func _ready() -> void:
	var path := _pick_showcase()
	_last_showcase = path
	var lvl: Level = load(path).instantiate()
	lvl.spawn_player = false
	$Showcase.add_child(lvl)

	# reuse the level's own camera angle, then hide it
	var game_cam := lvl.get_node_or_null("Camera3D") as Camera3D
	if game_cam:
		game_cam.current = false

	var shot := lvl.get_node_or_null("MenuShot") as Node3D
	if shot:
		cam.global_transform = shot.global_transform
	_base_pos = cam.global_position

	# the menu is leaving the tree, so it must stop reclaiming the camera
	tree_exiting.connect(func() -> void: _leaving = true)

	# wire up the buttons
	$UI/Buttons/NewGame.pressed.connect(_start)
	$UI/Buttons/Quit.pressed.connect(get_tree().quit)
	$UI/Buttons/Continue.pressed.connect(func() -> void:
		var i := SaveManager.latest_slot()
		if i != -1:
			GameManager.load_slot(i))
	$UI/Buttons/Credits.pressed.connect(_open.bind(credits_scene))
	$UI/Buttons/Saves.pressed.connect(_open.bind(saves_scene))
	$UI/Buttons/Options.pressed.connect(_open.bind(settings_scene))
	$UI/Buttons/LevelSelect.pressed.connect(_open.bind(level_select_scene))
	
	# refresh every so often to check if the game's beaten
	# so that the level select button can be shown
	_refresh_buttons()
	
	ScreenManager.emptied.connect(func() -> void:
		$UI/Buttons.show()
		_refresh_buttons())
	
	cam.make_current()
	await get_tree().process_frame
	await get_tree().process_frame
	# if we're not leaving the main menu, then don't reset the camera
	if is_instance_valid(cam) and is_inside_tree() and not _leaving:
		cam.make_current()

# _process
# handle button physics
func _process(delta: float) -> void:
	_t += delta
	var right := cam.global_basis.x
	var up := cam.global_basis.y
	cam.global_position = _base_pos \
		+ right * sin(_t * 0.15) * drift.x \
		+ up * sin(_t * 0.10) * drift.y

# _open
# when the main menu opens a scene, hide everything
func _open(scene: PackedScene) -> void:
	await ScreenManager.open(scene, &"menu")
	$UI/Buttons.hide()

# _start
# start a brand new game
func _start() -> void:
	_leaving = true
	
	var tw := create_tween()
	tw.tween_property(curtain, "color:a", 1.0, 0.4)
	await tw.finished
	
	GameManager.reset_run_stats()
	start_requested.emit()

# _pick_showcase
# pick the showcase for the background
func _pick_showcase() -> String:
	var levels: Array = LevelManager.LEVELS

	# either it's the player's most recent save
	var slot := SaveManager.latest_slot()
	if slot != -1:
		var idx := int(SaveManager.read_slot(slot).get("level_index", -1))
		if idx >= 0 and idx < levels.size():
			return levels[idx]

	# or, random, skipping the tutorial and the last level shown
	var pool: Array = levels.slice(1) if levels.size() > 1 else levels.duplicate()
	var fresh := pool.filter(func(p: String) -> bool: return p != _last_showcase)
	if not fresh.is_empty():
		pool = fresh
	return pool.pick_random() if not pool.is_empty() else showcase_path
