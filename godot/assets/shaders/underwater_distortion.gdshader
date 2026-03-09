shader_type canvas_item;

// Full-screen underwater distortion — makes everything gently warp
// like looking through rippling water

uniform float distortion_strength : hint_range(0.0, 0.02) = 0.003;
uniform float wave_speed : hint_range(0.1, 3.0) = 0.8;
uniform float wave_scale_x : hint_range(1.0, 30.0) = 12.0;
uniform float wave_scale_y : hint_range(1.0, 30.0) = 8.0;
uniform float chromatic_amount : hint_range(0.0, 0.005) = 0.0008;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;

void fragment() {
	float t = TIME * wave_speed;
	vec2 uv = SCREEN_UV;

	// Layered sine waves for organic distortion
	float wave1 = sin(uv.y * wave_scale_y + t) * cos(uv.x * wave_scale_x * 0.5 + t * 0.7);
	float wave2 = sin(uv.x * wave_scale_x + t * 1.3) * cos(uv.y * wave_scale_y * 0.7 + t * 0.5);
	float wave3 = sin((uv.x + uv.y) * wave_scale_x * 0.3 + t * 0.4) * 0.5;

	vec2 distortion = vec2(
		wave1 * 0.6 + wave2 * 0.3 + wave3 * 0.1,
		wave2 * 0.6 + wave1 * 0.3 + wave3 * 0.1
	) * distortion_strength;

	// Subtle chromatic aberration — slight color fringing through water
	float r = texture(screen_texture, uv + distortion + vec2(chromatic_amount, 0.0)).r;
	float g = texture(screen_texture, uv + distortion).g;
	float b = texture(screen_texture, uv + distortion - vec2(chromatic_amount, 0.0)).b;

	COLOR = vec4(r, g, b, 1.0);
}
