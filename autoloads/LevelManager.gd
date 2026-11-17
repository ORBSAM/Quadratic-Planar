extends Node

signal level_changed(number: int, total: int)
signal game_finished

const LEVELS: Array[String] = [
	"res://world/levels/Level_Tutorial.tscn",
	"res://world/levels/Level_01.tscn",
	"res://world/levels/Level_02.tscn",
	"res://world/levels/Level_03.tscn",
	"res://world/levels/Level_04.tscn",
	"res://world/levels/Level_05.tscn",
	"res://world/levels/Level_06.tscn"
]

var pending_state := {}

var index := 0
var current: Node
var holder: Node
			  
# planned count, for the 06 / 09 counter
const TOTAL_LEVELS := 9    
# set false once 7-9 exist
const POC_END := true

func register_holder(node: Node) -> void:
	holder = node

func load_level(i: int) -> void:
	# fallback so you can still press F6 on a single level while testing
	if holder == null:
		get_tree().reload_current_scene()
		return
	index = i
	if current:
		current.queue_free()
		await current.tree_exited
	current = load(LEVELS[index]).instantiate()
	var current_level: Level
	holder.add_child(current)
	level_changed.emit(index + 1, LEVELS.size())

func reload_level() -> void:
	load_level(index)

func unload_level() -> void:
	if current:
		current.queue_free()
		current = null

func real_level_number() -> int:
	# tutorial doesn't count toward "03 / 09"
	return index   # tutorial = 0, Level_01 = 1

func real_level_total() -> int:
	return LEVELS.size() - 1

func next_level() -> void:
	if index + 1 < LEVELS.size():
		await load_level(index + 1)
	else:
		game_finished.emit()

func is_last_built() -> bool:
	return index + 1 >= LEVELS.size()
