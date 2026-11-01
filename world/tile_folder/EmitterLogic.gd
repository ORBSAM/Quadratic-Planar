class_name LaserEmitter
extends Node3D

@export var max_cells := 20
@export var on_time := 2.0
@export var off_time := 1.0     # 0 = always on

@onready var beam: MeshInstance3D = $Lazer
var level: Level
var active := true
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
	_recompute()
	if off_time > 0.0:
		_cycle()

func _cycle() -> void:
	while is_inside_tree():
		active = true;  beam.visible = true
		await get_tree().create_timer(on_time).timeout
		active = false; beam.visible = false
		await get_tree().create_timer(off_time).timeout

func _recompute() -> void:
	var dir := Vector3i((-global_basis.z).round())   # horizontal beams only
	var cell := level.floor_cell_at(global_position)
	hit_cells.clear()
	for i in max_cells:
		cell += dir
		if level.is_blocked(cell):
			break
		hit_cells.append(cell)
	var length := float(hit_cells.size()) + 0.5
	(beam.mesh as CapsuleMesh).height = length
	beam.position = Vector3(0, 0, -length * 0.5)
	print("Laser ", name, " covers ", hit_cells.size(), " cells")

func _physics_process(_delta: float) -> void:
	if not active or level == null:
		return
	var player := get_tree().get_first_node_in_group("Player")
	if player and level.floor_cell_at(player.global_position) in hit_cells:
		player.kill()
