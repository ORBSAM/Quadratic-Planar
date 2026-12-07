# audio_manager.gd (autoload "AudioManager", no class_name)
extends Node

const SFX_DIR := "res://audio/sfx/"
const MUSIC_DIR := "res://audio/music/"
const POOL_SIZE := 12
const HEAR_RADIUS := 12.0
const EXTENSIONS := ["ogg", "mp3", "wav"]

const MUSIC_TRIM_DB := -6.0
const SFX_TRIM_DB := -15.0

const MUFFLE_OPEN_HZ := 20500.0
const MUFFLE_CLOSED_HZ := 900.0


var _sfx: Dictionary = {}        # name -> path
var _music: Dictionary = {}
var _cache: Dictionary = {}      # path -> AudioStream
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last_played: Dictionary = {}   # name -> msec, to stop machine-gunning
var _warned: Dictionary = {}

var _lowpass: AudioEffectLowPassFilter
var _muffle_tween: Tween

var _music_a := AudioStreamPlayer.new()
var _music_b := AudioStreamPlayer.new()
var _music_active: AudioStreamPlayer
var _music_name: StringName = &""
var _music_tween: Tween

# _ready
# prepare the music
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS    # sounds and fades keep working while paused
	# create SFX and Music buses
	_ensure_bus("SFX")
	_ensure_bus("Music")
	# check the directory
	_scan(SFX_DIR, _sfx)
	_scan(MUSIC_DIR, _music)
	# add a limiter and handle muffling for the pause menus
	_add_limiter()
	_setup_muffle()

	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_pool.append(p)

	for m in [_music_a, _music_b]:
		m.bus = &"Music"
		m.volume_db = -80.0
		add_child(m)
	_music_active = _music_a
	
	SettingsManager.apply()

# _process
# debug: checks to make sure that the audio isn't too loud; goes beyond 0dB
func _process(_d: float) -> void:
	if Engine.get_process_frames() % 60 == 0: # check every 60 frames instead of 20
		var peak := maxf(AudioServer.get_bus_peak_volume_left_db(0, 0),
				AudioServer.get_bus_peak_volume_right_db(0, 0))
		if peak > 0.0: # only warn if it's genuinely clipping past 0dB
			print("WARNING: Audio clipping at ", peak, " dB")

# _add_limiter
# create a limiter for the audio
func _add_limiter() -> void:
	var cls := "AudioEffectHardLimiter" if ClassDB.class_exists("AudioEffectHardLimiter") else "AudioEffectLimiter"
	if not ClassDB.class_exists(cls):
		return
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i).get_class() == cls:
			return    # already there
	var lim: AudioEffect = ClassDB.instantiate(cls)
	if "ceiling_db" in lim:
		lim.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, lim)

# _setup_muffle
# add the muffle effect (lowpassfilter) to the music only
func _setup_muffle() -> void:
	_lowpass = AudioEffectLowPassFilter.new()
	_lowpass.cutoff_hz = MUFFLE_OPEN_HZ
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), _lowpass)

# set_muffled
# set the muffler for the pause process
func set_muffled(on: bool, time := 0.35) -> void:
	if _muffle_tween:
		_muffle_tween.kill()
	_muffle_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_muffle_tween.tween_property(_lowpass, "cutoff_hz",
		MUFFLE_CLOSED_HZ if on else MUFFLE_OPEN_HZ, time)

# --- SFX ---------------------------------------------------------------

# play
# pitch_var = random pitch spread (0.05 = +/-5%), keeps repeated sounds from feeling robotic
func play(sound: StringName, volume_db := 0.0, pitch_var := 0.01, min_gap := 0.04) -> void:
	var stream := _get_stream(sound, _sfx)
	if stream == null:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(sound, -9999)) < int(min_gap * 1000.0):
		return
	_last_played[sound] = now

	var p := _pool[_next]
	_next = (_next + 1) % POOL_SIZE        # steals the oldest player if all are busy
	p.stream = stream
	p.volume_db = volume_db + SFX_TRIM_DB
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


# sfx_length
# set the sfx length
func sfx_length(sound: StringName) -> float:
	var s := _get_stream(sound, _sfx)
	return s.get_length() if s else 0.0

# loop_stream
# loop the selected SFX
func loop_stream(sound: StringName) -> AudioStream:
	var s := _get_stream(sound, _sfx)
	if s:
		_set_loop(s)
	return s

# --- Music -------------------------------------------------------------

# play_music
# play the music
func play_music(track: StringName, fade := 1.0, volume_db := MUSIC_TRIM_DB) -> void:
	if track == _music_name:
		return
	var stream := _get_stream(track, _music)
	print("play_music '", track, "' -> ", _music.get(track), "  ", stream)
	if stream == null:
		return
	_music_name = track
	_set_loop(stream)

	var incoming := _music_b if _music_active == _music_a else _music_a
	var outgoing := _music_active
	_music_active = incoming
	incoming.stream = stream
	incoming.volume_db = -80.0
	incoming.play()

	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_music_tween.tween_property(incoming, "volume_db", volume_db, fade)
	_music_tween.tween_property(outgoing, "volume_db", -80.0, fade)
	_music_tween.chain().tween_callback(outgoing.stop)

# stop_music
# stop the music
func stop_music(fade := 1.0) -> void:
	_music_name = &""
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_music_tween.tween_property(_music_active, "volume_db", -80.0, fade)
	_music_tween.tween_callback(_music_active.stop)

# --- Internals ---------------------------------------------------------

# gain_db_at	
# volume offset for a sound at a world position; -80 = inaudible
func gain_db_at(pos: Vector3, radius := HEAR_RADIUS) -> float:
	var p := get_tree().get_first_node_in_group("Player") as Node3D
	if p == null:
		return -80.0          # menu showcase and level-select thumbnails stay silent
	var d := p.global_position.distance_to(pos)
	if d >= radius:
		return -80.0
	return linear_to_db(pow(1.0 - d / radius, 1.5))

# play_at
func play_at(sound: StringName, pos: Vector3, volume_db := 0.0, radius := HEAR_RADIUS) -> void:
	var g := gain_db_at(pos, radius)
	if g <= -60.0:
		return
	play(sound, volume_db + g, 0.03, 0.0)

# _get_stream
# get the audio
func _get_stream(sound: StringName, lib: Dictionary) -> AudioStream:
	if not lib.has(sound):
		if not _warned.has(sound):
			_warned[sound] = true
			push_warning("AudioManager: no sound named '%s'" % sound)
		return null
	var path: String = lib[sound]
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]

# _scan
# look for the audio in the directories
func _scan(dir_path: String, into: Dictionary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return    # folder doesn't exist yet, which is fine
	for f in dir.get_files():
		# exported builds list "name.ogg.import" or ".remap" instead of the original file
		var clean := f.trim_suffix(".import").trim_suffix(".remap")
		if clean.get_extension().to_lower() in EXTENSIONS:
			into[StringName(clean.get_basename())] = dir_path + clean

# _set_loop
# set the loop
func _set_loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	elif "loop" in stream:                  # ogg and mp3
		stream.loop = true
		
# _ensure_bus
# create a master bus in any case
func _ensure_bus(bus: String) -> void:
	if AudioServer.get_bus_index(bus) != -1:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus)
	AudioServer.set_bus_send(i, &"Master")
