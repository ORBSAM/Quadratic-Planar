global uniform vec3 player_pos;

// Returns 1.0 normally, fading to 0.0 for surfaces between the camera and the player.
float occlusion_alpha(vec3 wpos, mat4 inv_view, float radius) {
	if (radius <= 0.0) return 1.0;
	vec3 fwd = normalize(-inv_view[2].xyz);      // camera look direction
	vec3 rel = wpos - player_pos;
	float along = dot(rel, fwd);                 // negative = closer to the camera than the player
	float perp = length(rel - fwd * along);      // distance from the player's line of sight
	float in_front = step(along, -0.6);
	float f = smoothstep(radius * 0.55, radius, perp);
	return mix(1.0, f, in_front);
}