shader_type canvas_item;

// Subtle animated water gradient for UI background.
// Gives the app a serene underwater feel without being distracting.

uniform vec4 color_top : source_color = vec4(0.035, 0.08, 0.13, 1.0);
uniform vec4 color_bottom : source_color = vec4(0.01, 0.02, 0.045, 1.0);
uniform float wave_intensity : hint_range(0.0, 0.02) = 0.004;
uniform float wave_speed : hint_range(0.0, 1.0) = 0.15;

void fragment() {
	float t = UV.y;

	// Very subtle wave distortion
	float wave1 = sin(UV.x * 6.0 + TIME * wave_speed) * wave_intensity;
	float wave2 = sin(UV.x * 10.0 - TIME * wave_speed * 0.7 + 1.5) * wave_intensity * 0.5;
	t += wave1 + wave2;
	t = clamp(t, 0.0, 1.0);

	vec4 col = mix(color_top, color_bottom, t);

	// Very faint caustic-like shimmer at the top
	float caustic = sin(UV.x * 20.0 + TIME * 0.3) * sin(UV.x * 14.0 - TIME * 0.2);
	caustic = max(caustic, 0.0) * 0.015 * (1.0 - UV.y);
	col.rgb += caustic;

	COLOR = col;
}
