extends Node

const SLOTS := 6
const DIR := "user://saves/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)

func _path(i: int) -> String: return DIR + "slot_%d.json" % i
func _icon(i: int) -> String: return DIR + "slot_%d.png" % i

func read_slot(i: int) -> Dictionary:
	if not FileAccess.file_exists(_path(i)):
		return {}
	return JSON.parse_string(FileAccess.get_file_as_string(_path(i))) as Dictionary

func pick_slot() -> int:
	# Empty slot first, otherwise the oldest timestamp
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

func save_game(player: Node3D, level: Level) -> void:
	var i := pick_slot()
	var data := {
		"timestamp": Time.get_unix_time_from_system(),
		"level_index": LevelManager.index,
		"cell": var_to_str(level.floor_cell_at(player.global_position)),
		"basis": var_to_str(player.global_basis.orthonormalized()),
		"popped_bubbles": [],   # fill in later
	}
	FileAccess.open(_path(i), FileAccess.WRITE).store_string(JSON.stringify(data))

	# Icon: grab the frame *after* it's drawn
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(192, 108, Image.INTERPOLATE_BILINEAR)
	img.save_png(_icon(i))

func load_game(i: int) -> void:
	var d := read_slot(i)
	if d.is_empty():
		return
	LevelManager.pending_state = d
	LevelManager.load_level(int(d.level_index))
