class_name TileRules

# =======
# TILE RULES
# The unique rules per each tile. Read by the player scripts and the level scripts
# to be handled there.
# =========

const RULES := {
	&"Normal": {},
	&"Ice": {"slide": true},
	&"Hazard": {"deadly": true},
	&"Exit": {"exit": true},
	&"Wall": {},
	&"LazerBlock": {},
	&"LazerFloor": {},
	&"Spike": {"deadly": true},
	&"Gravity": {"flip_gravity": true},
	&"Gate": {"portal": true, "passable": true},
	&"Ceiling": {},
	&"CeilingGravity": {"flip_gravity": true},
}

static func get_rule(tile_name: StringName) -> Dictionary:
	return RULES.get(tile_name, {})
