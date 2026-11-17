class_name Level
extends Node3D

# =======
# LEVEL LOGIC
# Handles all the levels, in here. The levels all need the spikes, lasers, camera, and player handled
# identically. The other realm and gravity flipping is also handled here as well.
# =========

# set the scenes for the following here as PackedScenes
@export var player_scene: PackedScene
@export var laser_emitter_scene: PackedScene
@export var timed_spike_scene: PackedScene

# the presets for the lazers
const LASER_PRESETS := {
	&"LazerBlock":       {"off_time": 0.0},
	&"LazerBlockTimed":  {"on_time": 2.0, "off_time": 1.0},
	&"LazerBlockTimedB": {"on_time": 2.0, "off_time": 1.0, "start_offset": 1.5},
}
# and the the presets for the TIMED spikes; regular spikes are just generic blocks 
const SPIKE_PRESETS := {
	&"SpikeTimed":  {"up_time": 1.5, "down_time": 1.5},
	&"SpikeTimedB": {"up_time": 1.5, "down_time": 1.5, "start_offset": 1.5},
}

# idk why we have both but here we are
@onready var floor_map: GridMap = $Floor
@onready var main_map: GridMap = $Floor
@onready var realm_map: GridMap = get_node_or_null("RealmFloor")

# set the two environments
@onready var world_env: WorldEnvironment = $WorldEnvironment
@export var realm_env: Environment
# are we in the regular realm or the shadow realm?
signal realm_changed(in_realm: bool)
var in_realm := false
var _base_env: Environment

var _ceiling_a := 0.0

@onready var spawn: Marker3D = $PlayerSpawn
@export var spawn_player := true

# the realm is at -10 in the y-axis
@export var realm_cell_offset := Vector3i(0, -10, 0)
# the minimum y-axis limit is -20
@export var min_y := -20
# maximum y-axis limit is 20
@export var max_y := 20

@export var is_tutorial := false
@export var allow_reload := true   # the HUD reads this

var _bounds := {}   # GridMap -> AABB, cached


# _ready
func _ready() -> void:
	var ys := []
	for c in realm_map.get_used_cells():
		if c.y not in ys: ys.append(c.y)
	print("realm y rows: ", ys)

	_base_env = world_env.environment.duplicate()
	world_env.environment = _base_env.duplicate()    # never mutate the shared .tres
	
	SettingsManager.apply_to_env(world_env.environment)
	if realm_env == null:
		realm_env = EnvBuilder.make(Color("#15171c"), 0.35, 0.02)
	
	if realm_map:
		realm_map.visible = false
	_spawn_props() 
	if not spawn_player:
		return
	var player = player_scene.instantiate()
	player.level = self
	add_child(player)
	player.global_position = spawn.global_position
	
	var s := LevelManager.pending_state
	if not s.is_empty():
		LevelManager.pending_state = {}
		if s.get("in_realm", false) and realm_map:
			await toggle_realm()
		var cell: Vector3i = str_to_var(s.cell)
		player.global_position = floor_map.to_global(floor_map.map_to_local(cell))
		player.global_basis = str_to_var(s.basis)
		player.grav = str_to_var(s.grav)

	
# _enter_tree
func _enter_tree() -> void:
	add_to_group("Level")

# _cell_shift
func _cell_shift() -> Vector3i:
	return realm_cell_offset if not in_realm else -realm_cell_offset

# set_flipped
func set_flipped(f: bool) -> void:
	var tw := create_tween()
	tw.tween_method(_set_ceiling_alpha, _ceiling_a, 1.0 if f else 0.0, 0.5)

# _set_ceiling_alpha
func _set_ceiling_alpha(v: float) -> void:
	_ceiling_a = v
	RenderingServer.global_shader_parameter_set("ceiling_alpha", v)

# can_toggle_realm
# can the player enter the other realm?
func can_toggle_realm(cell: Vector3i, grav: Vector3i) -> bool:
	if realm_map == null:
		return false
	var t := main_map if in_realm else realm_map
	var dest := cell + _cell_shift()
	var here := _item_name(t.get_cell_item(dest), t)
	var under := _item_name(t.get_cell_item(dest + grav), t)
	print("portal: dest=", dest, " here='", here, "' under='", under, "'")
	if here != &"" and not TileRules.get_rule(here).get("passable", false):
		return false
	return under != &""

# toggle_realm
# toggle the current realm
func toggle_realm(player: Node3D = null) -> void:
	if realm_map == null:
		return
	var world_shift := Vector3(_cell_shift()) * main_map.cell_size   # compute before flipping in_realm
	in_realm = not in_realm
	if player:
		player.global_position += world_shift

	floor_map = realm_map if in_realm else main_map
	main_map.visible = not in_realm
	realm_map.visible = in_realm

	for b in get_tree().get_nodes_in_group("bubbles"):
		b.visible = not in_realm
		b.set_deferred("monitoring", not in_realm)
	realm_changed.emit(in_realm)

	var tw := create_tween()
	var from := 0.0 if in_realm else 1.0
	tw.tween_method(_blend_env, from, 1.0 - from, 0.4)
	await tw.finished

