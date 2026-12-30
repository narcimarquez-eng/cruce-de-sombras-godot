shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert_wrap, specular_disabled;

// Shader para hierba, helechos y flora silvestre de WeedsJS en Android Vulkan Mobile.
// Usa vertex colors botánicos reales + AO de raíz para fundirse orgánicamente con el suelo.

uniform vec4 tint_color : source_color = vec4(0.86, 0.88, 0.74, 1.0);
uniform float height_inv : hint_range(0.2, 6.0) = 1.6;
uniform float wind_speed : hint_range(0.1, 4.0) = 1.45;
uniform float wind_strength : hint_range(0.0, 0.25) = 0.075;
uniform float wind_world_scale : hint_range(0.05, 1.0) = 0.30;
uniform float root_ao_darkness : hint_range(0.15, 0.9) = 0.45;

varying float v_h;
varying float v_inst_var;

void vertex() {
	vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;

	float h = clamp(VERTEX.y * height_inv, 0.0, 1.0);
	v_h = h;
	v_inst_var = fract(sin(dot(world_origin.xz, vec2(12.9898, 78.233))) * 43758.5453);

	float phase = world_pos.x * wind_world_scale + world_pos.z * wind_world_scale * 0.77 + v_inst_var * 6.2831;
	float wave = sin(TIME * wind_speed + phase) + 0.35 * sin(TIME * wind_speed * 2.1 + phase * 0.6);
	float sway = wave * wind_strength * (h * h);
	VERTEX.x += sway;
	VERTEX.z += sway * 0.62;
	VERTEX.y -= abs(sway) * 0.10;
}

void fragment() {
	float shade = mix(0.82, 1.12, v_inst_var);
	float ground_ao = mix(root_ao_darkness, 1.0, smoothstep(0.0, 0.38, v_h));
	vec3 base_col = clamp(COLOR.rgb, vec3(0.04), vec3(1.0));
	ALBEDO = clamp(base_col * tint_color.rgb * shade * ground_ao, vec3(0.02), vec3(0.88));

	// Normal suavizada hacia arriba para integración sedosa con la luz del terreno
	vec3 n = NORMAL;
	if (!FRONT_FACING) {
		n = -n;
	}
	NORMAL = normalize(mix(n, vec3(0.0, 1.0, 0.0), 0.52));

	ROUGHNESS = 0.86;
	METALLIC = 0.0;
}
