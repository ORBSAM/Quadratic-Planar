extends Camera3D

@export var dead_zone := Vector2(2.5, 1.5)
@export var smoothing := 5.0
@export var flip_time := 0.6

var _player: Node3D
var _base_basis: Basis
var _base_offset: Vector3
var _right: Vector3
var _focus: Vector3
var _flip := 0.0            # 0 = normal, 1 = flipped
var _tween: Tween

func _ready() -> void:
	_base_basis = global_basis
	_right = _base_basis.x

func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("Player") as Node3D
		if _player == null:
			return
		_base_offset = global_position - _player.global_position
		_focus = _player.global_position
		_player.grav_changed.connect(_on_grav_changed)
		_flip = 1.0 if _player.grav == Vector3i.UP else 0.0   # for loaded saves
		return

	var rot := Basis(_right, PI * _flip)
	global_basis = rot * _base_basis

	var d := _player.global_position - _focus
	var x := d.dot(global_basis.x)
	var y := d.dot(global_basis.y)
	x -= clampf(x, -dead_zone.x, dead_zone.x)
	y -= clampf(y, -dead_zone.y, dead_zone.y)
	_focus += global_basis.x * x + global_basis.y * y

	var target := _focus + rot * _base_offset
	global_position = global_position.lerp(target, 1.0 - exp(-smoothing * delta))

func _on_grav_changed(g: Vector3i) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "_flip", 1.0 if g == Vector3i.UP else 0.0, flip_time)
