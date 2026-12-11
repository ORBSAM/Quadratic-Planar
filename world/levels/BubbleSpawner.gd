class_name BubbleField
extends Node3D

# =======
# BUBBLE SPAWNER
# Spawn the bubbles within the game world.
# =========

@export var bubble_scene: PackedScene

# minimum bubbles, max bubbles
@export var count_min := 5
@export var count_max := 40
# where can it go?
@export var height_range := Vector2(0.8, 2.5)   # world y
# how big can it get?
@export var scale_range := Vector2(0.6, 1.2)

# the paths for each of the worlds
@export var floor_map_path: NodePath = ^"../Floor"
@export var keep_clear_of: NodePath = ^"../PlayerSpawn"

# _ready
# spawn the bubbles in the overworld and the other realm. does not spawn on the ceiling
func _ready() -> void:
	var gm := get_node_or_null(floor_map_path) as GridMap
	if gm == null:
		gm = get_parent().get_node_or_null("Floor") as GridMap   # fallback by name
	if gm == null:
		push_error("BubbleField: no GridMap found. Set floor_map_path in the inspector.")
		return
	if bubble_scene == null:
		push_error("BubbleField: bubble_scene is not assigned.")
		return
	
	var cells := gm.get_used_cells()
	cells.shuffle()

	var avoid := Vector3i(-999, 0, -999)
	if has_node(keep_clear_of):
		avoid = gm.local_to_map(gm.to_local((get_node(keep_clear_of) as Node3D).global_position))

	var want := randi_range(count_min, count_max)
	var made := 0
	for c in cells:
		if made >= want:
			break
		if c.x == avoid.x and c.z == avoid.z:
			continue
		var b := bubble_scene.instantiate() as Node3D
		var p := gm.to_global(gm.map_to_local(c))
		# Set transform BEFORE add_child, because WorldBubble reads position in @onready
		b.position = to_local(Vector3(p.x, randf_range(height_range.x, height_range.y), p.z))
		b.scale = Vector3.ONE * randf_range(scale_range.x, scale_range.y)
		add_child(b)
		made += 1
