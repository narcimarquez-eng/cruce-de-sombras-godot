shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Shader de vegetación optimizado para Android Vulkan Mobile (Godot 4.5).
// Modo 1 (use_albedo_tex = true): tarjetas recortadas (hojas de roble, arbustos) con alpha scissor.
// Modo 2 (use_albedo_tex = false): hierba 3D opaca con vertex color (cero alpha-overdraw en móvil).

uniform bool use_albedo_tex = true;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float alpha_scissor : hint_range(0.05, 0.95) = 0.45;

uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 root_color : source_color = vec4(0.11, 0.12, 0.06, 1.0);
uniform vec4 tip_color : source_color = vec4(0.32, 0.34, 0.16, 1.0);
uniform vec3 backlight_color : source_color = vec3(0.24, 0.28, 0.14);

uniform float roughness_value : hint_range(0.2, 1.0) = 0.78;
uniform float wind_speed : hint_range(0.1, 4.0) = 1.35;
uniform float wind_strength : hint_range(0.0, 0.6) = 0.12;
uniform float wind_gust_strength : hint_range(0.0, 0.4) = 0.06;
uniform float wind_world_scale : hint_range(0.05, 1.0) = 0.22;
uniform float uv_sway_mode = 1.0; // 1.0 = tarjetas con peso en (1 - UV.y), 0.0 = hierba con peso en COLOR.r

varying float v_height_weight;
varying float v_instance_var;

void vertex() {
	vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;

	float h_weight = mix(COLOR.r, 1.0 - UV.y, uv_sway_mode);
	h_weight = clamp(h_weight, 0.0, 1.0);
	v_height_weight = h_weight;
	v_instance_var = fract(sin(dot(world_origin.xz, vec2(12.9898, 78.233))) * 43758.5453);

	float phase = (world_pos.x * wind_world_scale + world_pos.z * wind_world_scale * 0.73) + v_instance_var * 6.2831;
	float t = TIME * wind_speed;
	float wave = sin(t + phase) * wind_strength;
	float gust = sin(t * 2.17 + phase * 0.55) * wind_gust_strength;
	float sway = (wave + gust) * (h_weight * h_weight);

	VERTEX.x += sway;
	VERTEX.z += sway * 0.62;
	VERTEX.y -= abs(sway) * 0.14;
}

void fragment() {
	if (use_albedo_tex) {
		vec4 tex = texture(albedo_tex, UV);
		float jitter = mix(0.84, 1.14, v_instance_var);
		ALBEDO = tex.rgb * tint_color.rgb * jitter;
		ALPHA = tex.a;
		ALPHA_SCISSOR_THRESHOLD = alpha_scissor;
	} else {
		float shade = mix(0.76, 1.18, v_instance_var);
		vec3 dry_tip = mix(tip_color.rgb, tip_color.rgb * vec3(1.16, 1.02, 0.78), smoothstep(0.55, 1.0, v_instance_var));
		ALBEDO = mix(root_color.rgb, dry_tip, v_height_weight) * tint_color.rgb * shade;
	}

	ROUGHNESS = clamp(roughness_value + (0.5 - v_instance_var) * 0.10, 0.35, 0.98);
	METALLIC = 0.0;
	BACKLIGHT = backlight_color * mix(0.35, 1.0, v_height_weight);
}
