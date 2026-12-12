extends Control

# ======
# CREDITS SCREEN
# Handles credit screen logic.
# =======

@export var scroll_speed := 55.0        # pixels per second
@export var fast_multiplier := 5.0      # while holding Space/Enter or the mouse button
@export var end_pause := 1.0            # seconds to linger before closing

# [style, text]. Styles: title, heading, name, text, space
const CREDITS := [
	["title", "Quadratic Planar"],
	["space", ""],
	["heading", "Design & Programming"],
	["name", "Sam Urgo"],
	["space", ""],
	["heading", "Music & SFX"],
	["subheading", "Music"],
	["name", "Universfield, Calm Ambient (Pixabay / CC0)"],
	["name", "marlowemusic, Dreamy Ambient (Pixabay / CC0)"],
	["name", "leberch, Ambient Cinematic (Pixabay / CC0)"],
	["subheading", "SFX"],
	["name", "aceeldon, Click Button (Pixabay / CC0)"],
	["name", "Joe Bou Khalil, micro-transient-balloon-burst-a-procedural-sound-design (Pixabay / CC0)"],
	["name", "lesiakower, minimalist-button-hover-sound-effect (Pixabay / CC0)"],
	["name", "Checholio, Golpe Ardilla (Creazilla / CC0)"],
	["name", "Freesound Community, Circuit Breaker (3 DP) (Pixabay / CC0)"],
	["name", "Freesound Community, Crumple (Pixabay / CC0)"],
	["name", "Freesound Gamestudio Material, Level Complete (Pixabay / CC0)"],
	["name", "brvhrtz, Phantom Signal Reverse (Pixabay / CC0)"],
	["name", "bolkmar, SFX Laser Beam V1 (Freesound / CC BY)"],
	["name", "Freesound Community, Sci-Fi Charge-Up (Pixabay / CC0)"],
	["name", "Freesound Community, Rolled Paper Slaipping (Pixabay / CC0)"],
	["name", "Freesound Community, Laser Bolt (Pixabay / CC0)"],
	["name", "OxidVideos, Paper Slide Short (Pixabay / CC0)"],
	["name", "Creatorshome, Tear a Paper (Pixabay / CC0)"],
	["name", "humordome, Ambient Magic Wash (Pixabay / CC0)"],
	["space", ""],
	["heading", "Visuals"],
	["subheading", "Icons"],
	["name", "Lucide (ISC)"],
	["space", ""],
	["heading", "Made With"],
	["name", "Godot Engine"],
	["space", ""],
	["heading", "Thanks for playing"],
]


# styles for the different parts of the credits
const STYLES := {
	"title":   {"size": 44, "gap": 10},
	"heading": {"size": 26, "gap": 4},
	"subheading": {"size": 20, "gap": 3},
	"name":    {"size": 15, "gap": 2},
	"text":    {"size": 10, "gap": 2}
}

var _running := false
var _finished := false

# _ready
# prepare the scene for the credits
func _ready() -> void:
	Keycap.apply($Back)
	
	$Back.pressed.connect(ScreenManager.close)
	_build()
	# wait a frame so the frame's height can be calculated
	await get_tree().process_frame
	
	$Clip/Content.position.y = $Clip.size.y
	_running = true

# _build
# build the credits within the content container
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
			
		if style == "row":
			content.add_child(_credit_row(entry[1], entry[2], STYLES[style].size))
			continue
			
		var l := Label.new()
		l.text = entry[1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", STYLES[style].size)
		if style == "heading":
			l.modulate = Color(1, 1, 1, 0.65)     # headings recede a little
		content.add_child(l)

# _process
# take user input to speed up the credits, change width if the window resizes,
# and when done, close the credits screen
func _process(delta: float) -> void:
	if not _running:
		return
		
	# keep it full width if the window resizes
	var content: Control = $Clip/Content
	content.size.x = $Clip.size.x         
	  
	var speed := scroll_speed
	if Input.is_action_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		speed *= fast_multiplier
	content.position.y -= speed * delta

	if not _finished and content.position.y + content.size.y < 0.0:
		_finished = true
		_running = false
		await get_tree().create_timer(end_pause).timeout
		ScreenManager.close()

# _credit_row
# create a row for the credits
func _credit_row(role: String, who: String, font_size: int) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)

	var r := Label.new()
	r.text = role
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("font_size", font_size)
	row.add_child(r)

	var dots := Label.new()
	dots.text = ".".repeat(200)
	dots.clip_text = true
	dots.autowrap_mode = TextServer.AUTOWRAP_OFF
	dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.modulate = Color(1, 1, 1, 0.35)
	dots.add_theme_font_size_override("font_size", font_size)
	row.add_child(dots)

	var n := Label.new()
	n.text = who
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.add_theme_font_size_override("font_size", font_size)
	row.add_child(n)
	return row
