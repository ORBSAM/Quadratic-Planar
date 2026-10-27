class_name TileRules

const RULES := {
	&"normal": {},
	&"ice":    {"slide": true},
	&"hazard": {"deadly": true},
	&"exit":   {"exit": true},
	&"wall":   {"solid": true},
}

static func get_rule(tile_name: StringName) -> Dictionary:
	return RULES.get(tile_name, {})
