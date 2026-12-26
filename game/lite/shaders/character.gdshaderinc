// People (and, with DEPTH_ONLY, their outline in the flashlight's shadow map). Light comes from the baked air volumes, read per vertex.  CLOTH: folds simulated for the film, stored in each vertex's own frame.  TEXTURED: scanned surface
#include "res://lite/shaders/common.gdshaderinc"
#ifndef DEPTH_ONLY
#include "res://lite/shaders/torch.gdshaderinc"
#endif
#ifdef TEXTURED
uniform sampler2D tex_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_b : filter_linear_mipmap, repeat_enable;
uniform float weave_k = 0.8;
#endif
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
// the air of the place it stands in, and of the one it is coming from while it changes over
uniform sampler3D air_a : filter_linear, repeat_disable; uniform sampler3D air_b : filter_linear, repeat_disable;
uniform vec3 lo_a; uniform vec3 hi_a; uniform vec3 lo_b; uniform vec3 hi_b; uniform int zone_a = 0; uniform int zone_b = 0; uniform float zone_k = 0.0;
#ifdef CLOTH
uniform sampler2D fold_off : filter_nearest, repeat_disable; uniform sampler2D fold_nrm : filter_nearest, repeat_disable; uniform ivec2 fold_dim = ivec2(2048, 6);
instance uniform vec4 fold_a = vec4(0.0);       // legs and torso: frame, next frame, blend, share of clip B
instance uniform vec4 fold_b = vec4(0.0);
instance uniform vec4 fold_c = vec4(0.0);       // arms: the same, w = how far the arms are raised
void fold(int id, vec4 f, out vec3 o, out vec3 n) { ivec2 c = ivec2(id % fold_dim.x, id / fold_dim.x); ivec2 a = c + ivec2(0, int(f.x) * fold_dim.y), b = c + ivec2(0, int(f.y) * fold_dim.y); o = mix(texelFetch(fold_off, a, 0).xyz, texelFetch(fold_off, b, 0).xyz, f.z); n = mix(texelFetch(fold_nrm, a, 0).xyz, texelFetch(fold_nrm, b, 0).xyz, f.z) * 2.0 - 1.0; }
#endif
#ifndef DEPTH_ONLY
// The engine's OpenGL skinning hands every vertex the same tangent (4.8), so the bones are applied here: CUSTOM1 = four bones, CUSTOM2 = their shares
uniform bool skinned = false; uniform sampler2D bones : filter_nearest, repeat_disable;
void carry(vec4 b, vec4 w, inout vec3 v, inout vec3 n, inout vec3 t) {
	vec4 r0 = vec4(0.0), r1 = vec4(0.0), r2 = vec4(0.0); for (int i = 0; i < 4; i++) { int k = int(b[i] + 0.5); r0 += w[i] * texelFetch(bones, ivec2(k, 0), 0); r1 += w[i] * texelFetch(bones, ivec2(k, 1), 0); r2 += w[i] * texelFetch(bones, ivec2(k, 2), 0); }
	v = vec3(dot(r0, vec4(v, 1.0)), dot(r1, vec4(v, 1.0)), dot(r2, vec4(v, 1.0))); n = normalize(vec3(dot(r0.xyz, n), dot(r1.xyz, n), dot(r2.xyz, n))); t = normalize(vec3(dot(r0.xyz, t), dot(r1.xyz, t), dot(r2.xyz, t)));
}
#endif
#ifndef SOFT
#define SOFT 1.0
#endif
varying vec3 open;      // share of the air around that this point sees: front, back; and of what is above it
#ifdef CROWD
varying float weave_; varying vec3 cloth_; varying float kind_; varying vec3 obj;      // passengers: cloth keeps the weave, skin does not; every one of them in a colour of his own
uniform float soaked = 0.25;
#endif
varying vec3 amb; varying vec3 key; varying vec4 tint; varying vec3 wpos; varying float depth;
void gather(sampler3D vol, vec3 p, vec3 lo, vec3 hi, int z, float k, inout vec3 c0, inout vec3 c1) {
	vec3 q = (p - lo) / (hi - lo); mat4 L = lamps_of(z); float far = WORLD == 0 && z == 1 ? mix(1.0, 0.30, smoothstep(5.0, 9.0, p.y)) : 1.0; k *= z == 0 ? 0.78 : 1.0; vec3 sz = vec3(textureSize(vol, 0)); float nz = sz.z / 4.0; vec3 n = vec3(sz.xy, nz); vec3 u = (clamp(q, 0.0, 1.0) * (n - 1.0) + 0.5) / n;
	for (int g = 0; g < 4; g++) { vec4 s = textureLod(vol, vec3(u.xy, (u.z + float(g)) / 4.0), 0.0); vec3 col = L[g].rgb * (g == 1 ? k : k * far); c0 += col * (s.x + (WORLD == 1 && g == 3 ? 0.17 : 0.0)); if (WORLD == 0 && g == 3) c0 += dawn.rgb * 4.2 * k * (z == 0 ? 1.0 : 0.25); c1 += dot(col, vec3(0.3, 0.55, 0.15)) * vec3(s.y, s.w, -s.z); }
}
void vertex() {
	tint = CUSTOM0; open = COLOR.rgb;
#ifdef CROWD
	weave_ = COLOR.a; cloth_ = INSTANCE_CUSTOM.rgb; kind_ = INSTANCE_CUSTOM.a; obj = VERTEX;
	#ifdef ALONE
	cloth_ = vec3(1.0); kind_ = 0.0;
	#endif
#endif
#ifndef DEPTH_ONLY
	if (skinned) carry(CUSTOM1, CUSTOM2, VERTEX, NORMAL, TANGENT);
#endif
#ifdef TEXTURED
	float hand = UV2.y > 1.5 ? -1.0 : 1.0; vec3 B = cross(NORMAL, TANGENT) * hand;
	#ifndef CLOTH
	BINORMAL = B;
	#endif
#endif
#ifdef CLOTH
	float arm = UV2.y > 1.5 ? UV2.y - 2.0 : UV2.y; int id = int(UV2.x + 0.5); vec3 oa, na, ob, nb; fold(id, fold_a, oa, na); if (fold_a.w > 0.001) { fold(id, fold_b, ob, nb); oa = mix(oa, ob, fold_a.w); na = mix(na, nb, fold_a.w); }
	float m = fold_c.w * smoothstep(0.10, 0.70, arm); if (m > 0.001) { fold(id, fold_c, ob, nb); oa = mix(oa, ob, m); na = mix(na, nb, m); }
	VERTEX += TANGENT * oa.x + B * oa.y + NORMAL * oa.z; vec3 nn = normalize(TANGENT * na.x + B * na.y + NORMAL * na.z); TANGENT = normalize(TANGENT - nn * dot(nn, TANGENT)); NORMAL = nn; BINORMAL = cross(TANGENT, nn) * hand;      // these UVs run the other way up
#endif
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wpos = w; depth = (dot(w - torch_at, torch_dir) + 0.15) / TORCH_FAR;      // the outline is coarser than the body it stands for, so it stays a little behind it
#ifndef DEPTH_ONLY
	vec3 p = vec3(w.x, -w.z, w.y); amb = vec3(0.0); key = vec3(0.0);
	if (zone_k < 0.999) gather(air_a, p, lo_a, hi_a, zone_a, 1.0 - zone_k, amb, key);
	if (zone_k > 0.001) gather(air_b, p, lo_b, hi_b, zone_b, zone_k, amb, key);
#endif
}
#ifdef DEPTH_ONLY
void fragment() { ALBEDO = vec3(floor(clamp(depth, 0.0, 1.0) * 255.0) / 255.0, fract(clamp(depth, 0.0, 0.9999) * 255.0), 0.0); }
#else
void fragment() {
	vec3 N = normalize(NORMAL); float occ = 1.0; vec3 Nn = N; float ro, soak, mt = 0.0; vec3 col;
#ifdef TEXTURED
	#ifdef HAIR
	vec4 a = texture(tex_a, UV); if (a.a < 0.34) discard;
	col = lin(a.rgb); ro = 0.40; soak = 0.0; vec2 tn = vec2(0.0); if (!FRONT_FACING) N = -N;
	#else
	vec4 a = texture(tex_a, UV), b = texture(tex_b, UV); a.rgb = lin(a.rgb); vec2 tn = unpack_xy(b.xy, weave_k);
	#endif
	#ifdef HAIR
	#elif defined(CROWD)
	vec3 mac = texture(noise_tex, UV * 0.21).rgb; tn *= weave_; col = tint.rgb * mix(vec3(1.0), cloth_ * (0.55 + 1.5 * clamp(dot(a.rgb, vec3(0.333)) * 2.6, 0.0, 1.0)), weave_) * (0.80 + 0.40 * mac.g); ro = mix(tint.a, 0.5 * (tint.a + a.a), weave_); soak = clamp(soaked * mix(0.35, 0.55 + 0.9 * mac.r, weave_), 0.0, 1.0);
	float dark_ = (1.0 - weave_) * smoothstep(0.022, 0.012, dot(tint.rgb, vec3(0.333)));      // hair and velvet
	col *= mix(1.0, 0.35 + 1.5 * texture(noise_tex, vec2(atan(obj.x, obj.z) * 5.0, obj.y * 1.3)).b, dark_); ro = mix(ro, 0.82, dark_);
	if (weave_ > 0.5 && tint.r > 0.12) {      // woven stripes, checks, batik: what people wore to travel
		float k = floor(kind_ * 4.0 + 0.5); float up = obj.y + obj.z * 0.3; vec2 st = vec2(fract(obj.x * 26.0), fract(up * 26.0)); float line = smoothstep(0.30, 0.38, st.x) * smoothstep(0.80, 0.72, st.x), line2 = smoothstep(0.30, 0.38, st.y) * smoothstep(0.80, 0.72, st.y);
		if (k == 1.0) col *= mix(0.55, 1.15, line); else if (k == 2.0) col *= mix(0.55, 1.1, line) * mix(0.62, 1.1, line2);
		else if (k == 3.0) { float b = texture(noise_tex, UV * 1.7).r, c = abs(fract(length(fract(vec2(obj.x, up) * 11.0) - 0.5) * 3.0 + b * 0.8) - 0.5); col *= mix(vec3(0.42, 0.30, 0.22), vec3(1.25, 1.12, 0.9), smoothstep(0.12, 0.24, c)); }
	}
	#elif defined(CLOTH_MAPS)
	col = a.rgb; ro = a.a; occ = b.b; soak = clamp(b.a * 1.1, 0.0, 1.0) * tint.a;
	#else
	float lu = dot(a.rgb, vec3(0.333)); col = tint.rgb * (0.45 + 1.1 * clamp(lu * 3.2, 0.0, 1.3)); ro = a.a; vec3 mac = texture(noise_tex, UV * 0.13).rgb; col *= 0.72 + 0.56 * mac.g; soak = clamp(tint.a * (0.55 + 0.9 * mac.r), 0.0, 1.0);
	#endif
	Nn = normalize(TANGENT * tn.x - BINORMAL * tn.y + N * sqrt(max(1.0 - dot(tn, tn), 0.05)));
#else
	col = tint.rgb; ro = tint.a; soak = 0.0; mt = ro < 0.2 ? 1.0 : 0.0;
#endif
	occ *= FRONT_FACING ? open.r : open.g;
#ifndef HAIR
	if (!FRONT_FACING) Nn = -Nn;
#endif
	col *= mix(1.0, 0.52, soak); ro = mix(ro, 0.50, soak * 0.8);
	vec3 Wn = normalize((INV_VIEW_MATRIX * vec4(Nn, 0.0)).xyz), V = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); float la = max(dot(amb, vec3(0.3, 0.55, 0.15)), 1e-6); vec3 d = key / la;
	float dl = min(length(d), 1.0) * SOFT; vec3 L = normalize(d + 1e-6); float ka = (1.0 - dl) / (1.0 + dl), pw = 1.0 + 2.0 * dl;      // light from one side or from all round: the usual non-linear reading of first-order harmonics
	float sh = mix(1.0, FRONT_FACING ? open.b : open.g * 0.4, clamp(L.y * 1.5, 0.0, 1.0));      // hood, head and pack keep off what comes from the lamps overhead
	vec3 light = amb * (ka + (1.0 - ka) * (pw + 1.0) * pow(0.5 + 0.5 * dot(L, Wn), pw) * mix(0.25, 1.0, sh)) * occ; vec3 spec = amb * (1.0 + 1.75 * dl) * min(dl * 1.3, 1.0) * glint(Wn, V, L, max(ro, 0.22), 0.035) * occ * sh;
	float fr = pow(1.0 - clamp(dot(Wn, V), 0.0, 1.0), 4.0); spec += amb * (ka + (1.0 - ka) * (pw + 1.0) * pow(0.5 + 0.5 * dot(L, reflect(-V, Wn)), pw)) * (0.045 + 0.16 * fr) * occ * mix(0.35, 1.0, sh);      // the wet skin of everything mirrors the air around it
