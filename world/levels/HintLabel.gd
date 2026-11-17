class_name HintLabel
extends Label3D

# =======
# HINT LABEL
# handles the logic for the labels within the tutorial
# =========

# when will it be revealed?
@export var reveal_distance := 4.0   # in tiles
var _base_y: float
var _t := randf() * TAU

# _ready
# prepare the label
func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	modulate.a = 0.0
	_base_y = position.y

# _process
# make the label float
func _process(delta: float) -> void:
	_t += delta
	position.y = _base_y + sin(_t * 1.5) * 0.08
	var player := get_tree().get_first_node_in_group("Player") as Node3D
	if player:
		var near := global_position.distance_to(player.global_position) < reveal_distance
		modulate.a = move_toward(modulate.a, 1.0 if near else 0.0, delta * 3.0)
