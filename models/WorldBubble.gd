class_name WorldBubble
extends Area3D

# =======
# WORLD BUBBLE
# Handles the bubble that spawns within the game world.
# =========

@export var bob_height := 0.15
@onready var _base_y := position.y
var _t := randf() * TAU
var _popped := false

# _ready
# add the bubbles to the bubbles group
func _ready() -> void:
	add_to_group("Bubbles")
	body_entered.connect(_on_body)

# _process
# handle their bob movement
func _process(delta: float) -> void:
	_t += delta
	position.y = _base_y + sin(_t) * bob_height

# _on_body
# when player touches, pop
func _on_body(body: Node3D) -> void:
	if body.is_in_group("Player"):
		pop()

# pop
# when bubble popped, play sound, play tween, and then remove it from the queue
func pop() -> void:
	if _popped:
		return
	_popped = true
	GameManager.report_bubble()
	
	set_deferred("monitoring", false)
	
	AudioManager.play(&"bubble_pop")
	
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector3.ONE * 1.5, 0.12)
	await tw.finished
	
	queue_free()
