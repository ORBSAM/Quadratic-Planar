extends Control

# =======
# OPTIONS SCREEN
# handle the logic for the options screen. Primarily the sliders and the toon
# shader button.
# =========

@onready var MusicSlider: HSlider = $CenterContainer/Buttons/Audio/AudioSlider
@onready var SFXSlider: HSlider = $CenterContainer/Buttons/SFX/SFXSlider
@onready var ToonCheck: CheckBox = $CenterContainer/Buttons/Shader/ToonCheck
@onready var Back: Button = $CenterContainer/Buttons/Back


# _ready
# set up the sliders and shader checkmark based on the values stored and set by
# the player previously. handle changes too
func _ready() -> void:
	# show current values before connecting, so setting them doesn't trigger saves
	MusicSlider.value = SettingsManager.music_volume
	SFXSlider.value = SettingsManager.sfx_volume
	ToonCheck.button_pressed = SettingsManager.toon
	
	# when changed, make sure that it gets changed within the settings manager
	MusicSlider.value_changed.connect(func(v: float) -> void:
		SettingsManager.set_value("music_volume", v, false))
	MusicSlider.drag_ended.connect(func(_changed: bool) -> void:
		SettingsManager.set_value("music_volume", MusicSlider.value))

	# ditto for these two as well
	SFXSlider.value_changed.connect(func(v: float) -> void:
		SettingsManager.set_value("sfx_volume", v, false))
	SFXSlider.drag_ended.connect(func(_changed: bool) -> void:
		SettingsManager.set_value("sfx_volume", SFXSlider.value))

	ToonCheck.toggled.connect(func(on: bool) -> void:
		SettingsManager.set_value("toon", on))

	Back.pressed.connect(ScreenManager.close)
	Back.grab_focus()
