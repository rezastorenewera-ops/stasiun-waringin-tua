// Station surfaces.  WALL / FLOOR / FLAT / default solid;  LMAP: light comes from the light texture instead of the vertices
#include "res://lite/shaders/common.gdshaderinc"
#include "res://lite/shaders/torch.gdshaderinc"
#ifndef FLAT
uniform sampler2D tex_a : filter_linear_mipmap, repeat_enable;     // colour, roughness
uniform sampler2D tex_b : filter_linear_mipmap, repeat_enable;                   // normal xy, height, cavity
#endif
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
#ifdef LMAP
uniform sampler2D light_tex : filter_linear, repeat_disable;
#endif
uniform int zone = 0;      // 0 platform and yard, 1 hall, 2 offices, 3 shed, 4 carriage
uniform float wet_all = 0.7;
uniform float relief = 1.0;
uniform vec4 band = vec4(0.0);
#if WORLD > 0
uniform vec3 lamp_a[2]; uniform vec3 lamp_b[2]; uniform vec3 lamp_c[2];      // where the lamps of the first three channels stand
vec3 nearest_(vec3 p, vec3 a, vec3 b) { vec3 u = a - p, v = b - p; return normalize(dot(u, u) < dot(v, v) ? u : v); }
#endif
#ifdef FLOOR
uniform sampler2D wet_tex : filter_linear, repeat_disable;
uniform sampler2D ripple_tex : filter_linear_mipmap, repeat_enable;
uniform samplerCube cube : filter_linear_mipmap;
uniform vec3 cube_at; uniform vec3 cube_lo; uniform vec3 cube_hi;
#endif
#ifdef FLOOR
const float TUBE_SHINE = 1.5;
#else
const float TUBE_SHINE = 0.55;
#endif
varying vec3 wpos; varying vec3 wnrm; varying vec4 tint;
#ifndef LMAP
varying vec2 wk;
#endif
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL); tint = CUSTOM0;
#ifndef LMAP
	wk = UV2;
