extends CharacterBody3D

signal level_completed

const TILE_SIZE := 1.0
const ROLL_TIME := 0.22
const SLIDE_ROLL_TIME := 0.12
const SLIDE_UNTIL_WALL := true   # false = stop when you leave the ice
const MAX_STEPS := 64    

var level: Level
var is_busy := false
var dying := false


func _physics_process(_delta: float) -> void:
	if is_busy or level == null:
		return

	var dir := Vector3.ZERO
	if Input.is_action_pressed("ui_right"):  dir = Vector3.RIGHT
	elif Input.is_action_pressed("ui_left"): dir = Vector3.LEFT
	elif Input.is_action_pressed("ui_up"):   dir = Vector3.FORWARD
	elif Input.is_action_pressed("ui_down"): dir = Vector3.BACK

	if dir != Vector3.ZERO:
		_move(dir)

func _move(dir: Vector3) -> void:
	is_busy = true
	var sliding := false

	for step in MAX_STEPS:
		var cell := level.floor_cell_at(global_position + dir * TILE_SIZE)

		if level.is_blocked(cell):
			break

		await _roll(dir, SLIDE_ROLL_TIME if sliding else ROLL_TIME)

		if level.is_void(cell):
			await _fall()
			return

		var rule := level.get_rule(cell)
		if rule.get("deadly", false):
			await _die()
			return
		if rule.get("exit", false):
			GameManager.complete_level()
			return

		# Landing on ice starts a slide; after that it only ends at a wall
		sliding = rule.get("slide", false) or (sliding and SLIDE_UNTIL_WALL)
		if not sliding:
			break

	# temporary, in player _move()
	print(level.floor_cell_at(global_position), " item=", 
	level.floor_map.get_cell_item(level.floor_cell_at(global_position)))
	
	is_busy = false

func _roll(dir: Vector3, time: float) -> void:
	var half := TILE_SIZE * 0.5
	var pivot := global_position + dir * half + Vector3.DOWN * half
	var axis := Vector3.UP.cross(dir).normalized()
	var start_origin := global_position
	var start_basis := global_transform.basis

	var tween := create_tween()
	tween.tween_method(
		func(angle: float) -> void:
			var rot := Basis(axis, angle)
			global_transform = Transform3D(
				rot * start_basis,
				pivot + rot * (start_origin - pivot)
			),
		0.0, PI / 2.0, time
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	_snap_to_grid()

func _snap_to_grid() -> void:
	var t := global_transform
	# cell centers sit at half-integers
	t.origin.x = (round(t.origin.x / TILE_SIZE - 0.5) + 0.5) * TILE_SIZE
	t.origin.z = (round(t.origin.z / TILE_SIZE - 0.5) + 0.5) * TILE_SIZE
	t.origin.y = round(t.origin.y / TILE_SIZE - 0.5) * TILE_SIZE + TILE_SIZE * 0.5
	t.basis = Basis(t.basis.x.round(), t.basis.y.round(), t.basis.z.round())
	global_transform = t

func _fall() -> void:
	var tween := create_tween()
	tween.tween_property(self, "global_position:y", global_position.y - 12.0, 0.7)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished
	GameManager.restart()

func kill() -> void:
	if dying:
		return
	dying = true
	_die()

func _die() -> void:
	# paper-crumple: flatten and shrink, then reset (~0.5s total)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector3(0.1, 0.02, 0.1), 0.4)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "rotation:y", rotation.y + PI, 0.4)
	await tween.finished
	await get_tree().create_timer(0.1).timeout
	GameManager.restart()
