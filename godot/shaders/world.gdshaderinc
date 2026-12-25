// Weathered, rain-soaked PBR surface built from scanned maps + macro variation. Variants: KIND_SOLID / KIND_WALL / KIND_FLOOR / KIND_FLAT
#include "res://shaders/common.gdshaderinc"
uniform sampler2D tex_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_rha : filter_linear_mipmap_anisotropic, repeat_enable;   // roughness, height, cavity
uniform vec3 tint = vec3(1.0);
uniform float sat = 1.0;
uniform float wet = 0.7;
uniform float nrm_k = 1.0;
uniform float rough_flat = 0.6;
uniform vec4 band = vec4(0.0);              // wainscot: height, rgb
uniform sampler2D planar : filter_linear, repeat_disable;
uniform float has_planar = 0.0;
varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

#ifdef KIND_FLOOR
vec2 ripple_layer(vec2 p, float cell, float rate, float seed, float mask) {
	vec2 g = vec2(0.0); vec2 c0 = floor(p / cell);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 c = c0 + vec2(float(i), float(j)); float h = hash21(c + seed);
		float t = scene_time * rate + h * 17.0; float cyc = floor(t); float f = t - cyc;
		vec2 o = hash22(c + seed + cyc * 1.37);
		if (hash21(c * 1.7 + cyc * 3.1 + seed) > mask) continue;
		vec2 d = p - (c + 0.15 + 0.7 * o) * cell; float r = length(d); float age = f / rate;
		float R = age * 0.42; float w = 0.010 + age * 0.012; float x = (r - R) / w;
		float amp = exp(-age * 5.5) * smoothstep(cell * 0.98, cell * 0.55, r);
		g += d / max(r, 1e-4) * amp * exp(-x * x) * sin(x * 3.2);
	}
	return g;
}
// hollows worn into the platform where water stands (survey x, y, radius)
float hollows(vec2 p) {
	float s = 0.0;
	s = max(s, 1.0 - length((p - vec2(0.62, 0.86)) * vec2(0.72, 1.35)) / 0.80);
	s = max(s, 1.0 - length((p - vec2(-0.72, -1.10)) * vec2(1.1, 0.62)) / 0.75);
	s = max(s, 1.0 - length((p - vec2(0.95, -2.65)) * vec2(0.8, 0.75)) / 0.95);
	s = max(s, 1.0 - length((p - vec2(-0.55, -4.55)) * vec2(0.9, 0.6)) / 0.90);
	s = max(s, 1.0 - length((p - vec2(0.75, -5.9)) * vec2(0.85, 0.7)) / 0.70);
	s = max(s, 1.0 - length((p - vec2(2.6, 0.3)) * vec2(0.7, 1.0)) / 0.8);
	s = max(s, 0.8 - length((p - vec2(0.45, 2.85)) * vec2(0.9, 1.1)) / 0.7);
	return max(s, -0.6);
}
#endif

