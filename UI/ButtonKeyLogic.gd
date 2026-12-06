class_name Keycap

# ====
# BUTTON KEY LOGIC
# 
# Creates the aesthetics for the buttons in the various menus.
# ====
const PAPER := Color("#F6F4EC")
const SIDE := Color("#9DB0C9")
const INK := Color("#1B3A6B")
const FOCUS := Color("#2F6BC0")
const DEPTH := 5

# apply
# style one button as a keycap
static func apply(b: Button) -> void:
	b.flat = false
	b.focus_mode = Control.FOCUS_ALL if b.focus_mode == Control.FOCUS_NONE and false else b.focus_mode

	b.add_theme_stylebox_override("normal", _cap(PAPER, DEPTH, 0))
	b.add_theme_stylebox_override("hover", _cap(Color.WHITE, DEPTH, 0))
	b.add_theme_stylebox_override("pressed", _cap(Color("#E6E9EE"), 1, DEPTH - 1))
	b.add_theme_stylebox_override("disabled", _cap(Color(PAPER, 0.6), 2, 0))

	var focus := _cap(Color(0, 0, 0, 0), 0, 0)
	focus.draw_center = false
	focus.border_color = FOCUS
	focus.set_border_width_all(3)
	focus.shadow_color = Color(0, 0, 0, 0)
	b.add_theme_stylebox_override("focus", focus)

	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
			"icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(c, INK)
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.4))
	b.add_theme_color_override("icon_disabled_color", Color(INK, 0.3))

# _cap
static func _cap(face: Color, ledge: int, nudge: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = face
	s.border_color = INK
	s.set_border_width_all(2)
	s.set_corner_radius_all(8)
	s.shadow_color = SIDE
	s.shadow_size = 0
	s.shadow_offset = Vector2(0, ledge)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8 + nudge
	s.content_margin_bottom = 8 - nudge
	return s
