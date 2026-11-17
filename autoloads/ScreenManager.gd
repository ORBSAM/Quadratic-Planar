# screen_manager.gd (autoload "ScreenManager")
extends CanvasLayer

signal emptied   # fires the moment the last screen starts closing

const BACKDROP := preload("res://screens/BubbleBackground.tscn")   # adjust path
const FADE := 0.25

const PAPER := Color("#E4E7EA")
const BASE_ALPHA := {&"menu": 1.0, &"game": 0.9}   
# game: faint hint of the level, menu: fully opaque

var _curtain := ColorRect.new()


var _stack: Array[Dictionary] = []
var _busy := false

var context: StringName:
	get: return _stack.back().context if not _stack.is_empty() else &""

func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS   # works while the game is paused
	
	_curtain.color = PAPER
	_curtain.modulate.a = 0.0
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_curtain)

func fade_to(alpha: float, time: float) -> void:
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_curtain, "modulate:a", alpha, time)
	await tw.finished

func is_open() -> bool:
	return not _stack.is_empty()

func open(scene: PackedScene, ctx: StringName = &"menu") -> void:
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
	shell.add_child(BACKDROP.instantiate())
	var screen := scene.instantiate()
	shell.add_child(screen)
	screen.move_to_front()
	if screen is Control:
		screen.mouse_filter = Control.MOUSE_FILTER_IGNORE   # don't block bubble popping
	add_child(shell)

	var below = _stack.back() if not _stack.is_empty() else null
	_stack.push_back({"shell": shell, "context": ctx})

	var tw := shell.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(shell, "modulate:a", 1.0, FADE)
	await tw.finished
	if below and is_instance_valid(below.shell):
		below.shell.visible = false
	
	_hunt_overlays(shell)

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

func close_all() -> void:
	for e in _stack:
		e.shell.queue_free()
	_stack.clear()
	emptied.emit()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and is_open():
		print("--- click at ", event.position, "  shells in stack: ", _stack.size())
		_dump(_stack.back().shell, 0)

func _dump(n: Node, depth: int) -> void:
	var line := "  ".repeat(depth) + n.name + " (" + n.get_class() + ")"
	if n is Control:
		line += "  rect=" + str(n.get_global_rect()) + " filter=" + str(n.mouse_filter) + " visible=" + str(n.is_visible_in_tree())
	line += "  process=" + str(n.process_mode)
	print(line)
	for c in n.get_children():
		_dump(c, depth + 1)

func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

func _hunt_overlays(shell: Control) -> void:
	await get_tree().process_frame
	var vp := get_viewport().get_visible_rect().size
	for c: Control in shell.find_children("*", "Control", true, false):
		var r := c.get_global_rect()
		if r.size.x < vp.x * 0.9 or r.size.y < vp.y * 0.9:
			continue
		var info := ""
		if c is ColorRect:
			info = " color=" + str(c.color)
		elif c is Panel or c is PanelContainer:
			info = " (draws a stylebox)"
		print("FULLSCREEN: ", shell.get_path_to(c), " ", c.get_class(), info, " modulate.a=", c.modulate.a)
