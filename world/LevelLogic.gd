class_name Level
extends Node3D

@export var player_scene: PackedScene

@onready var floor_map: GridMap = $Area
@onready var spawn: Marker3D = $PlayerSpawn
const FLOOR_Y := -1


# _ready
func _ready() -> void:
	var player = player_scene.instantiate()
	add_child(player)
	player.global_position = spawn.global_position  # place the marker at (x+0.5, 0.5, z+0.5)
	player.level = self

# floor_cell_at
# floor cell under a given cube-center position
func floor_cell_at(world_pos: Vector3) -> Vector3i:
	var c := floor_map.local_to_map(floor_map.to_local(world_pos))
	return Vector3i(c.x, FLOOR_Y, c.z)

# time_name
func tile_name(cell: Vector3i) -> StringName:
	var id := floor_map.get_cell_item(cell)
	if id == GridMap.INVALID_CELL_ITEM:
		return &""   # void
	return StringName(floor_map.mesh_library.get_item_name(id))

# is_void
func is_void(cell: Vector3i) -> bool:
	return floor_map.get_cell_item(cell) == GridMap.INVALID_CELL_ITEM

# is_blocked
func is_blocked(cell: Vector3i) -> bool:
	# obstacle layer is one cell above the floor layer
	var above := cell + Vector3i.UP
	var id := floor_map.get_cell_item(above)
	if id == GridMap.INVALID_CELL_ITEM:
		return false
	var rule := TileRules.get_rule(StringName(floor_map.mesh_library.get_item_name(id)))
	return rule.get("solid", false)

# get_rule
func get_rule(cell: Vector3i) -> Dictionary:
	return TileRules.get_rule(tile_name(cell))
