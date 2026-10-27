extends Button

func _ready() -> void:
	pivot_offset = size * 0.5
	mouse_entered.connect(func(): _pop(1.1))
	mouse_exited.connect(func(): _pop(1.0))

func _pop(s: float) -> void:
	create_tween().tween_property(self, "scale", Vector2(s, s), 0.25)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
