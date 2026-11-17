class_name TimedSpike
extends Node3D

# =======
# TIMED SPIKE LOGIC
# Handles the timed spikes. Their times can be adjusted.
# =========

@export var up_time := 1.5
@export var down_time := 1.5
@export var start_offset := 0.0     # seconds, to desync groups of spikes
@export var warn_time := 0.4        # spikes twitch up a little before they fire
@export var raise := 0.5            # how far the spikes sink into the tile
@export var realm := false
@onready var spikes: Node3D = $Spike

var level: Level
var cell := Vector3i.ZERO           # tile cell, set by the level
var extended := false
var _clock := 0.0
var _h := 0.0
var _rest_y := 0.0

# configure
func configure(s: Dictionary) -> void:
	for k in s:
		set(k, s[k])

# _ready
# add the spikes to the timed spikes group, and handle where they rest.
func _ready() -> void:
	add_to_group("TimedSpikes")
	_rest_y = spikes.position.y
	
	var n := get_parent()
	while n and not n is Level:
		n = n.get_parent()
	level = n as Level
	
	if level == null:
		return
	if not level.is_node_ready():
		await level.ready
	
	level.realm_changed.connect(func(_r: bool) -> void: visible = (realm == level.in_realm))
	visible = (realm == level.in_realm)

# kills
# check if it can kill
func kills(cell_below: Vector3i, grav: Vector3i) -> bool:
	return extended and cell_below == cell and grav == -Vector3i(global_basis.y.round())

# _physics_process
# handle the timed spikes; if it is extended enough, then it deals damage.
func _physics_process(delta: float) -> void:
	if level == null or not visible:
		return
	_clock += delta
	
	var phase := fmod(_clock + start_offset, up_time + down_time)
	var was := extended
	
	extended = phase >= down_time
	var target := 1.0 if extended else (0.2 if phase >= down_time - warn_time else 0.0)
	_h = move_toward(_h, target, delta * 14.0)
	spikes.position.y = lerpf(_rest_y - raise, _rest_y, _h)
	
	if extended and not was:
		_check_player()

# _check_player
# make sure that the player can be killed.
func _check_player() -> void:
	var p := get_tree().get_first_node_in_group("Player")
	if p and not p.is_busy and kills(level.cube_cell(p.global_position) + p.grav, p.grav):
		p.kill()