void fragment() {
	vec3 b = to_plan(wpos);
	bool mirror = CAMERA_POSITION_WORLD.y < 0.0;
	if (mirror && wpos.y < -0.015) discard;
	vec3 N = normalize(NORMAL);
	vec3 mac = texture(noise_tex, vec2(b.x + b.y * 0.37, b.z + b.y * 0.61) * 0.16).rgb;
#ifdef KIND_FLAT
	vec3 col = tint; float ro = rough_flat, h = 0.5, cav = 1.0; vec3 Nn = N;
	col *= 0.75 + 0.5 * mac.g;
#else
	vec2 uv = UV;
	#ifdef KIND_FLOOR
	uv += (texture(noise_tex, b.xy * 0.021).rg - 0.5) * 0.02;
	#endif
	vec3 col = saturate_by(texture(tex_col, uv).rgb, sat) * tint;
	vec3 rha = texture(tex_rha, uv).rgb;
	float ro = rha.r, h = rha.g, cav = mix(0.45, 1.0, smoothstep(0.15, 0.55, rha.b));
	vec3 tn = unpack_n(texture(tex_nrm, uv), nrm_k);
	col *= 0.62 + 0.76 * mac.r;
#endif
	float open = rain_open(b);
	float w = wet;
#ifdef KIND_WALL
	float streak = texture(noise_tex, vec2(b.x + b.y, b.z * 0.05) * 0.55).g;
	float run = texture(noise_tex, vec2(b.x + b.y, b.z * 0.10) * 1.7).r;
	float edge = band.x + 0.012 * (texture(noise_tex, vec2(b.x + b.y, 0.3) * 0.9).g - 0.5);
	float below = smoothstep(edge + 0.006, edge - 0.006, b.z);
	float lum = dot(col, vec3(0.333));
	float chip = smoothstep(0.50, 0.60, mac.g * 0.55 + (1.0 - h) * 0.30 + (1.0 - rha.b) * 0.32 + 0.10 * smoothstep(0.5, 0.0, b.z));
	vec3 paint = band.yzw * (0.62 + 0.75 * clamp(lum * 4.0, 0.0, 1.0));
	col = mix(col, paint, below * (1.0 - chip));
	float line = smoothstep(0.012, 0.004, abs(b.z - edge - 0.035)); col = mix(col, paint * 0.7, line * 0.7);
	ro = mix(ro, 0.42, below * (1.0 - chip) * 0.8);
	float damp = smoothstep(0.75, 0.0, b.z + 0.5 * (mac.r - 0.5)) * 0.8 + smoothstep(0.52, 0.72, streak) * 0.75;
	col *= 1.0 - 0.45 * smoothstep(0.55, 0.75, run) * smoothstep(0.5, 4.0, b.z);
	col *= mix(vec3(1.0), vec3(0.62, 0.66, 0.52), smoothstep(0.55, 0.0, b.z) * 0.75);
	w = clamp(wet * (0.35 + damp + open), 0.0, 1.0);
#endif
	float por = 0.55;
#ifdef KIND_FLOOR
	float lvl = max(hollows(b.xy), -0.25) * 0.80 + 0.45 * open + (mac.r - 0.5) * 0.7 + (texture(noise_tex, b.xy * 0.43).g - 0.5) * 0.55 + 0.17;
	#ifdef INDOOR
	lvl -= 0.42 + 0.25 * smoothstep(3.0, 5.5, b.y);
	w *= 0.35 + 0.65 * smoothstep(6.0, 2.4, b.y);
	#endif
	float ground = (h - 0.5) * 0.42 + 0.10;
	float pud = smoothstep(-0.015, 0.07, lvl - ground) * step(0.5, wnrm.y);
	float film = smoothstep(-0.38, 0.0, lvl - ground);
	w = clamp(w * (0.72 + 0.28 * film), 0.0, 1.0);
	por = 0.62; col *= mix(0.78, 0.50, film);
#endif
	// water darkens porous material and smooths its highlights
	col *= mix(1.0, 1.0 - por * 0.78, w);
	ro = mix(ro, 0.22 + 0.30 * ro, w * 0.85);
#ifdef KIND_FLOOR
	ro = mix(ro, 0.17, film * 0.75 * w);
#endif
#ifndef KIND_FLAT
	#ifdef KIND_FLOOR
	tn = normalize(vec3(tn.xy * mix(1.0, 0.55, film), tn.z));
	#endif
	vec3 Nn = perturb(N, VERTEX, uv, tn);
#endif
	SPECULAR = 0.5;
#ifdef KIND_FLOOR
	float rmask = clamp(0.10 + open * 0.9, 0.0, 1.0);
	#ifdef INDOOR
	rmask = 0.03;
	#endif
	vec2 rg = pud > 0.01 && !mirror ? ripple_layer(b.xy, 0.24, 1.55, 3.0, rmask) + ripple_layer(b.xy + 7.3, 0.17, 1.9, 11.0, rmask) : vec2(0.0);
	vec2 wob = (texture(noise_tex, b.xy * 0.9 + scene_time * vec2(0.02, 0.013)).rg - 0.5) * 0.010;
	vec3 wn = normalize(vec3(rg * 0.22 + wob, 1.0));
	vec3 Nw = normalize((VIEW_MATRIX * vec4(wn.x, wn.z, -wn.y, 0.0)).xyz);
	Nn = normalize(mix(Nn, Nw, pud));
	col = mix(col, col * 0.42 + vec3(0.0030, 0.0026, 0.0019), pud); SPECULAR = mix(0.5, 0.28, pud);
	ro = mix(ro, mix(0.18, 0.055, smoothstep(-2.4, -0.4, scene_time)), pud);      // on the way in the lamps stand almost overhead: soften their glints in the puddles
	cav = mix(cav, 1.0, pud);
#endif
	NORMAL = Nn;
	vec3 Wn = normalize((INV_VIEW_MATRIX * vec4(Nn, 0.0)).xyz);
	ALBEDO = col; ROUGHNESS = clamp(ro, 0.05, 1.0); METALLIC = 0.0;
	AO = cav; AO_LIGHT_AFFECT = 0.35;
	vec3 gi = gi_volume(wpos, normalize(wnrm * 0.5 + Wn * 0.5));
	IRRADIANCE = vec4(gi, 1.0);
	vec3 V = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 rf = gi_volume(wpos, reflect(-V, Wn)) * 1.1;
#ifdef KIND_FLOOR
	if (has_planar > 0.5 && !mirror && wnrm.y > 0.6) {
		// planar reflection: mirrored camera, blurred by micro-roughness, stretched along the view as real wet floors do
		float dist = length(VERTEX);
		vec3 dN = Wn - vec3(0.0, 1.0, 0.0);
		vec2 off = vec2(dot(dN, INV_VIEW_MATRIX[0].xyz), -dot(dN, vec3(INV_VIEW_MATRIX[2].x, 0.0, INV_VIEW_MATRIX[2].z)) * 1.0) * vec2(0.42, 0.75) * mix(0.20, 1.0, pud);
		float rr = mix(clamp(ro, 0.1, 0.6) * 0.22, 0.0015, pud);
		vec3 acc = vec3(0.0); float a0 = ign(FRAGCOORD.xy); float wsum = 0.0;
		for (int i = 0; i < 7; i++) {
			float u = (float(i) + fract(a0 + float(i) * 0.618)) / 7.0; float an = (a0 + float(i) * 0.381966) * 6.2831853;
			vec2 k = vec2(cos(an) * 0.22, sin(an)) * sqrt(u) * rr;
			vec2 s = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + vec2(off.x, off.y) + vec2(k.x, k.y);
			acc += min(texture(planar, clamp(s, 0.001, 0.999)).rgb, vec3(6.0));
		}
		acc /= 7.0;
		rf = acc * mix(3.0, 5.2, pud);      // thin water over dark tile: lift the Fresnel a little for the lens
	}
#endif
	RADIANCE = vec4(rf, 1.0);
}