# _blend_env
# change the environment based on the realm
func _blend_env(t: float) -> void:
	var e := world_env.environment
	if e == null or _base_env == null or realm_env == null:
		return
	e.background_color = _base_env.background_color.lerp(realm_env.background_color, t)
	e.ambient_light_color = _base_env.ambient_light_color.lerp(realm_env.ambient_light_color, t)
	e.ambient_light_energy = lerpf(_base_env.ambient_light_energy, realm_env.ambient_light_energy, t)
	e.fog_light_color = _base_env.fog_light_color.lerp(realm_env.fog_light_color, t)

# _item_name
# what's the name of the item on the grid map?
func _item_name(id: int, map: GridMap = null) -> StringName:
	var m := map if map else floor_map
	if id == GridMap.INVALID_CELL_ITEM or m.mesh_library.get_item_list().find(id) == -1:
		return &""
	return StringName(m.mesh_library.get_item_name(id))

# tile_name
# return the tile name
func tile_name(cell: Vector3i) -> StringName:
	return _item_name(floor_map.get_cell_item(cell))

# cube_cell
func cube_cell(world_pos: Vector3) -> Vector3i:
	return floor_map.local_to_map(floor_map.to_local(world_pos))

# is_void
# is the block invalid?
func is_void(cell: Vector3i) -> bool:
	return tile_name(cell) == &""   

# has_support
func has_support(cell: Vector3i, grav: Vector3i) -> bool:
	return not is_void(cell + grav)

# blocks
# does the block, block?
func blocks(cell: Vector3i) -> bool:
	if is_void(cell):
		return false
	return not get_rule(cell).get("passable", false)

# in_bounds
# make sure that the user is in the y-axis bounds
# otherwise, they die.
func in_bounds(cell: Vector3i) -> bool:
	return cell.y >= min_y and cell.y <= max_y

# _spawn_props
# spawn the spikes and the lazers!
func _spawn_props() -> void:
	var holder := Node3D.new()
	holder.name = "Props"
	add_child(holder)
	for m: GridMap in [main_map, realm_map]:
		if m == null:
			continue
		var is_realm := (m == realm_map)
		var floor_row := -1 + (realm_cell_offset.y if is_realm else 0)
		for cell in m.get_used_cells():
			var n := _item_name(m.get_cell_item(cell), m)
			var pos := m.to_global(m.map_to_local(cell))
			var basis := m.get_cell_item_basis(cell)
			if LASER_PRESETS.has(n) and laser_emitter_scene:
				if cell.y == floor_row:
					pos += Vector3.UP * m.cell_size.y
				var e := laser_emitter_scene.instantiate() as LaserEmitter
				e.realm = is_realm
				e.configure(LASER_PRESETS[n])
				e.transform = Transform3D(basis, pos)
				holder.add_child(e)
			elif SPIKE_PRESETS.has(n) and timed_spike_scene:
				var s := timed_spike_scene.instantiate() as TimedSpike
				s.realm = is_realm
				s.cell = cell
				s.configure(SPIKE_PRESETS[n])
				s.transform = Transform3D(basis, pos)
				holder.add_child(s)

# spike_kills
func spike_kills(cell_below: Vector3i, grav: Vector3i) -> bool:
	for s: TimedSpike in get_tree().get_nodes_in_group("TimedSpikes"):
		if s.visible and s.kills(cell_below, grav):
			return true
	return false

# is_deadly_top
# 
func is_deadly_top(cell_below: Vector3i, grav: Vector3i) -> bool:
	if not get_rule(cell_below).get("deadly_top", false):
		return false
	var up := Vector3i((floor_map.get_cell_item_basis(cell_below) * Vector3.UP).round())
	return grav == -up    # the cube is resting on the spike's pointy face

# get_rule
# get the rules for the tilemap and apply them as such for each cell
func get_rule(cell: Vector3i) -> Dictionary:
	return TileRules.get_rule(tile_name(cell))

# _compute_bounds
#
func _compute_bounds(m: GridMap) -> AABB:
	var cells := m.get_used_cells()
	if cells.is_empty():
		return AABB()
	var box := AABB(m.to_global(m.map_to_local(cells[0])), Vector3.ZERO)
	for c in cells:
		box = box.expand(m.to_global(m.map_to_local(c)))
	return box

# active_bounds
#
func active_bounds() -> AABB:
	if not _bounds.has(floor_map):
		_bounds[floor_map] = _compute_bounds(floor_map)
	return _bounds[floor_map]
