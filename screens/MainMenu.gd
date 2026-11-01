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
	var game_cam: Camera3D = lvl.get_node("Camera3D")
	cam.global_transform.basis = game_cam.global_transform.basis

	# find the center of the painted tiles
	var gm: GridMap = lvl.get_node("Floor")
	var cells := gm.get_used_cells()
	var box := AABB(gm.map_to_local(cells[0]), Vector3.ZERO)
	for c in cells:
		box = box.expand(gm.map_to_local(c))
	var center := gm.to_global(box.get_center())

	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = view_size
	cam.near = 0.1
	cam.far = 300.0
	# back well away from the level so nothing intersects the near plane
	_base_pos = center - cam.global_basis.z * -60.0 * -1.0
	cam.global_position = _base_pos
	cam.make_current()
	
	for b: Button in $UI/Buttons.get_children().filter(func(n): return n is Button):
		b.mouse_entered.connect(_hover.bind(b, true))
		b.mouse_exited.connect(_hover.bind(b, false))
		b.focus_entered.connect(_hover.bind(b, true))
		b.focus_exited.connect(_hover.bind(b, false))

	$UI/Buttons/NewGame.pressed.connect(_start)
	$UI/Buttons/Quit.pressed.connect(get_tree().quit)
	$UI/Buttons/NewGame.grab_focus()

# _process
# handle button physics
func _process(delta: float) -> void:
	_t += delta
	var right := cam.global_basis.x
	var up := cam.global_basis.y
	cam.global_position = _base_pos \
		+ right * sin(_t * 0.15) * drift.x \
		+ up * sin(_t * 0.10) * drift.y

# _hover
# make the buttons hover
func _hover(b: Button, on: bool) -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(b, "position:x", 16.0 if on else 0.0, 0.15)
	tw.tween_property(b, "modulate:a", 1.0 if on else 0.6, 0.15)

# _start
# start the button tweening
func _start() -> void:
	var tw := create_tween()
	tw.tween_property(curtain, "color:a", 1.0, 0.4)
	await tw.finished
	start_requested.emit()
