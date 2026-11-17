class_name WorldBubble
extends Area3D

@export var bob_height := 0.15
@onready var _base_y := position.y
var _t := randf() * TAU

func _ready() -> void:
	add_to_group("Bubbles")
	body_entered.connect(_on_body)

func _process(delta: float) -> void:
	_t += delta
	position.y = _base_y + sin(_t) * bob_height

func _on_body(body: Node3D) -> void:
	if body.is_in_group("Player"):
		pop()

func pop() -> void:
	set_deferred("monitoring", false)
	AudioManager.play(&"bubble_pop")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector3.ONE * 1.5, 0.12)
	await tw.finished
	queue_free()
