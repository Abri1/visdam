shader_type canvas_item;

// Vignette + color grading — darkens edges, adds underwater color tone
// Gives that "looking through a tank" framing

uniform float vignette_strength : hint_range(0.0, 1.0) = 0.45;
uniform float vignette_radius : hint_range(0.5, 1.5) = 0.85;
uniform vec4 vignette_color : source_color = vec4(0.01, 0.04, 0.08, 1.0);
uniform vec4 tint_color : source_color = vec4(0.85, 0.92, 1.0, 1.0);
uniform float tint_strength : hint_range(0.0, 0.5) = 0.08;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;

void fragment() {
	vec4 color = texture(screen_texture, SCREEN_UV);

	// Vignette — darken edges
	vec2 center = SCREEN_UV - vec2(0.5);
	float dist = length(center) * 1.4;
	float vignette = smoothstep(vignette_radius, vignette_radius - 0.4, dist);
	vignette = mix(1.0, vignette, vignette_strength);

	color.rgb *= vignette;
	color.rgb = mix(color.rgb, vignette_color.rgb, (1.0 - vignette) * 0.5);

	// Subtle blue tint — underwater color grading
	color.rgb = mix(color.rgb, color.rgb * tint_color.rgb, tint_strength);

	COLOR = color;
}
