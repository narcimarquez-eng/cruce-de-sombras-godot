shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// 5-sampler mobile-optimized PBR terrain shader (Godot 4.5 Vulkan Mobile)
// Layer 0: aerial_grass_rock (Pradera)
// Layer 1: forest_leaves_02  (Bosque / Hojarasca)
// Layer 2: dry_ground_01 + camino_grava (Camino de tierra/grava)
// Layer 3: mossy_cobblestone + camino_adoquin (Calzada empedrada)
// Layer 4: rock_face (Roca triplanar en taludes)

uniform sampler2DArray albedo_array : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normal_array : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray armh_array : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D splatmap_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D macro_noise_tex : filter_linear_mipmap, repeat_enable;

uniform float terrain_size_m = 160.0;
uniform vec4 layer_tile_meters = vec4(4.0, 2.5, 2.0, 2.0);
uniform float rock_tile_meters = 3.5;

uniform float height_blend_sharpness : hint_range(0.03, 0.8) = 0.075;
uniform float splat_edge_warp_m : hint_range(0.0, 5.0) = 2.6;
uniform float macro_scale_m : hint_range(8.0, 80.0) = 34.0;
uniform float macro_albedo_strength : hint_range(0.0, 0.45) = 0.24;
uniform float macro_roughness_strength : hint_range(0.0, 0.35) = 0.14;

// Armonización tonal oscura medieval para que adoquín, tierra, hierba y bosque compartan paleta
uniform vec3 tint_grass : source_color = vec3(0.84, 0.86, 0.72);
uniform vec3 tint_forest : source_color = vec3(0.82, 0.74, 0.64);
uniform vec3 tint_dirt : source_color = vec3(0.76, 0.70, 0.62);
uniform vec3 tint_cobble : source_color = vec3(0.78, 0.76, 0.72);
uniform vec3 tint_rock : source_color = vec3(0.74, 0.72, 0.68);

uniform float slope_rock_start : hint_range(0.2, 0.95) = 0.64;
uniform float slope_rock_end : hint_range(0.3, 0.99) = 0.84;
uniform float normal_strength : hint_range(0.0, 2.0) = 1.25;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.90;
uniform bool enable_stochastic_uv = true;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

void sample_layer_stochastic(
	vec2 uv,
	vec2 dx,
	vec2 dy,
	float layer_idx,
	out vec3 out_albedo,
	out vec3 out_normal,
	out vec4 out_armh
) {
	if (!enable_stochastic_uv) {
		vec3 uvw = vec3(uv, layer_idx);
		out_albedo = textureGrad(albedo_array, uvw, dx, dy).rgb;
		out_normal = textureGrad(normal_array, uvw, dx, dy).rgb * 2.0 - 1.0;
		out_armh = textureGrad(armh_array, uvw, dx, dy);
		return;
	}

	vec2 cell = floor(uv);
	vec2 f = fract(uv);
	vec2 w_cell = f * f * (3.0 - 2.0 * f);

	vec2 h0 = hash22(cell);
	vec2 h1 = hash22(cell + vec2(1.0, 0.0));
	float ang0 = h0.x * 6.2831853;
	float ang1 = h1.x * 6.2831853;
	mat2 r0 = mat2(vec2(cos(ang0), -sin(ang0)), vec2(sin(ang0), cos(ang0)));
	mat2 r1 = mat2(vec2(cos(ang1), -sin(ang1)), vec2(sin(ang1), cos(ang1)));

	vec2 uv_a = r0 * uv + h0;
	vec2 uv_b = r1 * uv + h1;
	float blend_ab = clamp(w_cell.x * 0.65 + w_cell.y * 0.35, 0.0, 1.0);

	vec3 alb_a = textureGrad(albedo_array, vec3(uv_a, layer_idx), dx, dy).rgb;
	vec3 alb_b = textureGrad(albedo_array, vec3(uv_b, layer_idx), dx, dy).rgb;
	out_albedo = mix(alb_a, alb_b, blend_ab);

	vec3 nor_a = textureGrad(normal_array, vec3(uv_a, layer_idx), dx, dy).rgb * 2.0 - 1.0;
	vec3 nor_b = textureGrad(normal_array, vec3(uv_b, layer_idx), dx, dy).rgb * 2.0 - 1.0;
	nor_a.xy = transpose(r0) * nor_a.xy;
	nor_b.xy = transpose(r1) * nor_b.xy;
	out_normal = normalize(mix(nor_a, nor_b, blend_ab));

	vec4 armh_a = textureGrad(armh_array, vec3(uv_a, layer_idx), dx, dy);
	vec4 armh_b = textureGrad(armh_array, vec3(uv_b, layer_idx), dx, dy);
	out_armh = mix(armh_a, armh_b, blend_ab);
}

