shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert_wrap, specular_disabled;

// Shader seguro para copas EZ-Tree en Android Vulkan Mobile (Adreno/Mali).
// Sin BACKLIGHT ni diffuse_burley para evitar artefactos/manchas negras NaN.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float alpha_scissor : hint_range(0.05, 0.95) = 0.44;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float wind_speed : hint_range(0.1, 4.0) = 1.05;
uniform float wind_strength : hint_range(0.0, 0.3) = 0.06;
uniform float wind_world_scale : hint_range(0.05, 1.0) = 0.22;

varying float v_inst_var;
varying vec3 v_col;

void vertex() {
	vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;

	v_inst_var = fract(sin(dot(world_origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	v_col = clamp(COLOR.rgb, vec3(0.45), vec3(1.15));

	float h_w = clamp(VERTEX.y / 12.0, 0.0, 1.0);
	float phase = world_pos.x * wind_world_scale + world_pos.z * wind_world_scale * 0.71 + v_inst_var * 6.2831;
	float sway = sin(TIME * wind_speed + phase) * wind_strength * (0.25 + 0.75 * h_w);
	VERTEX.x += sway;
	VERTEX.z += sway * 0.65;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor;

	float jitter = mix(0.86, 1.10, v_inst_var);
	ALBEDO = clamp(tex.rgb * tint_color.rgb * v_col * jitter, vec3(0.02), vec3(0.92));

	// Normal segura en doble cara suavizada hacia arriba (cero caras negras)
	vec3 n = NORMAL;
	if (!FRONT_FACING) {
		n = -n;
	}
	NORMAL = normalize(mix(n, vec3(0.0, 1.0, 0.0), 0.28));

	ROUGHNESS = 0.88;
	METALLIC = 0.0;
}
