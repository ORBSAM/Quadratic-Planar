extends Node

signal state_changed(new_state: State)
enum State { MENU, PLAYING, DEAD, COMPLETE, PAUSED }

var state := State.PLAYING
const PAUSE_SCREEN := preload("res://screens/PauseScreen.tscn")   # adjust path


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ScreenManager.emptied.connect(_on_screens_emptied)   # still receive input while paused

func _unhandled_input(event: InputEvent) -> void:
	if ScreenManager.is_open():
		return                      # screenmanager owns the escape button when the pause screen is active
	if event.is_action_pressed("Restart"):
		request_reload()
	elif event.is_action_pressed("ui_cancel"):
		pause()

# Used by death/falling: always resets
func restart() -> void:
	if state == State.MENU:
		return
	get_tree().paused = false
	_set_state(State.PLAYING)
	LevelManager.reload_level()

func request_reload() -> void:
	var lvl := LevelManager.current as Level
	if lvl and not lvl.allow_reload:
		return
	restart()

func pause() -> void:
	print("pause(): state=", state, " open=", ScreenManager.is_open(), " paused=", get_tree().paused)
	if state != State.PLAYING or ScreenManager.is_open():
		return
	_set_state(State.PAUSED)
	ScreenManager.open(PAUSE_SCREEN, &"game")
	get_tree().paused = true

func _on_screens_emptied() -> void:
	get_tree().paused = false          # unconditional, so it can never stay stuck
	if state == State.PAUSED:
		_set_state(State.PLAYING)

func quit_to_menu() -> void:
	ScreenManager.close_all()       # unpauses via emptied
	LevelManager.unload_level()
	get_tree().current_scene.show_menu()

func enter_menu() -> void:
	_set_state(State.MENU)

func start_game() -> void:
	_set_state(State.PLAYING)

func complete_level() -> void:
	if state != State.PLAYING:
		return
	_set_state(State.COMPLETE)
	AudioManager.play(&"complete")
	await get_tree().create_timer(0.6).timeout
	_set_state(State.PLAYING)
	LevelManager.next_level()

func load_slot(i: int) -> void:
	ScreenManager.close_all()           # also unpauses
	var main := get_tree().current_scene
	if state == State.MENU:
		main.leave_menu()
	start_game()
	SaveManager.load_game(i)

func save_current() -> void:
	var player := get_tree().get_first_node_in_group("Player")
	var lvl := LevelManager.current as Level
	var sm := get_node_or_null("/root/SaveManager")
	if state != State.PLAYING or sm == null or player == null or lvl == null or player.is_busy:
		print("Save not available yet")
		return
	sm.save_game(player, lvl)

func _set_state(s: State) -> void:
	state = s
	state_changed.emit(s)
