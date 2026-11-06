class_name LaserEmitter
extends Node3D

@export var max_cells := 20
@export var on_time := 2.0
@export var off_time := 1.0     # 0 = always on
@export var realm := false

@onready var beam: MeshInstance3D = $Lazer
var level: Level
var active := true
var full_length := 0.0
var hit_cells: Array[Vector3i] = []

func _ready() -> void:
	add_to_group("Lazers")
	level = get_tree().get_first_node_in_group("Level") as Level
	if level == null:
		push_error("LaserEmitter: no node in group 'Level'")
		return
	if not level.is_node_ready():
		await level.ready
	beam.mesh = beam.mesh.duplicate()   # otherwise every emitter shares one cylinder height
	
	level.realm_changed.connect(_on_realm_changed)
	_on_realm_changed(level.in_realm)

	if off_time > 0.0:
		_cycle()

func _cycle() -> void:
	while is_inside_tree():
		active = true;  beam.visible = true
		await get_tree().create_timer(on_time).timeout
		active = false; beam.visible = false
		await get_tree().create_timer(off_time).timeout

func _on_realm_changed(_r: bool) -> void:
	visible = (realm == level.in_realm)
	if visible:
		_recompute()    # floor_map has swapped, so it sees the right tiles

func _recompute() -> void:
	print("Laser ", name, " cell=", level.cube_cell(global_position), " covers ", hit_cells.size())
	
	var dir := Vector3i((-global_basis.z).round())
	var cell := level.cube_cell(global_position)   # see section 3
	hit_cells.clear()
	for i in max_cells:
		cell += dir
		if level.blocks(cell):
			break
		hit_cells.append(cell)
	full_length = float(hit_cells.size()) + 0.5
	_set_length(full_length)

func _set_length(length: float) -> void:
	(beam.mesh as CapsuleMesh).height = length
	beam.position = Vector3(0, 0, -length * 0.5)

func _physics_process(_delta: float) -> void:
	if not visible or level == null:
		return
	var length := full_length
	var player := get_tree().get_first_node_in_group("Player") as Node3D
	if active and player and level.cube_cell(player.global_position) in hit_cells:
		# End the beam on the cube's near face (smooth, even mid-roll)
		var d := (player.global_position - global_position).dot(-global_basis.z)
		length = clampf(d - 0.5, 0.2, full_length)
		player.kill()
	_set_length(length)
