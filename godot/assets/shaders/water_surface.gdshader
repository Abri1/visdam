shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded;

// Water surface with multiple ripple bands for depth
// Top edge undulates, with layered ripple lines fading downward

uniform vec4 line_color : source_color = vec4(0.45, 0.65, 0.85, 0.35);
uniform vec4 glow_color : source_color = vec4(0.15, 0.3, 0.5, 0.1);
uniform float speed : hint_range(0.1, 2.0) = 0.4;
uniform float wave_scale : hint_range(1.0, 15.0) = 4.5;
uniform float wave_height : hint_range(0.0, 1.0) = 0.1;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	float t = TIME * speed;
	float x = VERTEX.x;
	float wave = sin(x * wave_scale + t) * wave_height;
	wave += sin(x * wave_scale * 2.3 + t * 1.4) * wave_height * 0.35;
	wave += cos(x * wave_scale * 0.7 + t * 0.6) * wave_height * 0.2;
	float influence = 1.0 - smoothstep(0.0, 0.4, UV.y);
	VERTEX.y += wave * influence;
}

void fragment() {
	float t = TIME * speed;

	// === Primary waterline (top edge) ===
	float line1 = exp(-UV.y * UV.y * 80.0);
	float shimmer1 = sin(UV.x * wave_scale * 5.0 + t * 1.2) * 0.5 + 0.5;
	shimmer1 *= sin(UV.x * wave_scale * 3.0 + t * 0.8 + 2.0) * 0.5 + 0.5;

	// === Secondary ripple band (slightly below) ===
	float band2_pos = 0.2;
	float line2 = exp(-pow(UV.y - band2_pos, 2.0) * 120.0);
	float shimmer2 = sin(UV.x * wave_scale * 4.0 + t * 0.9 + 1.0) * 0.5 + 0.5;
	shimmer2 *= sin(UV.x * wave_scale * 2.5 + t * 1.1 + 3.0) * 0.5 + 0.5;

	// === Third ripple band (further down, fainter) ===
	float band3_pos = 0.4;
	float line3 = exp(-pow(UV.y - band3_pos, 2.0) * 150.0);
	float shimmer3 = sin(UV.x * wave_scale * 3.5 + t * 0.7 + 2.5) * 0.5 + 0.5;
	shimmer3 *= sin(UV.x * wave_scale * 2.0 + t * 1.3 + 1.5) * 0.5 + 0.5;

	// === Fourth ripple (very faint, deep) ===
	float band4_pos = 0.6;
	float line4 = exp(-pow(UV.y - band4_pos, 2.0) * 180.0);
	float shimmer4 = sin(UV.x * wave_scale * 3.0 + t * 0.6 + 4.0) * 0.5 + 0.5;

	// === Noise-based caustic pattern between the lines ===
	float caustic = noise(vec2(UV.x * 8.0 + t * 0.3, UV.y * 12.0 + t * 0.2));
	caustic *= noise(vec2(UV.x * 6.0 - t * 0.4, UV.y * 8.0 + t * 0.15));
	caustic = pow(caustic, 1.5) * 0.4;

	// Fade everything with depth
	float depth_fade = 1.0 - smoothstep(0.0, 0.85, UV.y);

	// === Combine colors ===
	vec3 color = line_color.rgb * (0.5 + shimmer1 * 0.5) * line1;
	color += line_color.rgb * (0.4 + shimmer2 * 0.4) * line2 * 0.7;
	color += line_color.rgb * (0.3 + shimmer3 * 0.3) * line3 * 0.45;
	color += line_color.rgb * (0.25 + shimmer4 * 0.25) * line4 * 0.25;
	color += glow_color.rgb * caustic * depth_fade;

	// Sparkle on primary line
	float sparkle = pow(shimmer1, 8.0) * line1 * 0.4;
	sparkle += pow(shimmer2, 6.0) * line2 * 0.2;
	color += vec3(sparkle);

	// === Alpha ===
	float alpha = line1 * line_color.a * (0.6 + shimmer1 * 0.4);
	alpha += line2 * line_color.a * 0.45 * (0.5 + shimmer2 * 0.3);
	alpha += line3 * line_color.a * 0.25 * (0.4 + shimmer3 * 0.2);
	alpha += line4 * line_color.a * 0.12;
	alpha += caustic * glow_color.a * depth_fade;

	// Soft bottom fade
	alpha *= smoothstep(1.0, 0.7, UV.y);

	ALBEDO = color;
	ALPHA = alpha;
}
