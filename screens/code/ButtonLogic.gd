class_name InkButton
extends Button

# =======
# BUTTON LOGIC
# Handle the unique buttons; the buttons with the underline
# and the slight tween when hovered over.
# =========

@export var ink := Color("#1B3A6B")
@export var idle := Color("#4A5868")

var bar := ColorRect.new()

# _ready
# create the bar for the button, and style the buttons accordingly
func _ready() -> void:
	flat = true
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	bar.color = ink
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -3.0
	bar.offset_bottom = -1.0
	bar.scale.x = 0.0           # pivot is the left edge, so it grows rightward
	add_child(bar)

	_set_text_color(idle)
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))
	focus_entered.connect(_hover.bind(true))
	focus_exited.connect(_hover.bind(false))

# _set_text_color
# hardcode the text color
func _set_text_color(c: Color) -> void:
	for n in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		add_theme_color_override(n, c)

# _hover
# handle the tween when the button is hovered over
func _hover(on: bool) -> void:
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(bar, "scale:x", 1.0 if on else 0.0, 0.2)
	tw.tween_method(_set_text_color, get_theme_color("font_color"), ink if on else idle, 0.2)
