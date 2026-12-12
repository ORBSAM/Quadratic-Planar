extends CharacterBody3D

# =======
# PLAYER CONTROLLLER
# Handles all the logic for the player, especially the movement, gravity, dying, 
# and anything else that isn't explicitly handled by the level manager.
# =========

signal level_completed

const TILE_SIZE := 1.0
const ROLL_TIME := 0.22
const SLIDE_ROLL_TIME := 0.12
const SLIDE_UNTIL_WALL := true   # false = stop when you leave the ice
const MAX_STEPS := 64
	
var grav := Vector3i.DOWN
var _portal_lock := Vector3i(-9999, 0, 0)
var _portal_used := false

var level: Level
var is_busy := false
var dying := false

# first person logic
var fp := false
var fp_yaw := 0                  # quarter turns
var _fp_cam: Camera3D
var _game_cam: Camera3D

signal grav_changed(g: Vector3i)

# _ready
# ready the player's FP camera
func _ready() -> void:
	_fp_cam = Camera3D.new()
	_fp_cam.near = 0.05
	_fp_cam.fov = 80.0
	level.add_child.call_deferred(_fp_cam)
	_game_cam = level.get_node_or_null("Camera3D") as Camera3D

# _process
# process the camera
func _process(delta: float) -> void:
	RenderingServer.global_shader_parameter_set("player_pos", global_position)
	if fp and is_instance_valid(_fp_cam) and _fp_cam.is_inside_tree():
		_fp_cam.global_position = global_position
		_fp_cam.rotation.y = lerp_angle(_fp_cam.rotation.y, fp_yaw * PI / 2.0, 1.0 - exp(-12.0 * delta))

# _physics_process
# handles the movement based on the button pressed
func _physics_process(_delta: float) -> void:
	if is_busy or level == null:
		return

	var dir := Vector3.ZERO
	if Input.is_action_pressed("ui_right"):  dir = Vector3.RIGHT
	elif Input.is_action_pressed("ui_left"): dir = Vector3.LEFT
	elif Input.is_action_pressed("ui_up"):   dir = Vector3.FORWARD
	elif Input.is_action_pressed("ui_down"): dir = Vector3.BACK

	if dir != Vector3.ZERO:
		if fp:
			# make input relative to where the camera faces, then snap back onto the grid
			dir = dir.rotated(Vector3.UP, fp_yaw * PI / 2.0).round()
		_move(dir)

# _move
# handle player movement. if player is dead or won, stop. if sliding
# keep sliding until a block is hit.
func _move(dir: Vector3) -> void:
	is_busy = true
	var sliding := false
	GameManager.report_move()
	for step in MAX_STEPS:
		var next := level.cube_cell(global_position) + Vector3i(dir)
		if level.blocks(next):
			if level.get_rule(next).get("exit", false):
				await _enter_door(dir)
				return              # stay busy; the level is changing
			break
		_portal_used = false
		await _roll(dir, SLIDE_ROLL_TIME if sliding else ROLL_TIME)
		var result := await _settle()
		if result == &"dead" or result == &"won":
			return
		sliding = result == &"slide" or (sliding and SLIDE_UNTIL_WALL)
		if not sliding:
			break
	is_busy = false

# _roll
# as the player moves around, play a tween as it shifts, snap them to a grid, 
# and play the sound effect
func _roll(dir: Vector3, time: float) -> void:
	var half := TILE_SIZE * 0.5
	var g := Vector3(grav)
	var pivot := global_position + dir * half + g * half
	var axis := (-g).cross(dir).normalized()
	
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
	
	AudioManager.play(&"roll")

