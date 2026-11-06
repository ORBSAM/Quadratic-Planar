extends Node
# ===
# SETTINGS AUTOLOAD
# ==
const PATH := "user://settings.cfg"
var cfg := ConfigFile.new()

var toon := true
var sfx := true
var music := true
var brightness := 1.0
var game_beaten := false

func _ready() -> void:
	cfg.load(PATH)
	for key in ["toon", "sfx", "music", "brightness", "game_beaten"]:
		set(key, cfg.get_value("settings", key, get(key)))
	apply()

func set_flag(key: String, value: Variant) -> void:
	set(key, value)
	cfg.set_value("settings", key, value)
	cfg.save(PATH)
	apply()

func apply() -> void:
	RenderingServer.global_shader_parameter_set("Toon", 1.0 if toon else 0.0)
	_mute("SFX", not sfx)
	_mute("Music", not music)

func _mute(bus: String, muted: bool) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i != -1:
		AudioServer.set_bus_mute(i, muted)

# Call from Level._ready() after duplicating its environment
func apply_to_env(e: Environment) -> void:
	e.adjustment_enabled = true
	e.adjustment_brightness = brightness
