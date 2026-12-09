extends Control

# =======
# SAVES SCREEN
# Handles the save screen. Display the saves as a 3x3 grid, and show their information
# alongside an icon.
# =========

@onready var back: Button = $Back
@onready var gridSaves: GridContainer = $Grid
@onready var textColor: Color = $Grid/SaveIcon/Information.get_theme_color("font_color")

# _ready
# get all the saves and make a slot for each of them
func _ready() -> void:
	Keycap.apply(back)
	
	back.pressed.connect(ScreenManager.close)
	for c in gridSaves.get_children():
		c.queue_free()
	for i in SaveManager.SLOTS:
		gridSaves.add_child(_make_slot(i))

# _make_slot
# create a slot with the icon, the clickable icon button, the title, and the
# timestamp in which the save was created.
func _make_slot(i: int) -> Control:
	var d := SaveManager.read_slot(i)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(240, 135)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.expand_icon = true
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	
	var png := SaveManager._icon(i)
	if not d.is_empty() and FileAccess.file_exists(png):
		var img := Image.load_from_file(png)
		if img:
			btn.icon = ImageTexture.create_from_image(img)
	if d.is_empty():
		btn.text = "Empty"
		btn.disabled = true
	else:
		btn.pressed.connect(GameManager.load_slot.bind(i))
	box.add_child(btn)

	var title := Label.new()
	title.text = "Save %02d" % (i + 1)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", textColor)
	box.add_child(title)

	var stamp := Label.new()
	if d.is_empty():
		stamp.text = "—"
	else:
		var st: Dictionary = d.get("stats", {})
		var t := int(st.get("run_time", 0.0))
		var idx := int(d.level_index)
		var lvl := "Tutorial" if idx == 0 else "Level %02d" % idx
		stamp.text = "%s · %d:%02d · %d bubbles · %d moves\n%s" % [lvl, t / 60, t % 60,
			int(st.get("moves", 0)), int(st.get("bubbles", 0)),
			Time.get_datetime_string_from_unix_time(int(d.timestamp), true)]
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.add_theme_color_override("font_color", textColor)
	box.add_child(stamp)
	
	return box
