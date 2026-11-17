# bubble_backdrop.gd
extends Node

@export var bubble_shader: Shader = preload("res://UI/shaders/Bubble.gdshader")
@export var max_bubbles := 14
@export var pop_on_hover := false
@export var interactive := false


@onready var bubbles: Control = $Bubbles

var _timer: Timer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # keep floating while the game is paused
	_timer = Timer.new()
	_timer.wait_time = 0.6
	_timer.timeout.connect(_spawn)            # fires with no args, so scatter defaults to false
	add_child(_timer)
	_timer.start()
	for i in 6:
		_spawn(true)

func _exit_tree() -> void:
	if _timer:
		_timer.stop()

func _spawn(scatter := false) -> void:
	if not is_inside_tree() or not is_instance_valid(bubbles) or bubbles.is_queued_for_deletion():
		return
	if bubbles.get_child_count() >= max_bubbles:
		return
	var view := get_viewport().get_visible_rect().size
	var d := randf_range(40.0, 130.0)
	var b := MenuBubble.new()
	b.custom_minimum_size = Vector2(d, d)
	b.size = Vector2(d, d)
	b.pivot_offset = b.size * 0.5
	b.base_x = randf_range(0.0, view.x - d)
	b.position = Vector2(b.base_x, randf_range(0.0, view.y) if scatter else view.y + d)
	b.speed = randf_range(25.0, 60.0) * (1.4 - d / 200.0)   # small ones rise faster
	b.interactive = interactive
	b.pop_on_hover = pop_on_hover

	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = bubble_shader
	rect.material = mat
	b.add_child(rect)
	bubbles.add_child(b)
