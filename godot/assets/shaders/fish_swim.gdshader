shader_type spatial;

// Fish swimming animation
// Supports both textured models (dory) and vertex-colored models (clownfish etc.)
// Uses normalized body position so it works regardless of model size/orientation.

uniform float swim_speed : hint_range(0.0, 10.0) = 3.0;
uniform float swim_intensity : hint_range(0.0, 0.5) = 0.08;
uniform float wave_length : hint_range(0.5, 5.0) = 2.0;
uniform float tail_bias : hint_range(0.5, 3.0) = 1.5;

// Fin flutter
uniform float fin_speed : hint_range(0.0, 15.0) = 8.0;
uniform float fin_intensity : hint_range(0.0, 0.3) = 0.04;
uniform float fin_threshold : hint_range(0.0, 1.0) = 0.3;

// Breathing pulse
uniform float breathe_speed : hint_range(0.0, 5.0) = 1.2;
uniform float breathe_amount : hint_range(0.0, 0.1) = 0.015;

// Shimmer / iridescence
uniform float shimmer_strength : hint_range(0.0, 1.0) = 0.15;
uniform float shimmer_speed : hint_range(0.0, 3.0) = 0.8;
uniform vec3 shimmer_tint : source_color = vec3(0.3, 0.5, 0.9);

// Material — texture is optional, albedo_color used as fallback or tint
uniform sampler2D albedo_tex : source_color;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform bool has_texture = false;

// Model extents for normalization — set from GDScript per mesh
uniform float mesh_z_min = -1.0;
uniform float mesh_z_max = 1.0;
uniform float mesh_x_max = 1.0;

varying float v_body_pos;

void vertex() {
	// Normalize body_pos to roughly -1..1 along the fish's length (Z axis)
	float z_range = max(mesh_z_max - mesh_z_min, 0.001);
	float body_pos = (VERTEX.z - (mesh_z_min + mesh_z_max) * 0.5) / (z_range * 0.5);
	// Normalize lateral to 0..1
	float lateral = clamp(abs(VERTEX.x) / max(mesh_x_max, 0.001), 0.0, 1.0);
	v_body_pos = body_pos;

	// Scale displacement by mesh size so it's proportional
	float disp_scale = z_range * 0.5;

	// ── Main body undulation ──
	float bend = pow(abs(body_pos), tail_bias) * sign(body_pos);
	float wave = sin(TIME * swim_speed + body_pos * wave_length) * swim_intensity;
	VERTEX.x += wave * bend * disp_scale;

	// Secondary wave for organic feel
	float wave2 = sin(TIME * swim_speed * 1.7 + body_pos * wave_length * 1.5 + 1.0) * swim_intensity * 0.25;
	VERTEX.y += wave2 * bend * disp_scale;

	// ── Pectoral fin flutter ──
	if (lateral > fin_threshold) {
		float fin_factor = (lateral - fin_threshold) / (1.0 - fin_threshold);
		float flutter = sin(TIME * fin_speed + body_pos * 3.0) * fin_intensity * fin_factor;
		VERTEX.y += flutter * disp_scale;
		VERTEX.x += sin(TIME * fin_speed * 0.7) * fin_intensity * 0.3 * sign(VERTEX.x) * fin_factor * disp_scale;
	}

	// ── Breathing pulse ──
	float breathe = 1.0 + sin(TIME * breathe_speed) * breathe_amount;
	float breathe_mask = 1.0 - smoothstep(0.0, 0.8, abs(body_pos));
	VERTEX.x *= mix(1.0, breathe, breathe_mask);
	VERTEX.y *= mix(1.0, breathe, breathe_mask * 0.5);
}

void fragment() {
	// Use texture if available, otherwise use vertex color (COLOR) with albedo tint
	vec3 base_color;
	float alpha;
	if (has_texture) {
		vec4 tex_color = texture(albedo_tex, UV);
		base_color = tex_color.rgb * albedo_color.rgb;
		alpha = tex_color.a * albedo_color.a;
	} else {
		base_color = COLOR.rgb * albedo_color.rgb;
		alpha = COLOR.a * albedo_color.a;
	}

	// ── Shimmer / iridescence ──
	float shimmer_wave = sin(v_body_pos * 6.0 + TIME * shimmer_speed) * 0.5 + 0.5;
	float fresnel = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	vec3 shimmer = shimmer_tint * shimmer_wave * fresnel * shimmer_strength;

	float spec_ripple = pow(shimmer_wave, 4.0) * fresnel * 0.3;

	ALBEDO = base_color + shimmer;
	SPECULAR = 0.4 + spec_ripple;
	ROUGHNESS = 0.35 - fresnel * 0.1;
	ALPHA = alpha;
}
