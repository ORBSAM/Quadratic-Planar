extends Node

signal state_changed(new_state: State)
enum State { MENU, PLAYING, DEAD, COMPLETE, PAUSED }

var state := State.PLAYING

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # still receive input while paused

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("Restart"):
		restart()
	elif event.is_action_pressed("ui_cancel"):
		toggle_pause()

func restart() -> void:
	if state == State.MENU:
		return
	get_tree().paused = false
	_set_state(State.PLAYING)
	LevelManager.reload_level()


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

func toggle_pause() -> void:
	if state == State.MENU:
		return
	var pausing := not get_tree().paused
	get_tree().paused = pausing
	_set_state(State.PAUSED if pausing else State.PLAYING)

func _set_state(s: State) -> void:
	state = s
	state_changed.emit(s)
