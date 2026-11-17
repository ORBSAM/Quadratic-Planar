class_name EnvBuilder

# =======
# ENV BUILDER
# Build the environment for the other realm.
# =========

# make
# create the environment for the other realm!
static func make(bg: Color, ambient_energy := 0.8, fog_density := 0.01) -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = bg
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = bg
	e.ambient_light_energy = ambient_energy
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.fog_enabled = true
	e.fog_light_color = bg
	e.fog_density = fog_density
	e.glow_enabled = true
	e.glow_hdr_threshold = 1.3
	e.glow_intensity = 0.6
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	return e
