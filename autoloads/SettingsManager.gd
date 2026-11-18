extends Node

# =======
# SETTINGS MANAGER
# Handles the settings (options). When the user changes any settings values, 
# they are updated here, and stored in a config file
# =========

const PATH := "user://settings.cfg"
var cfg := ConfigFile.new()

var toon := true
var music_volume := 0.8     # 0.0 to 1.0
var sfx_volume := 0.8
var brightness := 1.0
# default: game is not beat yet
var game_beaten := false

# _ready
# set the options accordingly per the config file; the toon shader toggle
# the game's music and sfx volumes, and if the game has previously been completed
func _ready() -> void:
	cfg.load(PATH)
	for key in ["toon", "music_volume", "sfx_volume", "brightness", "game_beaten"]:
		set(key, cfg.get_value("settings", key, get(key)))
	apply()

# set_value
# save = false while a slider is being dragged, so the file isn't rewritten every tick
func set_value(key: String, value: Variant, save := true) -> void:
	set(key, value)
	cfg.set_value("settings", key, value)
	if save:
		cfg.save(PATH)
	apply()

# apply
# set the parameters for both the audio and the shader
func apply() -> void:
	RenderingServer.global_shader_parameter_set("Toon", 1.0 if toon else 0.0)
	_set_bus("Music", music_volume)
	_set_bus("SFX", sfx_volume)

# _set_bus
# set the audio's bus
func _set_bus(bus: String, vol: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i == -1:
		return
	vol = clampf(vol, 0.0, 1.0)
	AudioServer.set_bus_mute(i, vol <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(vol, 0.001)))

# apply_to_env
# apply the toon shader to the environment
func apply_to_env(e: Environment) -> void:
	e.adjustment_enabled = true
	e.adjustment_brightness = brightness
