extends Camera3D

@export var player: Node3D
var follow_speed = 5.0

func _process(delta: float) -> void:
	if player:
		var target_pos = player.global_position + Vector3(10, 10, 10) # adjust offset as needed
		global_position = global_position.lerp(target_pos, follow_speed * delta)
