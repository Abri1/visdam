shader_type canvas_item;

// Lightweight water caustics shader — minimal GPU cost
uniform float caustic_speed : hint_range(0.0, 2.0) = 0.5;
uniform float caustic_intensity : hint_range(0.0, 0.3) = 0.05;
uniform vec4 water_tint : source_color = vec4(0.05, 0.15, 0.35, 0.12);
uniform float wave_scale : hint_range(1.0, 20.0) = 8.0;

float caustic(vec2 uv, float time) {
	vec2 p = uv * wave_scale;
	float t = time * caustic_speed;
	float c = 0.0;
	c += sin(p.x * 1.5 + t) * 0.5 + 0.5;
	c += sin(p.y * 1.7 - t * 0.8) * 0.5 + 0.5;
	c += sin((p.x + p.y) * 1.1 + t * 0.6) * 0.5 + 0.5;
	c /= 3.0;
	return c;
}

void fragment() {
	float c = caustic(UV, TIME);
	vec4 caustic_color = vec4(vec3(c * caustic_intensity), 0.0);
	COLOR = water_tint + caustic_color;
	COLOR.a = water_tint.a + c * 0.03;
}