#endif
}
void fragment() {
	vec3 N = normalize(NORMAL), Wg = normalize(wnrm); vec3 V = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	mat4 lamps = lamps_of(zone); bool indoor = zone > 0;
#ifdef LMAP
	vec4 Ev = lamp_e(texture(light_tex, UV2)); float w = wet_all; float nk = relief;
#else
	vec4 Ev = lamp_e(COLOR); float w = wk.x; float nk = wk.y;
#endif
#if WORLD == 0
	if (zone == 1) Ev.xzw *= mix(1.0, 0.30, smoothstep(5.0, 9.0, -wpos.z)); else if (!indoor) Ev.xy *= mix(1.0, 0.25, smoothstep(2.95, 3.35, wpos.y) * smoothstep(-1.9, -1.2, wpos.z));      // the roof hangs above the lamps
#endif
	vec3 mac = texture(noise_tex, vec2(wpos.x - wpos.z * 0.37, wpos.y - wpos.z * 0.61) * 0.16).rgb;
#ifdef FLAT
	vec3 col = tint.rgb * (0.75 + 0.5 * mac.g); float ro = tint.a, h = 0.5, cav = 1.0; vec2 tn = vec2(0.0); w = wet_all;
#else
	vec2 uv = UV;
	#ifdef FLOOR
	uv += (texture(noise_tex, vec2(wpos.x, -wpos.z) * 0.021).rg - 0.5) * 0.02;
	#endif
	vec4 a = texture(tex_a, uv), b = texture(tex_b, uv); a.rgb = lin(a.rgb); vec3 col = mix(vec3(dot(a.rgb, vec3(0.2126, 0.7152, 0.0722))), a.rgb, tint.a) * tint.rgb * (0.62 + 0.76 * mac.r);
	float ro = a.a, h = b.b, cav = mix(0.45, 1.0, smoothstep(0.15, 0.55, b.a)); vec2 tn = unpack_xy(b.xy, nk);
#endif
#ifdef WALL
	float along = wpos.x - wpos.z; float streak = texture(noise_tex, vec2(along, wpos.y * 0.05) * 0.55).g;
	float edge = band.x + 0.010 * (mac.b - 0.5); float below = smoothstep(edge + 0.006, edge - 0.006, wpos.y); float lum = dot(col, vec3(0.333));
	float chip = smoothstep(0.50, 0.60, mac.g * 0.55 + (1.0 - h) * 0.30 + (1.0 - b.a) * 0.32 + 0.10 * smoothstep(0.5, 0.0, wpos.y));
	vec3 paint = band.yzw * (0.62 + 0.75 * clamp(lum * 4.0, 0.0, 1.0)); col = mix(col, paint, below * (1.0 - chip)); ro = mix(ro, 0.42, below * (1.0 - chip) * 0.8);
	float damp = smoothstep(0.75, 0.0, wpos.y + 0.5 * (mac.r - 0.5)) * 0.8 + smoothstep(0.52, 0.72, streak) * 0.75;
	col *= mix(vec3(1.0), vec3(0.62, 0.66, 0.52), smoothstep(0.55, 0.0, wpos.y) * 0.75) * (1.0 - 0.30 * smoothstep(0.5, 0.7, streak) * smoothstep(0.5, 4.0, wpos.y)); w = clamp(w * (0.35 + damp), 0.0, 1.0);
#endif
	float por = 0.55, pud = 0.0; float f0 = 0.04;
#ifdef FLOOR
	vec2 wm = texture(wet_tex, UV2).rg; float lvl = wm.r * 2.5 - 1.0, open = wm.g; float ground = (h - 0.5) * 0.42 + 0.10; pud = smoothstep(-0.015, 0.07, lvl - ground) * step(0.5, Wg.y); float film = smoothstep(-0.38, 0.0, lvl - ground);
	if (indoor) w *= 0.35 + 0.65 * smoothstep(6.0, 2.4, -wpos.z);
	w = clamp(w * (0.72 + 0.28 * film), 0.0, 1.0); por = 0.62; col *= mix(0.78, 0.50, film); tn *= mix(1.0, 0.55, film);
#endif
	col *= 1.0 - por * 0.78 * w; ro = mix(ro, 0.22 + 0.30 * ro, w * 0.85);
#ifdef FLOOR
	ro = mix(ro, 0.17, film * 0.75 * w);
#endif
	vec3 Nn = normalize(TANGENT * tn.x - BINORMAL * tn.y + N * sqrt(max(1.0 - dot(tn, tn), 0.05)));
#ifdef FLOOR
	if (pud > 0.01) {
		vec2 g = (texture(noise_tex, vec2(wpos.x, -wpos.z) * 0.9 + scene_time * vec2(0.02, 0.013)).rg - 0.5) * 0.010;
		for (int i = 0; i < 2; i++) {
			vec4 r = texture(ripple_tex, vec2(wpos.x, -wpos.z) * (i == 0 ? 0.62 : 0.87) + float(i) * 0.37); float cyc = scene_time * 1.25 + r.a * 1.0 + float(i) * 0.5; float t = fract(cyc); float keep = step(hash21(vec2(floor(cyc), r.a * 91.0)), 0.10 + 0.9 * open);
			float x = t - 1.0 + r.r; float ring = clamp(0.2 + 0.8 * r.r - t, 0.0, 1.0) * r.r * sin(clamp(x * 9.0, 0.0, 3.0) * 3.14159); g += (r.gb * 2.0 - 1.0) * ring * 0.30 * keep;
		}
		vec3 Nw = normalize((VIEW_MATRIX * vec4(g.x, 1.0, -g.y, 0.0)).xyz); Nn = normalize(mix(Nn, Nw, pud));
	}
	col = mix(col, col * 0.42 + vec3(0.0030, 0.0026, 0.0019), pud); ro = mix(ro, indoor ? 0.10 : mix(0.07, 0.18, smoothstep(4.6, 7.0, wpos.z)), pud); cav = mix(cav, 1.0, pud); f0 = mix(0.04, 0.02, pud);
#endif
	vec3 Wn = normalize((INV_VIEW_MATRIX * vec4(Nn, 0.0)).xyz); vec3 spec = vec3(0.0); vec4 rel = vec4(1.0);
#if WORLD > 0
	{
		vec3 l0 = nearest_(wpos, lamp_a[0], lamp_a[1]), l1 = nearest_(wpos, lamp_b[0], lamp_b[1]), l2 = nearest_(wpos, lamp_c[0], lamp_c[1]); vec3 g0 = max(vec3(dot(Wg, l0), dot(Wg, l1), dot(Wg, l2)), vec3(0.18));
		rel.xyz = mix(vec3(1.0), clamp(vec3(dot(Wn, l0), dot(Wn, l1), dot(Wn, l2)) / g0, 0.25, 1.9), 0.7);
		spec = lamps[0].rgb * Ev.x * glint(Wn, V, l0, max(ro, 0.13), f0) / g0.x + lamps[1].rgb * Ev.y * glint(Wn, V, l1, max(ro, 0.13), f0) / g0.y + lamps[2].rgb * Ev.z * glint(Wn, V, l2, max(ro, 0.13), f0) / g0.z;
	}
#else
	if (!indoor) {
		// where each lamp stands seen from here: relief of the plaster, glints on the wet
		vec3 l0 = normalize(vec3(0.55, 3.60, -1.63) - wpos), l2 = normalize(vec3(-9.42, 6.22, -7.02) - wpos); vec3 rv = reflect(-V, Wn);
		float s = wpos.z < 7.0 ? clamp(wpos.z + rv.z * max(2.85 - wpos.y, 0.0) / max(rv.y, 0.15), 2.95, 4.15) : clamp(wpos.z + rv.z * max(2.85 - wpos.y, 0.0) / max(rv.y, 0.15), 9.9, 11.1); vec3 l1 = normalize(vec3(0.55, 2.86, s) - wpos);
		vec3 g0 = max(vec3(dot(Wg, l0), dot(Wg, l1), dot(Wg, l2)), vec3(0.18)); vec3 r3 = clamp(vec3(dot(Wn, l0), dot(Wn, l1), dot(Wn, l2)) / g0, 0.25, 1.9); rel.xyz = mix(vec3(1.0), r3, 0.75);
		spec = (lamps[0].rgb * Ev.x * glint(Wn, V, l0, max(ro, 0.12), f0) / g0.x + TUBE_SHINE * lamps[1].rgb * Ev.y * glint(Wn, V, l1, max(ro, 0.15), f0) / g0.y + lamps[2].rgb * Ev.z * glint(Wn, V, l2, max(ro, 0.12), f0) / g0.z);
	}
	else {
		vec3 a = vec3(1.7, 2.70, -17.2), c = wpos.z > -6.8 ? vec3(1.0, 3.60, -4.0) : vec3(3.6, 3.60, -9.6);
		if (zone == 1) a = vec3(0.55, 3.55, -1.6); else if (zone == 2) { a = wpos.z < 1.35 ? vec3(7.5, 2.68, -1.6) : vec3(7.5, 2.68, 4.3); c = wpos.z < 6.0 ? vec3(5.0, 2.64, 3.9) : vec3(5.9, 2.68, 9.0); } else if (zone == 4) a = vec3(-6.89, 1.23, -16.1);
		vec3 l0 = normalize(a - wpos), l1 = normalize(c - wpos); vec2 g0 = max(vec2(dot(Wg, l0), dot(Wg, l1)), vec2(0.18)); rel.xy = mix(vec2(1.0), clamp(vec2(dot(Wn, l0), dot(Wn, l1)) / g0, 0.25, 1.9), zone == 1 ? vec2(0.0, 0.7) : vec2(0.7));
		spec = (zone == 1 ? 0.0 : 1.0) * lamps[0].rgb * Ev.x * glint(Wn, V, l0, max(ro, 0.15), f0) / g0.x + lamps[1].rgb * Ev.y * glint(Wn, V, l1, max(ro, 0.15), f0) / g0.y;
	}
#endif
	vec3 light = (lamps * (Ev * rel)).rgb * cav; if (WORLD == 1 || !indoor) light += train_light(wpos, Wn);
#if WORLD == 0
	if (zone == 1) light += through_windows(wpos, Wn) * cav;
	// Small shaded lamp on the office desk, tied to the same power circuit.
	if (zone == 2 && wpos.z > 8.3 && wpos.y > 0.77) {
		vec3 lamp = vec3(6.62, 1.085, 9.02) - wpos;
		float dist2 = dot(lamp, lamp);
		vec3 dir = lamp * inversesqrt(dist2 + 0.0001);
		float cone = smoothstep(0.14, 0.66, dot(dir, vec3(0.75, 0.64, -0.10)));
		float power = min(1.0, lamps_wing[1].r * 0.46);
		float local = cone * power * 1.4 / (dist2 + 0.16);
		// Short contact shadow on the desktop, cast by the phone base.
		if (abs(wpos.y - 0.785) < 0.002) {
			vec2 q = abs(wpos.xz - vec2(5.50,9.02)) - vec2(0.19,0.074);
			local *= 0.08 + 0.92 * smoothstep(-0.01,0.045,max(q.x,q.y));
		}
		spec += vec3(1.0, 0.60, 0.36) * 0.34 * local * glint(Wn,V,dir,max(ro,0.28),f0);
		float bulb = 1.0 - smoothstep(0.04, 0.15, length(lamp));
		spec += vec3(0.48,0.24,0.08) * power * bulb * (1.0 - smoothstep(1.06,1.112,wpos.y));
		light += vec3(1.0, 0.52, 0.22) * max(dot(Wn,dir), 0.0) * local * cav;
	}
	light += dawn.rgb * (indoor ? 1.6 : 9.0) * (0.35 + 0.35 * abs(Wg.x) + 0.45 * max(Wg.y, 0.0)) * cav;      // the first daylight finds its way under the roof
#endif
#if WORLD == 1
	light += vec3(0.95, 1.0, 1.10) * lamps[3].y * 0.42 * (0.40 + 0.60 * abs(Wg.x) + 0.30 * max(Wg.y, 0.0)) * cav;      // what a night outside leaves in a room with windows, once the eye is used to it
#endif
#ifdef FLOOR
	light *= 1.45;
#endif
#ifdef FLOOR
	vec3 R = reflect(-V, Wn); R.y = abs(R.y) + 1e-3; vec3 tm = max((cube_hi - wpos) / R, (cube_lo - wpos) / R); vec3 q = wpos + R * min(min(tm.x, tm.y), tm.z) - cube_at;
	vec4 c = textureLod(cube, q, ro * 6.0); vec3 refl = (lamps * (c * c * CSC)).rgb;
	float fr = f0 + (1.0 - f0) * pow(1.0 - clamp(dot(Wn, V), 0.0, 1.0), 5.0) * (1.0 - ro * 0.6); spec += refl * fr * mix(3.0, 5.2, pud);
#endif
	vec3 l; vec3 t = torch_light(wpos, Wn, l); light += t * mix(cav, 1.0, 0.5) + bounce_light(wpos, Wg, indoor ? 1.0 : 0.0);
	if (t.r > 1e-5) spec += t / max(dot(Wn, l), 0.05) * glint(Wn, V, l, max(ro, 0.10), f0);
#if WORLD == 1 && defined(FLAT)
	if (tint.a < 0.12 && Wg.y > 0.9) {      // a puddle on the carriage floor: the boards show through, the lamps and the ceiling lie in it
		vec2 g = (texture(noise_tex, wpos.xz * 1.3 + scene_time * vec2(0.05, 0.03)).rg - 0.5) * 0.05; vec3 R = reflect(-V, normalize(vec3(g.x, 1.0, g.y))); vec3 hit = wpos + R * (2.60 / max(R.y, 0.05)); float fr = 0.03 + 0.97 * pow(1.0 - clamp(V.y, 0.0, 1.0), 5.0); vec3 r = vec3(0.0);
		for (int i = 0; i < 3; i++) { vec3 a = i == 0 ? lamp_a[0] : i == 1 ? lamp_b[0] : lamp_c[0], b = i == 0 ? lamp_a[1] : i == 1 ? lamp_b[1] : lamp_c[1]; vec2 d = min(abs(hit.xz - a.xz), abs(hit.xz - b.xz) + 0.0); float q = min(dot(hit.xz - a.xz, hit.xz - a.xz), dot(hit.xz - b.xz, hit.xz - b.xz)); r += lamps[i].rgb * (0.10 * exp(-q * 45.0) + 0.0040 * exp(-q * 0.5)); }
		spec += r * fr * 6.0 * step(abs(hit.x), 1.75) + t * 0.03; col = vec3(0.020, 0.014, 0.009);
	}
#endif
#if WORLD == 0
	spec *= 0.76;
#endif
	ALBEDO = finish(air(col * light + spec, wpos, CAMERA_POSITION_WORLD), SCREEN_UV);
}