void sample_layer_planar(
	vec2 uv,
	vec2 dx,
	vec2 dy,
	float layer_idx,
	out vec3 out_albedo,
	out vec3 out_normal,
	out vec4 out_armh
) {
	vec3 uvw = vec3(uv, layer_idx);
	out_albedo = textureGrad(albedo_array, uvw, dx, dy).rgb;
	out_normal = textureGrad(normal_array, uvw, dx, dy).rgb * 2.0 - 1.0;
	out_armh = textureGrad(armh_array, uvw, dx, dy);
}

void fragment() {
	vec3 wn = normalize(v_world_normal);

	vec2 wp_dx = dFdx(v_world_pos.xz);
	vec2 wp_dy = dFdy(v_world_pos.xz);
	vec2 uv0 = v_world_pos.xz / layer_tile_meters.x;
	vec2 uv1 = v_world_pos.xz / layer_tile_meters.y;
	vec2 uv2 = v_world_pos.xz / layer_tile_meters.z;
	vec2 uv3 = v_world_pos.xz / layer_tile_meters.w;

	// 1. Ruido macro + segunda octava fina para deshacer bordes de camino orgánicamente
	vec4 macro_lo = texture(macro_noise_tex, v_world_pos.xz / macro_scale_m);
	vec4 macro_hi = texture(macro_noise_tex, v_world_pos.xz / (macro_scale_m * 0.25));
	vec4 macro_micro = texture(macro_noise_tex, v_world_pos.xz / 4.2);

	vec2 splat_uv = (v_world_pos.xz / terrain_size_m) + vec2(0.5);
	vec2 warp_coarse = (macro_hi.ba - vec2(0.5)) * (splat_edge_warp_m / terrain_size_m);
	vec2 warp_fine = (macro_micro.rg - vec2(0.5)) * ((splat_edge_warp_m * 0.38) / terrain_size_m);
	vec4 splat = texture(splatmap_tex, clamp(splat_uv + warp_coarse + warp_fine, vec2(0.002), vec2(0.998)));

	float w1 = splat.r; // Bosque / hojarasca
	float w2 = splat.g; // Camino tierra / grava
	float w3 = splat.b; // Calzada empedrada
	float w0 = max(0.0, 1.0 - (w1 + w2 + w3)); // Pradera base
	float damp = splat.a;

	// 2. Sample only active layers (saves mobile GPU bandwidth)
	vec3 alb0 = vec3(0.0); vec3 nor0 = vec3(0.0, 0.0, 1.0); vec4 armh0 = vec4(1.0, 0.9, 0.0, 0.0);
	vec3 alb1 = vec3(0.0); vec3 nor1 = vec3(0.0, 0.0, 1.0); vec4 armh1 = vec4(1.0, 0.9, 0.0, 0.0);
	vec3 alb2 = vec3(0.0); vec3 nor2 = vec3(0.0, 0.0, 1.0); vec4 armh2 = vec4(1.0, 0.9, 0.0, 0.0);
	vec3 alb3 = vec3(0.0); vec3 nor3 = vec3(0.0, 0.0, 1.0); vec4 armh3 = vec4(1.0, 0.9, 0.0, 0.0);

	if (w0 > 0.005) {
		sample_layer_stochastic(uv0, wp_dx / layer_tile_meters.x, wp_dy / layer_tile_meters.x, 0.0, alb0, nor0, armh0);
		alb0 *= tint_grass;
	}
	if (w1 > 0.005) {
		sample_layer_stochastic(uv1, wp_dx / layer_tile_meters.y, wp_dy / layer_tile_meters.y, 1.0, alb1, nor1, armh1);
		alb1 *= tint_forest;
	}
	if (w2 > 0.005) {
		sample_layer_planar(uv2, wp_dx / layer_tile_meters.z, wp_dy / layer_tile_meters.z, 2.0, alb2, nor2, armh2);
		alb2 *= tint_dirt;
	}
	if (w3 > 0.005) {
		sample_layer_planar(uv3, wp_dx / layer_tile_meters.w, wp_dy / layer_tile_meters.w, 3.0, alb3, nor3, armh3);
		alb3 *= tint_cobble;
	}

	// 3. Crisp Height-Based Blending: los adoquines y piedras sobresalen nítidamente en los bordes
	float hc0 = smoothstep(0.12, 0.88, armh0.a);
	float hc1 = smoothstep(0.12, 0.88, armh1.a);
	float hc2 = smoothstep(0.12, 0.88, armh2.a);
	float hc3 = smoothstep(0.10, 0.90, armh3.a);

	float h0 = w0 > 0.005 ? (w0 + hc0 * 0.72) : -1.0;
	float h1 = w1 > 0.005 ? (w1 + hc1 * 0.72) : -1.0;
	float h2 = w2 > 0.005 ? (w2 + hc2 * 0.75) : -1.0;
	float h3 = w3 > 0.005 ? (w3 + hc3 * 0.96) : -1.0;

	float max_h = max(max(h0, h1), max(h2, h3)) - height_blend_sharpness;
	float b0 = max(0.0, h0 - max_h) * smoothstep(0.004, 0.03, w0);
	float b1 = max(0.0, h1 - max_h) * smoothstep(0.004, 0.03, w1);
	float b2 = max(0.0, h2 - max_h) * smoothstep(0.004, 0.03, w2);
	float b3 = max(0.0, h3 - max_h) * smoothstep(0.004, 0.03, w3);

	float b_sum = max(b0 + b1 + b2 + b3, 0.0001);
	b0 /= b_sum;
	b1 /= b_sum;
	b2 /= b_sum;
	b3 /= b_sum;

	vec3 final_albedo = alb0 * b0 + alb1 * b1 + alb2 * b2 + alb3 * b3;
	vec3 final_normal = normalize(nor0 * b0 + nor1 * b1 + nor2 * b2 + nor3 * b3);
	vec4 final_armh = armh0 * b0 + armh1 * b1 + armh2 * b2 + armh3 * b3;

	// Musgo/tierra sutil en las juntas entre adoquines cuando se acercan al borde del camino
	float edge_dirt = smoothstep(0.15, 0.85, b3) * (1.0 - smoothstep(0.55, 0.95, w3)) * (1.0 - hc3);
	final_albedo = mix(final_albedo, alb0 * 0.65 + alb2 * 0.35, edge_dirt * 0.55);

	// 4. Triplanar rock projection on steep slopes (Layer 4: rock_face)
	float slope_w = 1.0 - smoothstep(slope_rock_start, slope_rock_end, clamp(wn.y, 0.0, 1.0));
	if (slope_w > 0.01) {
		vec3 tri_w = pow(abs(wn), vec3(4.0));
		tri_w /= max(tri_w.x + tri_w.y + tri_w.z, 0.0001);

		vec2 uv_x = v_world_pos.zy / rock_tile_meters;
		vec2 uv_y = v_world_pos.xz / rock_tile_meters;
		vec2 uv_z = v_world_pos.xy / rock_tile_meters;

		vec3 rock_alb = (
			texture(albedo_array, vec3(uv_x, 4.0)).rgb * tri_w.x +
			texture(albedo_array, vec3(uv_y, 4.0)).rgb * tri_w.y +
			texture(albedo_array, vec3(uv_z, 4.0)).rgb * tri_w.z
		) * tint_rock;

		vec3 rock_nor = normalize(
			(texture(normal_array, vec3(uv_x, 4.0)).rgb * 2.0 - 1.0) * tri_w.x +
			(texture(normal_array, vec3(uv_y, 4.0)).rgb * 2.0 - 1.0) * tri_w.y +
			(texture(normal_array, vec3(uv_z, 4.0)).rgb * 2.0 - 1.0) * tri_w.z
		);

		vec4 rock_armh =
			texture(armh_array, vec3(uv_x, 4.0)) * tri_w.x +
			texture(armh_array, vec3(uv_y, 4.0)) * tri_w.y +
			texture(armh_array, vec3(uv_z, 4.0)) * tri_w.z;

		float rock_blend = clamp(slope_w + (rock_armh.a - final_armh.a) * 0.30 * slope_w, 0.0, 1.0);
		final_albedo = mix(final_albedo, rock_alb, rock_blend);
		final_normal = normalize(mix(final_normal, rock_nor, rock_blend));
		final_armh = mix(final_armh, rock_armh, rock_blend);
	}

	// 5. Macro low-frequency variation (breaks any residual tiling on large surfaces)
	float macro_val = mix(macro_lo.r, macro_hi.g, 0.35);
	float albedo_mod = 1.0 + (macro_val - 0.5) * 2.0 * macro_albedo_strength;
	float damp_dark = mix(1.0, 0.76, damp * 0.70);
	vec3 tint_shift = mix(vec3(0.95, 0.98, 1.02), vec3(1.03, 0.99, 0.93), macro_lo.g);

	ALBEDO = clamp(final_albedo * albedo_mod * damp_dark * tint_shift, vec3(0.01), vec3(0.95));
	NORMAL_MAP = final_normal * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = normal_strength;
	AO = mix(1.0, final_armh.r, ao_strength);
	AO_LIGHT_AFFECT = 0.72;
	ROUGHNESS = clamp(final_armh.g + (0.5 - macro_val) * macro_roughness_strength - damp * 0.08, 0.22, 0.98);
	METALLIC = final_armh.b;
}
