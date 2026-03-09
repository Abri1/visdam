shader_type spatial;
render_mode blend_add, depth_draw_opaque, cull_back, unshaded;

// Animated caustic light patterns on the sand floor
// More realistic — uses Voronoi-like pattern instead of just noise

uniform float speed : hint_range(0.1, 2.0) = 0.4;
uniform float scale : hint_range(1.0, 15.0) = 6.0;
uniform float intensity : hint_range(0.0, 1.0) = 0.2;
uniform vec4 caustic_color : source_color = vec4(0.4, 0.7, 1.0, 1.0);

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float voronoi(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = fract(uv);
	float min_dist = 1.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 neighbor = vec2(float(x), float(y));
			vec2 point = hash2(i + neighbor);
			point = 0.5 + 0.5 * sin(TIME * speed * 0.8 + 6.2831 * point);
			float d = length(neighbor + point - f);
			min_dist = min(min_dist, d);
		}
	}
	return min_dist;
}

void fragment() {
	float t = TIME * speed;
	vec2 uv = UV * scale;

	// Two layers of voronoi at different scales for complex caustics
	float v1 = voronoi(uv + vec2(t * 0.1, t * 0.05));
	float v2 = voronoi(uv * 1.5 + vec2(-t * 0.08, t * 0.12));

	// Combine and shape into bright caustic lines
	float c = pow(1.0 - v1, 3.0) * 0.7 + pow(1.0 - v2, 3.0) * 0.3;
	c *= intensity;

	// Brighter in the center, dimmer at edges
	float center_fade = 1.0 - length(UV - vec2(0.5)) * 0.8;
	c *= max(center_fade, 0.3);

	ALBEDO = caustic_color.rgb * c;
	ALPHA = c;
}
