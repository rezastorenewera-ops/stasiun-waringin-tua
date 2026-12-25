// Clothing, leather, gear. CLOTH adds the simulated offset on top of engine skinning.
#include "res://shaders/common.gdshaderinc"
uniform sampler2D tex_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D beads : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float weave_tile = 12.0;
uniform float weave_k = 0.6;
uniform vec3 tint = vec3(1.0);
uniform float tri_scale = 4.0;         // tiles per metre for triplanar gear
uniform float wet = 0.6;
uniform float bead_k = 0.6;
uniform float rough_mul = 1.0;
uniform float rough_flat = -1.0;
uniform float sheen = 0.0;
uniform float metal = 0.0;
uniform float belt = 0.0;              // uniform belt at this height, 0 = none
uniform float enamel = 0.0;            // flashlight: painted barrel, rubber tail, bare edges
uniform float wet_rough = 0.50;
varying vec3 rest;
varying vec3 restn;
varying vec3 wpos;
#ifdef CLOTH
uniform sampler2D sim_off : filter_nearest, repeat_disable;
uniform sampler2D sim_oct : filter_nearest, repeat_disable;
uniform ivec3 sim_dim = ivec3(1, 1, 2048);     // frames, rows per frame, width
uniform float sim_t0 = -0.5;
uniform float sim_fps = 30.0;
vec3 un_oct(vec2 e) { vec3 v = vec3(e, 1.0 - abs(e.x) - abs(e.y)); if (v.z < 0.0) v.xy = (1.0 - abs(v.yx)) * vec2(v.x >= 0.0 ? 1.0 : -1.0, v.y >= 0.0 ? 1.0 : -1.0); return normalize(v); }
#endif
void vertex() {
	rest = CUSTOM0.xyz; restn = NORMAL;
#ifdef CLOTH
	int id = int(UV2.x + 0.5); float f = clamp((scene_time - sim_t0) * sim_fps, 0.0, float(sim_dim.x - 1)); int f0 = int(floor(f)), f1 = min(f0 + 1, sim_dim.x - 1); float k = f - float(f0);
	ivec2 c = ivec2(id % sim_dim.z, id / sim_dim.z);
	VERTEX += mix(texelFetch(sim_off, c + ivec2(0, f0 * sim_dim.y), 0).xyz, texelFetch(sim_off, c + ivec2(0, f1 * sim_dim.y), 0).xyz, k);
	NORMAL = normalize(mix(un_oct(texelFetch(sim_oct, c + ivec2(0, f0 * sim_dim.y), 0).xy), un_oct(texelFetch(sim_oct, c + ivec2(0, f1 * sim_dim.y), 0).xy), k));
#endif
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (CAMERA_POSITION_WORLD.y < 0.0 && wpos.y < -0.02) discard;
	vec3 N = normalize(NORMAL); vec3 col; float ro; float occ = 1.0; float soak = wet; vec3 Nn; float bd = 0.0;
#ifdef UVMAP
	col = texture(tex_col, UV).rgb * tint; vec3 orm = texture(tex_orm, UV).rgb; occ = orm.r; ro = orm.g; soak = clamp(orm.b * 1.1, 0.0, 1.0) * wet;
	vec3 tn = unpack_n(texture(tex_nrm, UV), 1.0); vec3 wv = unpack_n(texture(weave_nrm, UV * weave_tile), weave_k); float dry = smoothstep(0.15, 0.5, ro);
	tn = normalize(vec3(tn.xy + wv.xy * dry, tn.z * wv.z)); Nn = perturb(N, VERTEX, UV, tn);
	bd = (1.0 - dry);
#else
	vec3 p = rest * tri_scale; vec3 an = pow(abs(normalize(cross(dFdx(rest), dFdy(rest)) + 1e-9)), vec3(4.0)); an /= an.x + an.y + an.z;
	vec2 uv = an.x > an.y && an.x > an.z ? p.zy : (an.y > an.z ? p.xz : p.xy);
	#ifdef SCANNED
	col = texture(tex_col, uv).rgb; float l = dot(col, vec3(0.333)); col = tint * (0.45 + 1.1 * clamp(l * 3.2, 0.0, 1.3)); ro = texture(tex_orm, uv).r * rough_mul;
	vec3 tn = unpack_n(texture(tex_nrm, uv), weave_k);
	#else
	col = tint; ro = rough_flat; vec3 tn = vec3(0.0, 0.0, 1.0);
	#endif
	vec3 mac = texture(noise_tex, rest.xy * 0.9 + rest.z * 0.7).rgb; col *= 0.72 + 0.56 * mac.g; soak = clamp(wet * (0.55 + 0.9 * mac.r), 0.0, 1.0);
	vec4 bt = texture(beads, uv / tri_scale * 3.4); bd = bt.b * bead_k * step(0.35, mac.b + soak * 0.4); vec2 bn = (bt.rg * 2.0 - 1.0) * bead_k;
	tn = normalize(vec3(tn.xy * (1.0 - bd) + bn * bd, tn.z)); Nn = perturb(N, VERTEX, uv, tn);
#endif
	float mt = metal;
#ifndef UVMAP
	if (belt > 0.5) { float q = smoothstep(0.027, 0.024, abs(rest.y - belt)); col = mix(col, vec3(0.010, 0.009, 0.009), q); ro = mix(ro, 0.32, q); Nn = normalize(mix(Nn, N, q)); }
	if (enamel > 0.5) {      // rest.y runs from the tail switch to the lens
		float a = rest.y; vec3 pn = texture(noise_tex, vec2(atan(rest.x, rest.z) * 0.35, a * 5.0)).rgb; vec3 pf = texture(noise_tex, vec2(atan(rest.x, rest.z) * 1.6, a * 23.0)).rgb;
		float edge = smoothstep(0.006, 0.0, abs(a - 0.1590)) + smoothstep(0.008, 0.0, abs(a - 0.2030)) + smoothstep(0.004, 0.0, abs(a - 0.1460)); float chip = smoothstep(0.60, 0.66, pn.g * 0.55 + pf.r * 0.42 + edge * 0.34);
		float rubber = step(a, 0.0322); vec3 paint = vec3(0.62, 0.36, 0.030) * (0.75 + 0.5 * pf.g); col = mix(paint, vec3(0.42, 0.41, 0.39), chip); ro = mix(0.34, 0.42, chip); mt = chip * 0.55;
		col = mix(col, vec3(0.022), rubber); ro = mix(ro, 0.6, rubber); mt *= 1.0 - rubber; soak *= 0.35; col *= 1.0 - 0.45 * smoothstep(0.55, 0.75, pn.b);
	}
#endif
	if (!FRONT_FACING) { Nn = -Nn; occ *= 0.35; }
	NORMAL = Nn; col *= mix(1.0, 0.52, soak * (1.0 - bd * 0.5)); ro = mix(ro, wet_rough, soak * 0.8); ro = mix(ro, 0.10, bd);
	ALBEDO = col; ROUGHNESS = clamp(ro, 0.06, 1.0); SPECULAR = 0.42; METALLIC = mt; AO = occ; AO_LIGHT_AFFECT = 0.55;
	vec3 Wn = normalize((INV_VIEW_MATRIX * vec4(Nn, 0.0)).xyz), V = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(Nn, VIEW), 0.0, 1.0), 4.0);
	IRRADIANCE = vec4(gi_volume(wpos, Wn) * (1.0 + sheen * fr), 1.0); RADIANCE = vec4(gi_volume(wpos, reflect(-V, Wn)) * 1.2, 1.0);
}
