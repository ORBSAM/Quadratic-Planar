class_name Level
extends Node3D

@export var player_scene: PackedScene
@export var laser_emitter_scene: PackedScene

@onready var floor_map: GridMap = $Floor
@onready var spawn: Marker3D = $PlayerSpawn
@export var spawn_player := true
const FLOOR_Y := -1

@export var is_tutorial := false
@export var allow_reload := true   # the HUD reads this


# _ready
func _ready() -> void:
	_spawn_lasers() 
	if not spawn_player:
		return
	var player = player_scene.instantiate()
	add_child(player)
	player.global_position = spawn.global_position  # place the marker at (x+0.5, 0.5, z+0.5)
	player.level = self
	
# _enter_tree
func _enter_tree() -> void:
	add_to_group("Level")

# floor_cell_at
# floor cell under a given cube-center position
func floor_cell_at(world_pos: Vector3) -> Vector3i:
	var c := floor_map.local_to_map(floor_map.to_local(world_pos))
	return Vector3i(c.x, FLOOR_Y, c.z)

# _item_name
func _item_name(id: int) -> StringName:
	if id == GridMap.INVALID_CELL_ITEM:
		return &""
	if floor_map.mesh_library.get_item_list().find(id) == -1:
		return &""   # stale ID from an old MeshLibrary export
	return StringName(floor_map.mesh_library.get_item_name(id))

# tile_name
func tile_name(cell: Vector3i) -> StringName:
	return _item_name(floor_map.get_cell_item(cell))

# is_void
func is_void(cell: Vector3i) -> bool:
	return floor_map.get_cell_item(cell) == GridMap.INVALID_CELL_ITEM

# _spawn_lasers
func _spawn_lasers() -> void:
	if laser_emitter_scene == null:
		return
	var holder := Node3D.new()
	holder.name = "Lasers"
	add_child(holder)
	for cell in floor_map.get_used_cells():
		if _item_name(floor_map.get_cell_item(cell)) != &"LazerBlock":
			continue
		var emitter := laser_emitter_scene.instantiate() as LaserEmitter
		emitter.transform = Transform3D(
			floor_map.get_cell_item_basis(cell),
			floor_map.to_global(floor_map.map_to_local(cell)))
		holder.add_child(emitter)

# is_blocked
func is_blocked(cell: Vector3i) -> bool:
	var id := floor_map.get_cell_item(cell + Vector3i.UP)
	return TileRules.get_rule(_item_name(id)).get("solid", false)

# get_rule
func get_rule(cell: Vector3i) -> Dictionary:
	return TileRules.get_rule(tile_name(cell))
