class_name MenuBubble
extends Control

# =======
# MENU BUBBLE
# Handles all logic for the menu bubbles. 
# =========

signal popped

var base_x := 0.0
var speed := 40.0
var pop_on_hover := false
var interactive := true
var respawn_delay := 1.2
var _t := randf() * TAU
var _popped := false

# _ready
# if the bubbles can be pressed, allow them to be pressed. otherwise, 
# make sure the mouse ignores them.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	if interactive:
		mouse_entered.connect(func(): if pop_on_hover: pop())

# _process
# handle popping and their movement.
func _process(delta: float) -> void:
	if _popped:
		return
	_t += delta
	position.y -= speed * delta
	position.x = base_x + sin(_t * 0.8) * 18.0
	if position.y < -size.y:
		_place(false)          # wrap to the bottom instead of being freed

# _gui_input
# when they are pressed, pop them
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pop()

# _place
# make sure they are within the player's view on the menu
func _place(anywhere: bool) -> void:
	var view := get_viewport_rect().size
	base_x = randf_range(0.0, maxf(view.x - size.x, 0.0))
	position = Vector2(base_x, randf_range(0.0, view.y) if anywhere else view.y + size.y)

# pop
# when the bubble is popped, make sure it cannot be clicked again, and 
# play the pop sound. respawn bubbles if needed.
func pop() -> void:
	if _popped:
		return
	_popped = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE     # can't be clicked mid-pop
	AudioManager.play(&"pop")
	popped.emit()

	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.4, 1.4), 0.15).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, 0.15)
	await tw.finished

	await get_tree().create_timer(respawn_delay).timeout
	_place(true)
	scale = Vector2.ONE
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 1.0, 0.6)
	await fade.finished
	_popped = false
	if interactive:
		mouse_filter = Control.MOUSE_FILTER_STOP
