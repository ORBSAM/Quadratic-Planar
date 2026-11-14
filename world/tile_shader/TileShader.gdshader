shader_type spatial;

uniform float fade_radius = 2.2; 
global uniform float Toon;

#include "res://world/tile_shader/OccFade.gdshaderinc"
global uniform float ceiling_alpha;
uniform float is_ceiling = 0.0;   

uniform vec4 paper_color : source_color = vec4(0.96, 0.95, 0.90, 1.0);
uniform vec4 line_color  : source_color = vec4(0.35, 0.55, 0.80, 1.0);
uniform vec4 tint        : source_color = vec4(1.0);
uniform float line_width = 0.03;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 base = paper_color.rgb * tint.rgb;
	if (abs(world_normal.y) > 0.5) {
		vec2 f = min(fract(world_pos.xz), 1.0 - fract(world_pos.xz));
		float line = 1.0 - step(line_width, min(f.x, f.y));
		base = mix(base, line_color.rgb, line * 0.8);
	} else {
		base *= 0.85; // slightly darker sides read as paper thickness
	}
	ALBEDO = base;
	ROUGHNESS = 1.0;
	ALPHA = occlusion_alpha(world_pos, INV_VIEW_MATRIX, fade_radius) * mix(1.0, ceiling_alpha, is_ceiling);
	ALPHA_HASH_SCALE = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// 3-band ramp with crisp edges
	float toon = smoothstep(0.0, 0.02, ndl) * 0.45
	           + smoothstep(0.45, 0.47, ndl) * 0.55;
	float soft = clamp(ndl, 0.0, 1.0);
	DIFFUSE_LIGHT += mix(soft, toon, Toon) * LIGHT_COLOR * ATTENUATION / PI;
}