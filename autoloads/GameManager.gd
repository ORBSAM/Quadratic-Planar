extends Node

# =======
# GAME MANAGER
# Handles the game. Separate from main, which handles everything as a blanket safety
# net. Primarily focused on handling the game's current state.
# =========

signal state_changed(new_state: State)
enum State { MENU, PLAYING, DEAD, COMPLETE, PAUSED }

var state := State.PLAYING
const PAUSE_SCREEN := preload("res://screens/PauseScreen.tscn")   # adjust path

# _ready
# make sure that everything's ready, and connect the game to the screen manager
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ScreenManager.emptied.connect(_on_screens_emptied)   # still receive input while paused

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
	if state == State.PAUSED:
		_set_state(State.PLAYING)

# quit_to_menu
# unpause the game, and go to the main menu
func quit_to_menu() -> void:
	ScreenManager.close_all()       # unpauses via emptied
	LevelManager.unload_level()
	get_tree().current_scene.show_menu()

# enter_menu
# set the game's state to "menu"
func enter_menu() -> void:
	_set_state(State.MENU)

# start_game
# either resume or start a level; set the state to "playing"
func start_game() -> void:
	_set_state(State.PLAYING)

# complete_level
# if the game's in the "playing" state, the level can be "completed"
# so, change level. and audio plays!
func complete_level() -> void:
	if state != State.PLAYING:
		return
	_set_state(State.COMPLETE)
	AudioManager.play(&"complete")
	await get_tree().create_timer(0.3).timeout    # let the cube slide into the door
	await ScreenManager.fade_to(1.0, 0.45)

	var last := LevelManager.is_last_built()
	if last:
		if not LevelManager.POC_END:
			SettingsManager.set_value("game_beaten", true)   # unlocks level select
		quit_to_menu()
	else:
		await LevelManager.next_level()

	await ScreenManager.fade_to(0.0, 0.45)
	if not last:
		_set_state(State.PLAYING)

# load_slot
# load a save slot
func load_slot(i: int) -> void:
	ScreenManager.close_all()           # also unpauses
	var main := get_tree().current_scene
	if state == State.MENU:
		main.leave_menu()
	# start the game
	start_game()
	# and load index i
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
