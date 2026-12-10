extends Node

# =======
# GAME MANAGER
# Handles the game. Separate from main, which handles everything as a blanket safety
# net. Primarily focused on handling the game's current state.
# =========

signal state_changed(new_state: State)
enum State { MENU, PLAYING, DEAD, COMPLETE, PAUSED }

signal bubbles_changed(total: int)


var state := State.PLAYING
const PAUSE_SCREEN := preload("res://screens/PauseScreen.tscn")
const WIN_SCREEN := preload("res://screens/GameWin.tscn")


# stats to track
var run_time := 0.0
var resets := 0
var moves := 0
var _run_done := false
var bubbles := 0            # banked: popped in levels you finished
var _pending_bubbles := 0   # popped in the current attempt

# _ready
# make sure that everything's ready, and connect the game to the screen manager
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ScreenManager.emptied.connect(_on_screens_emptied)   # still receive input while paused

# _process
# handle the ticking run time of the state
func _process(delta: float) -> void:
	if state == State.PLAYING:
		run_time += delta

# _unhandled_input
# make sure that the screen manager handles the escape button when the game's paused
func _unhandled_input(event: InputEvent) -> void:
	if ScreenManager.is_open():
		return                      # screenmanager owns the escape button when the pause screen is active
	if event.is_action_pressed("Restart"):
		request_reload()
	elif event.is_action_pressed("ui_cancel"):
		pause()

# restart
# used by death/falling: always resets
func restart() -> void:
	if state == State.MENU:
		return
	get_tree().paused = false
	_set_state(State.PLAYING)
	# reset pending bubbles
	_pending_bubbles = 0
	LevelManager.reload_level()

# request_reload
# ensure that the level CAN reload
func request_reload() -> void:
	var lvl := LevelManager.current as Level
	if lvl and not lvl.allow_reload:
		return
	restart()

# pause
# pause the game; set the state to paused and make sure that the pause screen
# is opened
func pause() -> void:
	print("pause(): state=", state, " open=", ScreenManager.is_open(), " paused=", get_tree().paused)
	if state != State.PLAYING or ScreenManager.is_open():
		return
	_set_state(State.PAUSED)
	ScreenManager.open(PAUSE_SCREEN, &"game")
	AudioManager.set_muffled(true)

	get_tree().paused = true

# _on_screen_emptied
# unpause, and make sure that the game's in the playing state
func _on_screens_emptied() -> void:
	# unconditional, so it can never stay stuck
	get_tree().paused = false
	AudioManager.set_muffled(false)
	if state == State.COMPLETE and _run_done:
		quit_to_menu()
		return
	if state == State.PAUSED:
		_set_state(State.PLAYING)

# quit_to_menu
# unpause the game, and go to the main menu
func quit_to_menu() -> void:
	_run_done = false 
	ScreenManager.close_all()       # unpauses via emptied
	LevelManager.unload_level()
	get_tree().current_scene.show_menu()

# enter_menu
# set the game's state to "menu"
func enter_menu() -> void:
	_set_state(State.MENU)
	AudioManager.play_music(&"menu")

# start_game
# either resume or start a level; set the state to "playing"
func start_game() -> void:
	_set_state(State.PLAYING)
	AudioManager.play_music(&"level")

# complete_level
# if the game's in the "playing" state, the level can be "completed"
# so, change level. and audio plays!
func complete_level() -> void:
	if state != State.PLAYING:
		return
	
	_set_state(State.COMPLETE)
	AudioManager.play(&"complete")
	await get_tree().create_timer(0.3).timeout
	await ScreenManager.fade_to(1.0, 0.45)
	
	# add currently popped bubbles to the total bubbles
	bubbles += _pending_bubbles
	# reset the pending bubbles
	_pending_bubbles = 0

	if LevelManager.is_last_built():
		SettingsManager.set_value("game_beaten", true)
		_run_done = true
		LevelManager.unload_level()
		AudioManager.play_music(&"win", 0.5)
		AudioManager.play(&"end_complete")
		ScreenManager.open(WIN_SCREEN, &"menu")
		await ScreenManager.fade_to(0.0, 0.45)
		return                                 # stays COMPLETE until the player leaves

	await LevelManager.next_level()
	await ScreenManager.fade_to(0.0, 0.45)
	_set_state(State.PLAYING)

# _emit_bubbles
# what bubbles do the player have now?
func _emit_bubbles() -> void:
	bubbles_changed.emit(_pending_bubbles)

# load_slot
# load a save slot
func load_slot(i: int) -> void:
	var d := SaveManager.read_slot(i)
	ScreenManager.close_all()
	var main := get_tree().current_scene
	if state == State.MENU:
		main.leave_menu()
	restore_stats(d.get("stats", {}))      # old saves: zeros
	start_game()
	SaveManager.load_game(i)

# save_current
# save the current state
func save_current() -> void:
	var player := get_tree().get_first_node_in_group("Player")
	var lvl := LevelManager.current as Level
	var sm := get_node_or_null("/root/SaveManager")
	if state != State.PLAYING or sm == null or player == null or lvl == null or player.is_busy:
		print("Save not available yet")
		return
	sm.save_game(player, lvl)

# _set_state
# change or set the game's current state
func _set_state(s: State) -> void:
	state = s
	state_changed.emit(s)
	
# play_level
# load the level the user wants to access
func play_level(i: int) -> void:
	ScreenManager.close_all()                  # also unpauses
	var main := get_tree().current_scene
	if state == State.MENU:
		main.leave_menu()
	start_game()
	AudioManager.play_music(&"level")
	LevelManager.load_level(i)


# report_reset
# how many resets did the user do?
func report_reset() -> void: resets += 1

# report_move
# how many moves did the user do?
func report_move() -> void: moves += 1

# report_bubble
# how many bubbles were popped in this level?
func report_bubble() -> void:
	_pending_bubbles += 1
	print("bubble reported, pending=", _pending_bubbles)
	_emit_bubbles()

# total_bubbles
# total amount popped
func total_bubbles() -> int:     # use this for any live display
	return bubbles + _pending_bubbles

func get_stats() -> Dictionary:
	return {"run_time": run_time, "moves": moves, "resets": resets, "bubbles": bubbles}

# restore_stats
# restore the stats of a save
func restore_stats(s: Dictionary) -> void:
	run_time = float(s.get("run_time", 0.0))
	moves = int(s.get("moves", 0))
	resets = int(s.get("resets", 0))
	bubbles = int(s.get("bubbles", 0))      # old saves: 0
	_pending_bubbles = 0

# reset_run_stats
func reset_run_stats() -> void:
	run_time = 0.0; resets = 0; moves = 0
	bubbles = 0; _pending_bubbles = 0
	_emit_bubbles()
