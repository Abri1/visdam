shader_type spatial;
render_mode blend_add, depth_draw_opaque, cull_disabled, unshaded;

// Volumetric-style god rays — diagonal light shafts from above-left
// Much more visible and realistic than before

uniform float ray_count : hint_range(2.0, 12.0) = 7.0;
uniform float ray_speed : hint_range(0.01, 0.5) = 0.05;
uniform float ray_intensity : hint_range(0.0, 1.0) = 0.25;
uniform vec4 ray_color : source_color = vec4(0.45, 0.7, 0.95, 1.0);
uniform float ray_sharpness : hint_range(1.0, 8.0) = 2.5;
uniform float ray_angle : hint_range(-0.5, 0.5) = 0.15;

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

void fragment() {
	float t = TIME * ray_speed;

	// Skew UV to make rays diagonal (like light coming from above-left)
	vec2 uv = UV;
	uv.x += uv.y * ray_angle;

	float rays = 0.0;
	for (float i = 0.0; i < 12.0; i += 1.0) {
		if (i >= ray_count) break;

		// Each ray has unique properties
		float seed = hash(i * 13.7);
		float ray_center = (i + 0.5) / ray_count + sin(t * (0.3 + seed * 0.2) + seed * 6.28) * 0.08;
		float ray_width = 0.025 + seed * 0.02 + sin(t * 0.5 + i) * 0.008;

		float dist = abs(uv.x - ray_center);
		float ray = exp(-pow(dist / ray_width, ray_sharpness));

		// Stronger at top, fading toward bottom
		ray *= smoothstep(0.0, 0.1, UV.y) * smoothstep(1.0, 0.15, UV.y);

		// Brightness varies per ray
		ray *= 0.6 + seed * 0.4;

		// Slow shimmer — rays pulse gently
		ray *= 0.8 + sin(t * 2.0 + i * 1.7) * 0.2;

		rays += ray;
	}

	rays = min(rays, 1.0) * ray_intensity;

	ALBEDO = ray_color.rgb * rays;
	ALPHA = rays;
}
