shader_type spatial;
render_mode blend_add, cull_disabled, unshaded;

// Tap ripple — concentric rings expanding from a point
// Like tapping on glass and seeing the impact ripple outward

uniform float time_alive : hint_range(0.0, 2.0) = 0.0;
uniform float max_radius : hint_range(0.5, 3.0) = 1.5;
uniform float duration : hint_range(0.3, 2.0) = 0.8;
uniform vec4 ripple_color : source_color = vec4(0.5, 0.7, 0.9, 0.4);
uniform float ring_count : hint_range(1.0, 5.0) = 3.0;

void fragment() {
	float progress = clamp(time_alive / duration, 0.0, 1.0);

	// Distance from center of the quad
	vec2 center_uv = UV - vec2(0.5);
	float dist = length(center_uv) * 2.0;  // 0 at center, 1 at edge

	// Current ripple radius expands over time
	float current_radius = progress * max_radius;

	// Multiple concentric rings
	float rings = 0.0;
	for (float i = 0.0; i < 5.0; i += 1.0) {
		if (i >= ring_count) break;
		float ring_radius = current_radius - i * 0.12;
		if (ring_radius < 0.0) continue;
		float ring_dist = abs(dist - ring_radius * 0.7);
		float ring = exp(-ring_dist * ring_dist * 200.0);
		// Inner rings are fainter
		ring *= (1.0 - i / ring_count) * 0.8 + 0.2;
		rings += ring;
	}

	// Fade out over lifetime
	float fade = 1.0 - progress;
	fade = fade * fade;  // quadratic fade

	// Fade at edges of the quad
	float edge_fade = 1.0 - smoothstep(0.4, 0.5, dist);

	float alpha = rings * fade * edge_fade * ripple_color.a;

	ALBEDO = ripple_color.rgb;
	ALPHA = alpha;
}
