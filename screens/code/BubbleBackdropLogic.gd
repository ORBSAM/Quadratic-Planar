extends Control          # was Node; the scene root should be a Control too

# =======
# BUBBLE BACKDROP LOGIC
# Handle the bubble backdrop you see on multiple screens throughout
# the game. Primarily the pause screen, credits, and the options.
# =========

@export var bubble_shader: Shader = preload("res://UI/shaders/Bubble.gdshader")
@export var bubble_count := 10
@export var pop_on_hover := false
@export var interactive := false

@onready var bubbles: Control = $Bubbles

# _ready
# set up the bubble backdrop
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubbles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in bubble_count:
		_spawn()

# _spawn
# spawn the bubbles, and keep them within a rectangle. apply materials too.
func _spawn() -> void:
	var view := get_viewport_rect().size
	var d := randf_range(40.0, 130.0)
	var b := MenuBubble.new()
	b.custom_minimum_size = Vector2(d, d)
	b.size = Vector2(d, d)
	b.pivot_offset = b.size * 0.5
	b.base_x = randf_range(0.0, maxf(view.x - d, 0.0))
	b.position = Vector2(b.base_x, randf_range(0.0, view.y))
	b.speed = randf_range(25.0, 60.0) * (1.4 - d / 200.0)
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
