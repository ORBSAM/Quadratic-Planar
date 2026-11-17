extends Camera3D

# =======
# CAMERA SCRIPT
# Handle the unique camera within the game. Always centered on the player
# and gives movement some umpfh.
# =========

@export var smoothing := 8.0
@export var flip_time := 0.6
@export_range(0.0, 1.0) var edge_pull := 0.0   # 0 = always centered, ~0.3 = gently resist the void
@export var void_margin := 2.0                 # only used when edge_pull > 0

var _player: Node3D
var _base_basis: Basis
var _back_offset: Vector3
var _right: Vector3
var _flip := 0.0
var _tween: Tween

# _ready
# set the base and the right-ness of the camera
func _ready() -> void:
	_base_basis = global_basis
	_right = _base_basis.x

# _process
# handle the camera as the player moves
func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("Player") as Node3D
		if _player == null:
			return
		# keep only the distance along the camera's back axis, so the cube is exactly centered
		var dist := (global_position - _player.global_position).dot(_base_basis.z)
		if dist < 5.0:
			dist = 30.0
		_back_offset = _base_basis.z * dist
		_player.grav_changed.connect(_on_grav_changed)
		_flip = 1.0 if _player.grav == Vector3i.UP else 0.0
		return

	var rot := Basis(_right, PI * _flip)
	global_basis = rot * _base_basis

	var focus := _player.global_position
	if edge_pull > 0.0:
		var b: AABB = _player.level.active_bounds()
		if b.size != Vector3.ZERO:
			var m := Vector3.ONE * void_margin
			var clamped := focus.clamp(b.position - m, b.end + m)
			clamped.y = focus.y                       # never shift vertically
			focus = focus.lerp(clamped, edge_pull)

	global_position = global_position.lerp(focus + rot * _back_offset, 1.0 - exp(-smoothing * delta))

# _on_grav_changed
# when gravity changes, tween out the camera and set it back to normal once done.
func _on_grav_changed(g: Vector3i) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "_flip", 1.0 if g == Vector3i.UP else 0.0, flip_time)
