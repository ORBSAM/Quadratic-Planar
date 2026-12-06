extends Control

# ==========
# LEVEL SELECT LOGIC
# Handles the logic for the level select. Similar to the saves screen, but
# the player instead enters that level at the start; no cell states to load.
# ==========

@onready var textColor: Color = $Grid/SaveIcon/Information.get_theme_color("font_color")


const THUMB_SIZE := Vector2i(384, 216)

# path -> Texture2D. Static, so thumbnails render once per run, not once per visit.
static var _thumbs := {}

# _ready
# handle the buttons
func _ready() -> void:
	Keycap.apply($Back)
	
	$Back.pressed.connect(ScreenManager.close)
	for c in $Grid.get_children():
		c.queue_free()

	var slots: Array[Button] = []
	for i in LevelManager.LEVELS.size():
		var s := _make_slot(i)
		$Grid.add_child(s.box)
		slots.append(s.btn)

	# fill in thumbnails one at a time so the screen opens instantly
	for i in slots.size():
		var tex := await _get_thumb(LevelManager.LEVELS[i])
		if not is_inside_tree():
			return                      # screen was closed mid-render
		if tex and is_instance_valid(slots[i]):
			slots[i].icon = tex
			slots[i].text = ""

# _make_slot
# make the slots for the saves. create the buttons, title, and get the thumbnail for the
# box.
func _make_slot(i: int) -> Dictionary:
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
	btn.text = "..."
	btn.pressed.connect(GameManager.play_level.bind(i))
	box.add_child(btn)

	var title := Label.new()
	title.text = "Tutorial" if i == 0 else "Level %02d" % i
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", textColor)

	box.add_child(title)
	return {"box": box, "btn": btn}

# _get_thumb
# create the thumbnail for the level based on the level's "menushot" object
func _get_thumb(path: String) -> Texture2D:
	if _thumbs.has(path):
		return _thumbs[path]

	var packed := load(path) as PackedScene
	if packed == null:
		return null

	# stale globals from a previous play session would fade or hide tiles in the shot
	RenderingServer.global_shader_parameter_set("player_pos", Vector3(9999, 9999, 9999))
	RenderingServer.global_shader_parameter_set("ceiling_alpha", 0.0)

	var vp := SubViewport.new()
	vp.size = THUMB_SIZE
	vp.own_world_3d = true                       # separate world: no mixing with the menu showcase
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)                                # must be in the tree before the level's _ready runs

	var lvl := packed.instantiate() as Level
	lvl.spawn_player = false
	vp.add_child(lvl)

	var cam := Camera3D.new()
	vp.add_child(cam)
	var game_cam := lvl.get_node_or_null("Camera3D") as Camera3D
	if game_cam:
		cam.projection = game_cam.projection
		cam.size = game_cam.size
		cam.fov = game_cam.fov
		cam.near = game_cam.near
		cam.far = game_cam.far
	
	var shot := lvl.get_node_or_null("MenuShot") as Node3D
	if shot:
		cam.global_transform = shot.global_transform
	elif game_cam:
		cam.global_transform = game_cam.global_transform
	cam.current = true

	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		return null
	
	var tex := ImageTexture.create_from_image(vp.get_texture().get_image())
	vp.queue_free()
	_thumbs[path] = tex
	return tex
