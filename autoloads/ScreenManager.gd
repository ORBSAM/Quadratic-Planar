extends CanvasLayer

# =======
# SCREEN MANAGER
# Handles every screen in the game, and helps them route back to the appropriate screens
# wherever necessary. Also handles some audio and the bubble overlay seen on most screens.
# =======

signal emptied   # fires the moment the last screen starts closing

const BACKDROP := preload("res://screens/BubbleBackground.tscn")   # adjust path
const FADE := 0.25

const PAPER := Color("#E4E7EA")
const BASE_ALPHA := {&"menu": 1.0, &"game": 0.9}   
# game: faint hint of the level, menu: fully opaque

var _curtain := ColorRect.new()


var _stack: Array[Dictionary] = []
var _busy := false

# context
# where is the screen in the stack?
var context: StringName:
	get: return _stack.back().context if not _stack.is_empty() else &""

# _ready
# set up the screens
func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS   # works while the game is paused
	
	_curtain.color = PAPER
	_curtain.modulate.a = 0.0
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_curtain)

# fade_to
# set up fade
func fade_to(alpha: float, time: float) -> void:
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_curtain, "modulate:a", alpha, time)
	await tw.finished

# is_open
# if it's open, that means the stack's not empty
func is_open() -> bool:
	return not _stack.is_empty()

# open
# open a screen
func open(scene: PackedScene, ctx: StringName = &"menu", bubbles_interactive := false) -> void:
	if scene == null:
		push_error("ScreenManager.open: scene is null")
		return
	
	var shell := Control.new()
	shell.process_mode = Node.PROCESS_MODE_ALWAYS
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.mouse_filter = Control.MOUSE_FILTER_STOP
	shell.modulate.a = 0.0

	var base := ColorRect.new()
	base.color = Color(PAPER, BASE_ALPHA.get(ctx, 1.0))
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.add_child(base)
	
	var backdrop := BACKDROP.instantiate()
	backdrop.interactive = bubbles_interactive   # set before add_child, since _spawn runs in _ready
	shell.add_child(backdrop)
	
	var screen := scene.instantiate()
	for cl in screen.find_children("*", "CanvasLayer", true, false):
		push_warning("Screen '%s' contains a CanvasLayer (%s)." % [screen.name, screen.get_path_to(cl)])
	shell.add_child(screen)
	
	if screen is Control:
		screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shell)

	var below = _stack.back() if not _stack.is_empty() else null
	_stack.push_back({"shell": shell, "context": ctx})

	var tw := shell.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(shell, "modulate:a", 1.0, FADE)
	await tw.finished
	if below and is_instance_valid(below.shell):
		below.shell.visible = false

# close
# close a screen
func close() -> void:
	if _stack.is_empty():
		return
	var top: Dictionary = _stack.pop_back()
	if _stack.is_empty():
		emptied.emit()
	else:
		_stack.back().shell.visible = true
	var shell: Control = top.shell
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE   # stop eating clicks while fading out
	var tw := shell.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(shell, "modulate:a", 0.0, FADE)
	await tw.finished
	shell.queue_free()

# close_all
# close all screens
func close_all() -> void:
	for e in _stack:
		e.shell.queue_free()
	_stack.clear()
	emptied.emit()

# _dump
func _dump(n: Node, depth: int) -> void:
	var line := "  ".repeat(depth) + n.name + " (" + n.get_class() + ")"
	if n is Control:
		line += "  rect=" + str(n.get_global_rect()) + " filter=" + str(n.mouse_filter) + " visible=" + str(n.is_visible_in_tree())
	line += "  process=" + str(n.process_mode)
	print(line)
	for c in n.get_children():
		_dump(c, depth + 1)

# _unhandled_input
func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
