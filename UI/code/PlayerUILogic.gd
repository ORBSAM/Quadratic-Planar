extends Control

# =======
# PLAYER UI
# Handles the Player UI. Player can pause, save, or reload all from the current screen.
# =========

@onready var pauseButton : Button = $CanvasLayer/HBoxContainer/Pause
@onready var saveButton : Button = $CanvasLayer/HBoxContainer/Save
@onready var reloadButton : Button = $CanvasLayer/HBoxContainer/Reload
@onready var num : Label = $CanvasLayer/CounterPanel/Num
@onready var total : Label = $CanvasLayer/CounterPanel/Total
@onready var tag : Label = $CanvasLayer/CounterPanel/Tag
@onready var counterPanel : Panel = $CanvasLayer/CounterPanel
@onready var discPanel : Panel = $CanvasLayer/CounterPanel/Disc
@onready var bubbleCount : Label = $CanvasLayer/CounterPanel/Disc/Count
@onready var viewButton : Button = $CanvasLayer/HBoxContainer/View

const INK := Color("#1B3A6B")
const MUTED := Color("#6B7888")


# _ready
# set up the primary buttons
func _ready() -> void:
	for b: Button in [pauseButton, saveButton, reloadButton, viewButton]:
		b.focus_mode = Control.FOCUS_NONE   # see note below
		Keycap.apply(b)
	_style_plate()
	_style_badge()
	GameManager.bubbles_changed.connect(_on_bubbles_changed)
	_on_bubbles_changed(GameManager.total_bubbles(), false)
	
	pauseButton.pressed.connect(GameManager.pause)
	saveButton.pressed.connect(GameManager.save_current)
	reloadButton.pressed.connect(GameManager.request_reload)
	
	viewButton.pressed.connect(func() -> void:
		var p := get_tree().get_first_node_in_group("Player")
		if p:
			p.toggle_view())
	
	LevelManager.level_changed.connect(_on_level_changed)

# _style_plate
# style the panel plate
func _style_plate() -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#F6F4EC")
	s.border_color = INK
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.shadow_color = Color("#9DB0C9")      # same hard ledge as the keycaps
	s.shadow_size = 0
	s.shadow_offset = Vector2(0, 4)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	counterPanel.add_theme_stylebox_override("panel", s)

	tag.add_theme_font_size_override("font_size", 12)
	tag.add_theme_color_override("font_color", MUTED)
	num.add_theme_font_size_override("font_size", 28)
	num.add_theme_color_override("font_color", INK)
	total.add_theme_font_size_override("font_size", 14)
	total.add_theme_color_override("font_color", MUTED)
	
	tag.size_flags_vertical = Control.SIZE_SHRINK_END     # baseline-ish alignment
	total.size_flags_vertical = Control.SIZE_SHRINK_END

# style_badge
# style the bubble badge
func _style_badge() -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#F6F4EC")
	s.border_color = Color("#1B3A6B")
	s.set_border_width_all(2)
	s.set_corner_radius_all(100)            # anything >= half the size gives a full circle
	s.shadow_color = Color("#9DB0C9")       # same hard ledge as the plate
	s.shadow_size = 0
	s.shadow_offset = Vector2(0, 4)
	discPanel.add_theme_stylebox_override("panel", s)

	bubbleCount.add_theme_font_size_override("font_size", 26)
	bubbleCount.add_theme_color_override("font_color", Color("#1B3A6B"))

# _on_level_changed
# when the level changes, update the counter, and disable reload until the
# next level is ready.
func _on_level_changed(_n: int, _t: int) -> void:
	var lvl := LevelManager.current as Level
	var tutorial := lvl != null and lvl.is_tutorial
	if tutorial:
		tag.text = ""
		num.text = "TUTORIAL"
		num.add_theme_font_size_override("font_size", 18)
		total.text = ""
	else:
		tag.text = "LVL"
		num.text = "%02d" % LevelManager.index
		num.add_theme_font_size_override("font_size", 28)
		total.text = "/ %02d" % (LevelManager.LEVELS.size() - 1)
	reloadButton.disabled = lvl != null and not lvl.allow_reload

	counterPanel.pivot_offset = counterPanel.size * 0.5
	counterPanel.scale = Vector2(1.12, 1.12)
	create_tween().tween_property(counterPanel, "scale", Vector2.ONE, 0.25)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	_on_bubbles_changed(GameManager._pending_bubbles, false)

# _on_bubbles_changed
# when bubbles are updated, change the counter
func _on_bubbles_changed(total: int, animate := true) -> void:
	bubbleCount.text = str(total)
	# shrink the font for 3+ digits so it stays inside the circle
	bubbleCount.add_theme_font_size_override("font_size", 26 if total < 100 else 18)
	
	if not animate:
		return
	
	discPanel.scale = Vector2(1.25, 1.25)
	create_tween().tween_property(discPanel, "scale", Vector2.ONE, 0.25)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
