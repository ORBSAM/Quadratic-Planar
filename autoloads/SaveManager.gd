extends Node

# =======
# SAVE MANAGER
# Handles the saves within the game. They're stored within a unique directory.
# and are fetched whenever necessary
# =========

const SLOTS := 6
const DIR := "user://saves/"

# _ready
# get the directory ready
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)

# _path
func _path(i: int) -> String: return DIR + "slot_%d.json" % i

# _icon
func _icon(i: int) -> String: return DIR + "slot_%d.png" % i

# read_slot
func read_slot(i: int) -> Dictionary:
	if not FileAccess.file_exists(_path(i)):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(_path(i)))
	return parsed if parsed is Dictionary else {}

# pick_slot
# when saving, pick an empty slot. otherwise, pick the slot with the oldest timestamp
# and override it.
func pick_slot() -> int:
	# empty slot first, otherwise the oldest timestamp
	var oldest := 0
	var oldest_t := INF
	for i in SLOTS:
		var d := read_slot(i)
		if d.is_empty():
			return i
		if d.timestamp < oldest_t:
			oldest_t = d.timestamp
			oldest = i
	return oldest

# save_game
# save the current state with a timestamp, level index, current cell, basis, the gravity &
# realm state. also grab an icon for show later.
func save_game(player: Node3D, level: Level) -> void:
	var i := pick_slot()
	var data := {
		"timestamp": Time.get_unix_time_from_system(),
		"level_index": LevelManager.index,
		"cell": var_to_str(level.cube_cell(player.global_position)),
		"basis": var_to_str(player.global_basis.orthonormalized()),
		"grav": var_to_str(player.grav),
		"in_realm": level.in_realm,
		"stats": GameManager.get_stats(),   # fill in later
	}
	var f := FileAccess.open(_path(i), FileAccess.WRITE)
	if f == null:
		push_error("Save failed: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(data))
	f.close()

	# icon: grab the frame after it's drawn
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(192, 108, Image.INTERPOLATE_BILINEAR)
	img.save_png(_icon(i))

# load_game
# load the level per the index and the cell stored in the data
func load_game(i: int) -> void:
	var d := read_slot(i)
	if d.is_empty():
		return
	LevelManager.pending_state = d
	LevelManager.load_level(int(d.level_index))

# latest_slot
# fetches the latest slot for the continue button
func latest_slot() -> int:
	var best := -1
	var best_t := -INF
	for i in SLOTS:
		var d := read_slot(i)
		if not d.is_empty() and float(d.timestamp) > best_t:
			best_t = float(d.timestamp)
			best = i
	return best
