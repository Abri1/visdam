// Glassmorphism background blur for UI panels.
// Apply as CanvasItem ShaderMaterial on a ColorRect behind the tray/card.
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float blur_radius  : hint_range(0.0, 8.0)  = 3.5;
uniform vec4  tint_color   : source_color           = vec4(0.03, 0.06, 0.1, 0.78);

void fragment() {
	vec2 ps = vec2(1.0) / vec2(textureSize(screen_texture, 0));

	// 5x5 Gaussian blur
	vec4  sum   = vec4(0.0);
	float total = 0.0;

	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			float w  = exp(-float(x * x + y * y) * 0.18);
			vec2  uv = SCREEN_UV + vec2(float(x), float(y)) * ps * blur_radius * 2.5;
			sum   += texture(screen_texture, uv) * w;
			total += w;
		}
	}
	sum /= total;

	// Blend blurred screen with tint
	vec3 blurred = sum.rgb;
	COLOR = vec4(mix(blurred, tint_color.rgb, tint_color.a), 1.0);
}
