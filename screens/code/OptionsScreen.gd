extends Control

# =======
# OPTIONS SCREEN
# handle the logic for the options screen. Primarily the sliders and the toon
# shader button.
# =========

@onready var Card: PanelContainer = $Card
@onready var MusicSlider: HSlider = $CenterContainer/Buttons/Audio/AudioSlider
@onready var SFXSlider: HSlider = $CenterContainer/Buttons/SFX/SFXSlider
@onready var ToonCheck: CheckBox = $CenterContainer/Buttons/Shader/ToonCheck
@onready var Back: Button = $CenterContainer/Buttons/Back


# _ready
# set up the sliders and shader checkmark based on the values stored and set by
# the player previously. handle changes too
func _ready() -> void:
	for s in [MusicSlider, SFXSlider]:
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.01
		
	Keycap.apply(Back)

	# show current values before connecting, so setting them doesn't trigger saves
	MusicSlider.value = SettingsManager.music_volume
	SFXSlider.value = SettingsManager.sfx_volume
	ToonCheck.button_pressed = SettingsManager.toon

	_bind_slider(MusicSlider, "music_volume")
	_bind_slider(SFXSlider, "sfx_volume")

	ToonCheck.toggled.connect(func(on: bool) -> void:
		SettingsManager.set_value("toon", on))

	Back.pressed.connect(ScreenManager.close)
	Back.grab_focus()

	_animate_card()

# _exit_tree
# keyboard and gamepad changes never fire drag_ended, so write the values to
# disk when the screen closes
func _exit_tree() -> void:
	SettingsManager.set_value("music_volume", MusicSlider.value)
	SettingsManager.set_value("sfx_volume", SFXSlider.value)


# _bind_slider
# connect a slider to a setting and give it a live percentage readout
func _bind_slider(slider: HSlider, key: String) -> void:
	var readout := Label.new()
	readout.custom_minimum_size.x = 400
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slider.get_parent().add_child(readout)      # sits after the slider in its row

	var update := func(v: float) -> void:
		readout.text = "%d%%" % roundi(v * 100.0)
	update.call(slider.value)

	slider.value_changed.connect(func(v: float) -> void:
		update.call(v)
		SettingsManager.set_value(key, v, false))   # live, no disk write
	slider.drag_ended.connect(func(_changed: bool) -> void:
		SettingsManager.set_value(key, slider.value))


# _animate_card
# lay the page down: a small rotation settle plus a fade. position is left
# alone because CenterContainer controls it and would fight the tween
func _animate_card() -> void:
	Card.modulate.a = 0.0
	await get_tree().process_frame               # wait for layout so the pivot is right
	if not is_instance_valid(Card):
		return
	Card.pivot_offset = Card.size * 0.5
	Card.rotation = deg_to_rad(-1.5)
	Card.scale = Vector2(0.97, 0.97)

	var tw := create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(Card, "rotation", 0.0, 0.35)
	tw.tween_property(Card, "scale", Vector2.ONE, 0.35)
	tw.tween_property(Card, "modulate:a", 1.0, 0.25)
