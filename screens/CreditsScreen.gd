extends Control

# ======
# CREDITS SCREEN
# Handles credit screen logic.
# =========


@export var scroll_speed := 55.0        # pixels per second
@export var fast_multiplier := 5.0      # while holding Space/Enter or the mouse button
@export var end_pause := 1.0            # seconds to linger before closing

# [style, text]. Styles: title, heading, name, text, space
const CREDITS := [
	["title", "YOUR GAME TITLE"],
	["space", ""],
	["heading", "Design & Programming"],
	["name", "Your Name"],
	["space", ""],
	["heading", "Music & Sound"],
	["name", "Artist, Track Name (source / license)"],
	["space", ""],
	["heading", "Fonts"],
	["name", "Font Name (OFL)"],
	["space", ""],
	["heading", "Made With"],
	["name", "Godot Engine"],
	["space", ""],
	["text", "Thanks for playing"],
]

# styles for the different parts of the credits
const STYLES := {
	"title":   {"size": 44, "gap": 10},
	"heading": {"size": 26, "gap": 4},
	"name":    {"size": 20, "gap": 2},
	"text":    {"size": 20, "gap": 2},
}

var _running := false
var _finished := false

# _ready
func _ready() -> void:
	$Back.pressed.connect(ScreenManager.close)
	_build()
	# wait a frame so the frame's height can be calculated
	await get_tree().process_frame
	
	$Clip/Content.position.y = $Clip.size.y
	_running = true

func _build() -> void:
	var content: VBoxContainer = $Clip/Content
	content.add_theme_constant_override("separation", 10)
	for entry in CREDITS:
		var style: String = entry[0]
		if style == "space":
			var gap := Control.new()
			gap.custom_minimum_size.y = 56
			content.add_child(gap)
			continue
		var l := Label.new()
		l.text = entry[1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", STYLES[style].size)
		if style == "heading":
			l.modulate = Color(1, 1, 1, 0.65)     # headings recede a little
		content.add_child(l)

func _process(delta: float) -> void:
	if not _running:
		return
	var content: Control = $Clip/Content
	content.size.x = $Clip.size.x             # keep it full width if the window resizes
	var speed := scroll_speed
	if Input.is_action_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		speed *= fast_multiplier
	content.position.y -= speed * delta

	if not _finished and content.position.y + content.size.y < 0.0:
		_finished = true
		_running = false
		await get_tree().create_timer(end_pause).timeout
		ScreenManager.close()
