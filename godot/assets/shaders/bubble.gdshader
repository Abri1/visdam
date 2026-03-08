shader_type canvas_item;

// Simple bubble shader — translucent circle with highlight
uniform float wobble_speed : hint_range(0.0, 5.0) = 2.0;
uniform float wobble_amount : hint_range(0.0, 0.1) = 0.02;

void vertex() {
	VERTEX.x += sin(TIME * wobble_speed + VERTEX.y * 0.1) * wobble_amount * 10.0;
}

void fragment() {
	vec2 center = vec2(0.5, 0.5);
	float dist = distance(UV, center);

	// Main bubble body
	float alpha = smoothstep(0.5, 0.45, dist) * 0.3;

	// Edge highlight
	float edge = smoothstep(0.45, 0.5, dist) * smoothstep(0.52, 0.5, dist);
	alpha += edge * 0.6;

	// Specular highlight
	float highlight = smoothstep(0.15, 0.0, distance(UV, vec2(0.35, 0.35)));
	alpha += highlight * 0.4;

	COLOR = vec4(0.7, 0.85, 1.0, alpha);
}