# _settle
# handles every single block for every step (when the player "settles")
# the maximum steps that are handled are 64
func _settle() -> StringName:
	for i in 64:   # bounded: falls and flips can chain
		var cell := level.cube_cell(global_position)
		# tile the cube is in (side entry)
		var inside := level.get_rule(cell)
		# tile it's standing on; tile right below it
		var below := level.get_rule(cell + grav)
		# if the rule for the current block is realm transitioning
		# then, toggle the realm
		if (inside.get("portal", false) or below.get("portal", false)) and not _portal_used:
			if level.can_toggle_realm(cell, grav):
				AudioManager.play(&"portal")
				_portal_used = true
				await level.toggle_realm(self)
				continue
		
		if below.get("flip_gravity", false):
			AudioManager.play(&"flip")
			grav = -grav
			grav_changed.emit(grav)
			continue
		
		# if the
		if not level.has_support(cell, grav):
			await _step(grav)
			if not level.in_bounds(level.cube_cell(global_position)):
				await _fall_out()
				return &"dead"
			continue
			
		var spike_hit := level.is_deadly_top(cell + grav, grav) or level.spike_kills(cell + grav, grav)
		# if the tiles have the following rules:
		
		# if the tile's deadly or it's a spike:
		if below.get("deadly", false) or spike_hit:
			await _die()
			# player dies
			return &"dead"
		# but, if it's an exit block...
		# SET THIS FOR IT TO COUNT FOR BLOCKS IT TOUCHES, not just blocks below it
		if below.get("exit", false) or inside.get("exit", false):
			GameManager.complete_level()
			# level's complete
			return &"won"
		# but if the block flips gravity, then flip gravity
		# if below.get("flip_gravity", false):
		#	grav = -grav
		#	continue
		if below.get("slide", false):
			AudioManager.play(&"ice")
			return &"slide"
	return &"ok"

# _step
# handle a step
func _step(v: Vector3i, time := 0.09) -> void:
	var tw := create_tween()
	tw.tween_property(self, "global_position", global_position + Vector3(v) * TILE_SIZE, time)
	await tw.finished

# _fall_out
# if the player falls out, restart the level.
func _fall_out() -> void:
	var tw := create_tween()
	tw.tween_property(self, "global_position:y", global_position.y + grav.y * 10.0, 0.6)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	
	GameManager.report_reset()
	
	GameManager.restart()

# _snap_to_grid
# keep the player on the 1x1 cube grid.
func _snap_to_grid() -> void:
	var t := global_transform
	# cell centers sit at half-integers
	t.origin.x = (round(t.origin.x / TILE_SIZE - 0.5) + 0.5) * TILE_SIZE
	t.origin.z = (round(t.origin.z / TILE_SIZE - 0.5) + 0.5) * TILE_SIZE
	t.origin.y = round(t.origin.y / TILE_SIZE - 0.5) * TILE_SIZE + TILE_SIZE * 0.5
	t.basis = Basis(t.basis.x.round(), t.basis.y.round(), t.basis.z.round())
	global_transform = t

# toggle_view
# toggles camera view
func toggle_view() -> void:
	if is_busy or dying:
		return
	if not fp and grav == Vector3i.UP:
		return                       # first person is mirrored while flipped
	fp = not fp
	if fp:
		_fp_cam.make_current()
	elif _game_cam:
		_game_cam.make_current()
	$MeshInstance3D.visible = not fp

# _unhandled_input
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_view"):
		toggle_view()
	elif fp and not is_busy:
		if event.is_action_pressed("turn_left"):
			fp_yaw += 1
		elif event.is_action_pressed("turn_right"):
			fp_yaw -= 1

# kill
# if already dead, ignore. otherwise, proceed with killing/dying.
func kill() -> void:
	if dying:
		return
	dying = true
	_die()

# _die
# plays a dying animation when the player "dies"
func _die() -> void:
	# paper-crumple: flatten and shrink, then reset (~0.5s total)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector3(0.1, 0.02, 0.1), 0.4)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "rotation:y", rotation.y + PI, 0.4)
	
	await tween.finished
	AudioManager.play(&"die")
	await get_tree().create_timer(0.1).timeout
	
	GameManager.report_reset()
	
	GameManager.restart()

# _enter_door
# trigger fade when the user enters the green door at the end of level
func _enter_door(dir: Vector3) -> void:
	GameManager.complete_level()     # not awaited: the fade runs while the cube animates
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "global_position", global_position + dir * 0.6, 0.35)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "scale", Vector3.ONE * 0.5, 0.35)
	await tw.finished
