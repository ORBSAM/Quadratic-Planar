class_name LaserEmitter
extends Node3D

# =======
# EMITTER LOGIC
# Handles the laser that comes out of the "laser blocks". Called the emitter
# as a separate object, but becomes one with the laser blocks when handled.
# =========

@export var max_cells := 20
@export var on_time := 2.0
@export var off_time := 1.0     # 0 = always on

# overridden by the charge sound's length if it exists
@export var charge_time := 0.5
@export var start_offset := 0.0
var _clock := 0.0

@export var loop_db := -4.0
var _loop: AudioStreamPlayer
var _loop_mix := 0.0
var _was_active := false
var _charging := false
var _primed := false

@export var realm := false

@onready var beam: MeshInstance3D = $Lazer

var _muzzle: GPUParticles3D
var _impact: GPUParticles3D

var level: Level
var active := true
var full_length := 0.0
var hit_cells: Array[Vector3i] = []

# _ready
# prepare the lazers, and fire them when the world is loaded.
func _ready() -> void:
	add_to_group("Lazers")
	level = _find_level()
	if level == null:
		push_error("LaserEmitter: not under a Level")
		return
	if not level.is_node_ready():
		await level.ready
	beam.mesh = beam.mesh.duplicate()
	
	# generate the laser sfx here
	var charge_len := AudioManager.sfx_length(&"laser_charge")
	if charge_len > 0.0:
		charge_time = minf(charge_len, 0.5)
	_loop = AudioStreamPlayer.new()
	_loop.bus = &"SFX"
	_loop.stream = AudioManager.loop_stream(&"laser_loop")
	add_child(_loop)
	
	_build_fx()
	level.realm_changed.connect(_on_realm_changed)
	_on_realm_changed(level.in_realm)

# _sfx
# play the sfx associated with the laser
func _sfx(sound: StringName, db := 0.0) -> void:
	AudioManager.play_at(sound, global_position, db)

# _tick_timing
func _tick_timing(delta: float) -> void:
	var charging := false
	if off_time > 0.0:
		_clock += delta
		var period := on_time + off_time
		var phase := fmod(_clock + start_offset, period)
		active = phase < on_time
		charging = not active and phase >= period - minf(charge_time, off_time)
	else:
		active = true                     # always-on lasers only get the loop

	if _primed and off_time > 0.0:
		if charging and not _charging:
			_sfx(&"laser_charge")
		if active and not _was_active:
			_sfx(&"laser_fire")
	_charging = charging
	_was_active = active
	_primed = true

# _update_loop
func _update_loop(delta: float) -> void:
	if _loop == null or _loop.stream == null:
		return
	var want := 1.0 if (active and visible) else 0.0
	_loop_mix = move_toward(_loop_mix, want, delta / 0.15)    # 0.15 s fade in/out
	if _loop_mix <= 0.0:
		if _loop.playing:
			_loop.stop()
		return
	if not _loop.playing:
		_loop.play()
	_loop.volume_db = AudioManager.gain_db_at(global_position) \
		+ AudioManager.SFX_TRIM_DB + loop_db + linear_to_db(_loop_mix)

# configure
# 
func configure(s: Dictionary) -> void:
	for k in s:
		set(k, s[k])

# _on_realm_changed
# if the 
func _on_realm_changed(_r: bool) -> void:
	visible = (realm == level.in_realm)
	# doesn't trigger any stray fire sounds
	_primed = false
	if visible:
		_recompute()    # floor_map has swapped, so it sees the right tiles

# _beam_dir
# figure out the beam's direction
func _beam_dir() -> Vector3i:
	var f := -global_basis.z
	if absf(f.y) > 0.5:
		# vertical: use the paint's local right or forward instead
		f = global_basis.x if absf(global_basis.x.y) < 0.5 else global_basis.y
	f.y = 0.0
	return Vector3i(f.normalized().round())

# _make_particles
# make the particles that emit at the end of the lazer when it collides with an object
# or the player.
func _make_particles(amount: int, life: float, dir: Vector3, spread: float,
		speed: Vector2, quad: float, color: Color, world_space: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = not world_space      # world space = sparks stay behind as the beam end moves
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var m := ParticleProcessMaterial.new()
	m.direction = dir
	m.spread = spread
	m.initial_velocity_min = speed.x
	m.initial_velocity_max = speed.y
	m.gravity = Vector3(0, -5.0, 0) if world_space else Vector3.ZERO
	m.damping_min = 2.0
	m.damping_max = 4.0
	m.scale_min = 0.5
	m.scale_max = 1.2

	var g := Gradient.new()               # fade out over the lifetime
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = g
	m.color_ramp = ramp

	var curve := Curve.new()              # shrink over the lifetime
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = curve
	m.scale_curve = ct
	p.process_material = m

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = color
	var q := QuadMesh.new()
	q.size = Vector2(quad, quad)
	q.material = mat
	p.draw_pass_1 = q

	p.emitting = false
	add_child(p)
	return p

# _build_fx
# build the sparks and the soft glow that emits from the capsule mesh.
func _build_fx() -> void:
	# hot sparks that bounce back toward the emitter from the beam's end
	_impact = _make_particles(24, 0.45, Vector3(0, 0, 1), 70.0,
		Vector2(1.5, 3.5), 0.09, Color(2.0, 0.6, 0.5), true)
	# soft glow puffing out of the emitter face
	_muzzle = _make_particles(10, 0.5, Vector3(0, 0, -1), 25.0,
		Vector2(0.2, 0.6), 0.22, Color(1.6, 0.2, 0.25), false)

# _recompute
# 
func _recompute() -> void:
	var dir := _beam_dir()
	var cell := level.cube_cell(global_position)
	hit_cells.clear()
	for i in max_cells:
		cell += dir
		if level.blocks(cell):
			break
		hit_cells.append(cell)
	full_length = float(hit_cells.size()) + 0.5
	_set_length(full_length)

# _find_level
#
func _find_level() -> Level:
	var n := get_parent()
	while n and not n is Level:
		n = n.get_parent()
	return n as Level

# _set_length
# set the length of the lazer, starting at the block's face
func _set_length(length: float) -> void:
	(beam.mesh as CapsuleMesh).height = length
	beam.position = Vector3(0, 0, -(length * 0.5 + 0.5))   # start at the block's face
	if _impact:
		_impact.position = Vector3(0, 0, -length)

# _physics_Process
# harm the player and handle the timer/clock of the timed lazers.
func _physics_process(delta: float) -> void:
	 # before the visible check, so it can fade out
	_update_loop(delta)
	if not visible or level == null:
		return
	_tick_timing(delta)
	beam.visible = active
	var length := full_length
	var player := get_tree().get_first_node_in_group("Player") as Node3D
	
	if off_time > 0.0:
		_clock += delta
		active = fmod(_clock + start_offset, on_time + off_time) < on_time
	else:
		active = true
		
	beam.visible = active

	if active and player and level.cube_cell(player.global_position) in hit_cells:
		var d := (player.global_position - global_position).dot(-global_basis.z)
		length = clampf(maxf(d - 0.5, 0.05), 0.5, full_length)
		player.kill()
	
	# set the length of the lazer
	_set_length(length)
	
	if _impact and _impact.emitting != active:
		_impact.emitting = active
		# muzzle glows during charge too
		_muzzle.emitting = active or _charging
