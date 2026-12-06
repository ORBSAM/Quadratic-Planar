extends Control

# =======
# PLAYER UI
# Handles the Player UI. Player can pause, save, or reload all from the current screen.
# =========

@onready var pauseButton : Button = $CanvasLayer/HBoxContainer/Pause
@onready var saveButton : Button = $CanvasLayer/HBoxContainer/Save
@onready var reloadButton : Button = $CanvasLayer/HBoxContainer/Reload

# _ready
# set up the primary buttons
func _ready() -> void:
	for b: Button in [pauseButton, saveButton, reloadButton]:
		b.focus_mode = Control.FOCUS_NONE   # see note below
		Keycap.apply(b)
	pauseButton.pressed.connect(GameManager.pause)
	saveButton.pressed.connect(GameManager.save_current)
	reloadButton.pressed.connect(GameManager.request_reload)
	LevelManager.level_changed.connect(_on_level_changed)

# _on_level_changed
# when the level changes, update the counter, and disable reload until the
# next level is ready.
func _on_level_changed(_n: int, _t: int) -> void:
	var lvl := LevelManager.current as Level
	var tutorial := lvl != null and lvl.is_tutorial
	$CanvasLayer/CounterPanel/Counter.text = "TUTORIAL" if tutorial else "%02d / %02d" % [LevelManager.index, LevelManager.TOTAL_LEVELS]
	$CanvasLayer/HBoxContainer/Reload.disabled = lvl != null and not lvl.allow_reload