#ifdef CLOTH_MAPS
	light *= 1.0 + 0.5 * fr;
#endif
#ifdef CROWD
	spec *= mix(1.0, 0.22, dark_) * mix(0.55, 1.0, weave_);
#endif
	vec3 l; vec3 t = torch_light(wpos, Wn, l) * mix(occ, 1.0, 0.45); vec3 sd = wpos - torch_at; light += t + bounce_light(wpos, Wn, mix(zone_a > 0 ? 1.0 : 0.0, zone_b > 0 ? 1.0 : 0.0, zone_k)) * mix(occ, 1.0, 0.3) + train_light(wpos, Wn) * occ;
	if (t.r > 1e-5) spec += t / max(dot(Wn, l), 0.05) * glint(Wn, V, l, max(ro, 0.16), 0.035);
#ifdef HAIR
	spec *= 0.30;
#endif
	float s2 = dot(sd, sd); if (s2 < 0.72) { float k = 1.0 - s2 / 0.72; light += vec3(1.0, 0.93, 0.82) * 0.15 * torch_state.x * k * k * max(dot(Wn, -sd) / sqrt(s2 + 1e-5), 0.0) / pow(max(s2, 0.0016), 0.8); }      // scattered back by the wet air in front of the lens
	ALBEDO = finish(air(col * (1.0 - mt * 0.6) * light + spec * mix(vec3(1.0), col, mt), wpos, CAMERA_POSITION_WORLD), SCREEN_UV);
}
#endif
