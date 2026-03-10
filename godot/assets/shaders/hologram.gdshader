// Hologram ghost shader — semi-transparent blue with Fresnel rim glow and pulse.
// Attach as ShaderMaterial override on any MeshInstance3D for placement preview.
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 rim_color : source_color = vec4(0.1, 0.55, 1.0, 1.0);
uniform float rim_power : hint_range(0.5, 8.0) = 2.5;
uniform float pulse_speed : hint_range(0.1, 5.0) = 1.8;
uniform float pulse_intensity : hint_range(0.0, 0.5) = 0.22;
uniform float base_alpha : hint_range(0.0, 0.5) = 0.15;
uniform float scanline_density : hint_range(0.0, 50.0) = 18.0;
uniform float scanline_strength : hint_range(0.0, 0.5) = 0.12;

void fragment() {
	vec3 normal = normalize(NORMAL);
	vec3 view = normalize(VIEW);

	// Fresnel rim — bright at edges
	float fresnel = clamp(1.0 - dot(normal, -view), 0.0, 1.0);
	fresnel = pow(fresnel, rim_power);

	// Pulsating glow
	float pulse = sin(TIME * pulse_speed) * 0.5 + 0.5;

	// Horizontal scanlines using world-space UV
	float scanline = sin(FRAGCOORD.y * scanline_density) * 0.5 + 0.5;
	float scan_mask = 1.0 - scanline * scanline_strength;

	float alpha = (base_alpha + fresnel * (0.65 + pulse * pulse_intensity)) * scan_mask;

	ALBEDO = rim_color.rgb * (1.0 + pulse * 0.3);
	ALPHA = clamp(alpha, 0.0, 0.88);
}
