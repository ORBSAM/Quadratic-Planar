extends Node

# =========
# LEVEL MANAGER
# Autoload that handles the levels within the game. 
# Has a list of all the valid levels below.
# =========

signal level_changed(number: int, total: int)
signal game_finished

# the list of the implemented levels.
# PoC: 5 levels
# final product: 9 levels + bonus levels
const LEVELS: Array[String] = [
	"res://world/levels/Level_Tutorial.tscn",
	"res://world/levels/Level_01.tscn",
	"res://world/levels/Level_02.tscn",
	"res://world/levels/Level_03.tscn",
	"res://world/levels/Level_04.tscn",
	# "res://world/levels/Level_05.tscn",
	# "res://world/levels/Level_06.tscn",
	# "res://world/levels/Level_07.tscn",
	# "res://world/levels/Level_08.tscn",
	# "res://world/levels/Level_09.tscn"
	# "res://world/levels/Level_10.tscn"
]

var pending_state := {}

var index := 0
var current: Node
var holder: Node
			  
# planned count, for the 06 / 09 counter
const TOTAL_LEVELS := 10    

# register_holder
# 
func register_holder(node: Node) -> void:
	holder = node

# load_level
# find the level per the index in the list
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

# reload_level
# restart the level
func reload_level() -> void:
	load_level(index)

# unload_level
# unload the current level and remove it from the queue
func unload_level() -> void:
	if current:
		current.queue_free()
		current = null

# real_level_number
# don't count the tutorial
func real_level_number() -> int:
	# tutorial doesn't count toward "03 / 09"
	return index   # tutorial = 0, Level_01 = 1

# real_level_total
# get the total, minus the tutorial
func real_level_total() -> int:
	return LEVELS.size() - 1

# next_level
# calculate the next level
func next_level() -> void:
	if index + 1 < LEVELS.size():
		await load_level(index + 1)
	else:
		game_finished.emit()

# is_last_built
# is this the last level?
func is_last_built() -> bool:
	return index + 1 >= LEVELS.size()
