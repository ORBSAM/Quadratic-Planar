class_name TileRules

const RULES := {
	&"Normal": {},
	&"Ice":    {"slide": true},
	&"Hazard": {"deadly": true},
	&"Exit":   {"exit": true},
	&"Wall":   {"solid": true},
	&"LazerBlock": {"solid": true},
	&"Spike": {"deadly": true}
}

static func get_rule(tile_name: StringName) -> Dictionary:
	return RULES.get(tile_name, {})
