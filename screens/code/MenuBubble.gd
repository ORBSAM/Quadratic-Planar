# menu_bubble.gd
class_name MenuBubble
extends Control

var base_x := 0.0
var speed := 40.0
var pop_on_hover := false
var _t := randf() * TAU
var interactive := true
var _popped := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	if interactive:
		mouse_entered.connect(func(): if pop_on_hover: pop())

func _process(delta: float) -> void:
	_t += delta
	position.y -= speed * delta
	position.x = base_x + sin(_t * 0.8) * 18.0
	if position.y < -size.y:
		queue_free()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pop()

func pop() -> void:
	if _popped:
		return
	_popped = true
	# AudioManager.play(&"pop")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.4, 1.4), 0.15).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, 0.15)
	await tw.finished
	queue_free()
