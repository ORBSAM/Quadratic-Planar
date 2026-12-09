extends Control

@onready var Card: PanelContainer = $Center/Card
@onready var creditsButton: Button = $Center/Card/VBox/Buttons/Credits
@onready var mainMenuButton: Button = $Center/Card/VBox/Buttons/MainMenu
@onready var statsBox: VBoxContainer = $Center/Card/VBox/Stats
@onready var titleLabel: Label = $Center/Card/VBox/Title


func _ready() -> void:
	apply_style()
	
	creditsButton.pressed.connect(func() -> void:
		ScreenManager.open(preload("res://screens/Credits.tscn"), &"menu"))   # adjust path
	mainMenuButton.pressed.connect(GameManager.quit_to_menu)

	var t := GameManager.run_time
	statsBox.add_child(_row("Time", "%d:%02d" % [int(t) / 60, int(t) % 60]))
	statsBox.add_child(_row("Resets", str(GameManager.resets)))
	statsBox.add_child(_row("Moves", str(GameManager.moves)))
	statsBox.add_child(_row("Bubbles", str(GameManager.bubbles)))
	mainMenuButton.grab_focus()
	_animate()

func _row(role: String, who: String) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)

	var r := Label.new()
	r.text = role
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("font_size", 25)
	row.add_child(r)

	var dots := Label.new()
	dots.text = ".".repeat(200)
	dots.clip_text = true
	dots.autowrap_mode = TextServer.AUTOWRAP_OFF
	dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.modulate = Color(1, 1, 1, 0.35)
	dots.add_theme_font_size_override("font_size", 25)
	row.add_child(dots)

	var n := Label.new()
	n.text = who
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.add_theme_font_size_override("font_size", 25)
	row.add_child(n)
	return row

func _animate() -> void:
	Card.modulate.a = 0.0
	await get_tree().process_frame
	Card.pivot_offset = Card.size * 0.5
	Card.scale = Vector2(0.9, 0.9)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(Card, "scale", Vector2.ONE, 0.45)
	tw.tween_property(Card, "modulate:a", 1.0, 0.3)

# apply_style
# apply styles for the buttons
func apply_style() -> void:
	Keycap.apply(mainMenuButton)
	Keycap.apply(creditsButton)
