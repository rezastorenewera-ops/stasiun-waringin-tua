// The light picture (graphics mode "Sangat Rendah"): every surface works out its own light, tone curve and grade, so the scene is drawn once.
// Lamps are baked into four channels; column g of lamps_* is the live colour * energy of lamp group g.
#ifndef WORLD
#define WORLD 0      // 0 station, 1 inside the train, 2 the river.  tools/build_dunia.gd writes the variants w1, w2 of the other shaders
#endif
global uniform float scene_time;
#if WORLD == 0
global uniform float hall_mist;
#endif
global uniform mat4 lamps_ext;        // door lamp | tubes | yard lamp | sky
global uniform mat4 lamps_int;        // hall: door lamp | its own lamps | yard and tubes | sky
global uniform mat4 lamps_wing;       // corridor | ticket office and office | yard and tubes | sky
global uniform mat4 lamps_shed;       // its lamp | the hall's | yard | sky
global uniform mat4 lamps_car;        // lantern | - | yard | sky
global uniform vec4 train;            // z of the front end, side of the track it lights (x), headlight, windows
global uniform vec4 torch_state;      // x strength
global uniform vec4 torch_beam;       // colour * energy
global uniform vec3 torch_at; global uniform vec3 torch_dir; global uniform mat4 torch_mat;
global uniform vec4 torch_bounce;     // where the beam lands, and how bright
global uniform float exposure;
global uniform vec4 dawn;             // what the morning adds to the open air; w: 1 = the rain has stopped
const vec4 SC = vec4(1.0, 0.2, 0.2, 1.0);
const vec4 CSC = vec4(0.25, 0.05, 0.02, 1.0);
const float TORCH_FAR = 24.0;

// the OpenGL renderer hands texture colours over as they are stored (4.8), so they are turned into light here
vec3 lin(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
mat4 lamps_of(int z) { if (z == 1) return lamps_int; if (z == 2) return lamps_wing; if (z == 3) return lamps_shed; if (z == 4) return lamps_car; return lamps_ext; }
#if WORLD == 1
// ---- on the train.  train: how far the land has gone by | z of a lamp beside the track | its strength | its side
float indoors(vec3 p) { return step(abs(p.x), 1.70) * step(-57.1, p.z) * step(p.z, 0.2); }
vec3 train_light(vec3 p, vec3 n) {
	if (p.z < -57.12) { vec3 d = p - vec3(0.0, 1.4, -57.2); float r2 = dot(d, d); vec3 k = d / sqrt(r2); return lamps_ext[0].rgb * smoothstep(0.90, 0.995, -k.z) * max(dot(n, -k), 0.0) * 260.0 / (60.0 + r2); }      // the headlight
	if (train.z < 0.001 || p.z < -49.0) return vec3(0.0);
	float s = train.w; vec3 d = vec3(5.7 * s, 3.3, train.y) - p; float r = length(d); float k = (1.64 * s - p.x) / d.x; if (k < 0.0 || k > 1.0 || (s > 0.0 && p.x < 0.29 && p.z < -33.1 && p.z > -45.8) || (s < 0.0 && p.x > 0.29 && p.z < -33.1 && p.z > -45.8)) return vec3(0.0);
	vec3 q = p + d * k; float c = p.z > -14.5 ? (q.z + 1.59) / 1.62 : p.z > -31.5 ? (q.z + 16.90) / 1.75 : (q.z + 33.20) / 1.62; float w = abs(fract(c + 0.5) - 0.5) * 1.62; float half_ = p.z < -31.5 ? 0.50 : 0.43;
	return vec3(1.0, 0.80, 0.52) * train.z * smoothstep(half_ + 0.05, half_ - 0.05, w) * smoothstep(0.90, 1.0, q.y) * smoothstep(1.76, 1.66, q.y) * max(dot(n, d) / r, 0.0) * 9.0 / (6.0 + r * r * 0.35);
}
#elif WORLD == 2
// ---- the river.  train, once it rolls: x and z of its lamp | where it is heading | strength (0: it stands, and its lamp is baked)
vec3 lamp_place() { return train.w > 0.001 ? vec3(train.x, 1.55, train.y) : vec3(0.0, 1.55, -0.1); }
vec3 lamp_way() { return train.w > 0.001 ? vec3(-sin(train.z), 0.0, -cos(train.z)) : vec3(0.0, 0.0, -1.0); }
float indoors(vec3 p) { return step(abs(p.x - 5.6), 1.36) * step(abs(p.z + 15.0), 1.56) * step(p.y, 2.6); }
vec3 train_light(vec3 p, vec3 n) {
	if (train.w < 0.001) return vec3(0.0);
	vec3 h = lamp_place() - p; float r = length(h); h /= r; vec3 w = lamp_way(); vec3 e = vec3(1.0, 0.93, 0.80) * train.w * smoothstep(0.86, 0.99, -dot(h, w)) * max(dot(n, h), 0.0) * 26.0 / (6.0 + r * r * 0.12);
	vec3 q = p - lamp_place(); float along = -dot(q, w); float side = abs(dot(q, vec3(-w.z, 0.0, w.x))); vec3 l = normalize(vec3(0.0, 1.0, 0.0) + sign(dot(q, vec3(-w.z, 0.0, w.x))) * -vec3(-w.z, 0.0, w.x) * max(side - 1.2, 0.2) * 0.7);      // and the row of windows behind it
	return e + vec3(1.0, 0.66, 0.32) * train.w * smoothstep(10.4, 12.0, along) * smoothstep(22.6, 21.0, along) * (0.62 + 0.38 * sin(along * 3.88)) * step(1.36, side) * (max(dot(n, l), 0.0) * 0.85 + 0.15) * 1.5 / (0.6 + side * side * 0.30);
}
#else
// how much a point belongs to the inside of the building (hall, shed, offices) or of the carriage
float indoors(vec3 p) {
	float h = (1.0 - smoothstep(-2.6, -1.8, p.z)) * step(-1.72, p.x) * step(p.x, 8.6) * step(-24.0, p.z) * step(p.y, 9.5); float w = smoothstep(3.40, 3.62, p.x) * step(p.x, 8.4) * step(p.z, 14.9) * step(-24.0, p.z) * step(p.y, 5.5); float c = step(abs(p.x + 7.9), 1.36) * step(abs(p.z + 9.95), 8.76) * step(0.3, p.y) * step(p.y, 3.0); return max(max(h, w), c);
}
// the last train: its headlight sweeping along the platform, then the row of lit windows going by
vec3 train_light(vec3 p, vec3 n) {
	if (train.z + train.w < 0.001) return vec3(0.0);
	vec3 h = vec3(-4.35, 2.4, train.x) - p; float r = length(h); vec3 hd = h / r; float cone = smoothstep(0.80, 0.985, hd.z); vec3 e = vec3(1.0, 0.90, 0.72) * train.z * cone * max(dot(n, hd), 0.0) / (1.0 + r * r * 0.012);
	float along = p.z - train.x; float dx = max(p.x + 3.0, 0.15); float on = smoothstep(13.0, 16.0, along) * smoothstep(63.0, 60.0, along); vec3 l = normalize(vec3(-dx, 1.55 - p.y, 0.0)); float row = mix(0.62 + 0.38 * sin((along - 0.9) * 4.42), 0.62, smoothstep(0.6, 3.2, dx));
	return e + vec3(1.0, 0.70, 0.36) * train.w * on * row * max(dot(n, l) * 0.85 + 0.15, 0.0) / (0.55 + dx * 0.9);
}
#endif
#if WORLD == 0
// Project the yard lamp through the three window openings. The penumbra
// widens away from the sill. Both the actor and the set sample the same beam.
vec3 through_windows(vec3 p, vec3 n) {
	if (lamps_ext[2].b <= 0.0 || p.x < -1.51 || p.x > 6.6 || p.z > -2.3 || p.z < -14.5) return vec3(0.0);
	vec3 to_post = vec3(-9.42, 6.10, -7.02) - p;
	float u = (p.x + 1.51) / (-to_post.x);
	vec2 hit = p.yz + u * to_post.yz;
	vec3 offsets = abs(hit.y + vec3(4.75, 7.55, 10.55));
	float edge = max(abs(hit.x - 1.80) - 0.8, min(min(offsets.x, offsets.y), offsets.z) - 0.55);
	float pen = 0.045 + 0.48 * u;
	float mask = 1.0 - smoothstep(-pen, pen, edge);
	float facing = max(dot(n, normalize(to_post)), 0.0);
	// Diffuse skylight around the beam gives the shoulders a soft edge.
	float fill = (1.0 - smoothstep(-5.0, -2.3, p.z)) * smoothstep(-14.2, -11.5, p.z);
	fill *= 1.0 - smoothstep(1.6, 4.9, p.x);
	float sky = max(dot(n, vec3(-0.88, 0.46, -0.12)), 0.0);
	return lamps_ext[2].rgb * (mask * (0.031 + 0.54 * facing) / dot(to_post, to_post)
		+ fill * (0.00005 + 0.00055 * sky));
}
// Integrate the brightest part of each cone as a soft ellipsoid along
// the view segment. Clip to the surface, including any actors in front.
float haze(vec3 eye, vec3 ray, float len, float z) {
	vec3 a = eye - vec3(-0.15, 1.06, z + 0.175 * (z + 7.02));
	a = vec3(a.x * 0.46, (a.y + 0.54 * a.x) * 1.25, (a.z - a.x * (z + 7.02) * 0.126) * 1.55);
	vec3 b = vec3(ray.x * 0.46, (ray.y + 0.54 * ray.x) * 1.25, (ray.z - ray.x * (z + 7.02) * 0.126) * 1.55);
	float inv = inversesqrt(dot(b,b));
	float mid = -dot(a,b) * inv;
	float radius = max(0.0, 1.0 - dot(a,a) + mid * mid);
	float span = smoothstep(-1.0, 1.0, mid) - smoothstep(-1.0, 1.0, mid - len / inv);
	return radius * radius * inv * span;
}
#endif
vec4 lamp_e(vec4 coded) { return coded * coded * SC; }
vec2 unpack_xy(vec2 t, float k) { return (t * 2.0 - 1.0) * k; }
float hash21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 hash22(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
// wet highlight of one lamp; the baked light already knows distance, cone and shadow
float glint(vec3 n, vec3 v, vec3 l, float ro, float f0) {
	vec3 h = normalize(v + l); float a = ro * ro, a2 = a * a; float nh = max(dot(n, h), 0.0), nl = max(dot(n, l), 0.0), nv = max(dot(n, v), 1e-3), vh = max(dot(v, h), 0.0);
	float d = nh * nh * (a2 - 1.0) + 1.0; float vis = 0.5 / max(mix(2.0 * nl * nv, nl + nv, a), 1e-3); float f = f0 + (1.0 - f0) * pow(1.0 - vh, 5.0);
	return min(a2 / (d * d) * vis * f * nl, 24.0);
}
// AgX as the film is graded with (curve fitted to the engine's own output), then the film's finishing pass
vec3 tone(vec3 x) {
	x = mat3(vec3(0.544814746, 0.140416948, 0.088810420), vec3(0.373787398, 0.754137555, 0.178871756), vec3(0.081397855, 0.105445497, 0.732317824)) * max(x * exposure, vec3(0.0));
	x = (clamp(log2(max(x, vec3(1e-10))), -12.47393119, 4.02606881) + 12.47393119) / 16.5;
	x = x * (-0.8039 + x * (13.2633 + x * (-62.94 + x * (138.7749 + x * (-132.915 + x * 45.6357))))); x = pow(clamp(x, 0.0, 1.0), vec3(2.4));
	x = max(mat3(vec3(1.964887412, -0.299313365, -0.164352743), vec3(-0.855988496, 1.326397965, -0.238183969), vec3(-0.108898916, -0.027084600, 1.402536712)) * x, vec3(0.0));
	return mix(12.92 * x, 1.055 * pow(x, vec3(0.41666667)) - 0.055, step(vec3(0.0031308), x));
}
vec3 finish(vec3 x, vec2 suv) {
#if WORLD == 0
	// Preserve the shoulder of the AgX curve. Reduce chroma most near white.
	x = tone(x);
	float l = dot(x, vec3(0.2126, 0.7152, 0.0722));
	x = mix(vec3(l), x, 0.76 - 0.18 * smoothstep(0.60, 0.94, l));
	x = mix(x, smoothstep(vec3(0.0), vec3(1.0), x), 0.22);
	vec2 c = (suv - 0.5) * vec2(1.0, 0.5625) * 1.75;
	x *= 1.0 - 0.23 * smoothstep(0.12, 1.05, dot(c, c));
#else
	x *= 1.0 + 0.9 * smoothstep(0.45, 2.2, max(max(x.r, x.g), x.b));      // stands in for the film's bloom on very bright spots
	x = tone(x); float l = dot(x, vec3(0.2126, 0.7152, 0.0722)); x = mix(vec3(l), x, 0.93);
	x += vec3(-0.0035, 0.0012, 0.0045) * smoothstep(0.35, 0.02, l) + vec3(0.010, 0.002, -0.010) * smoothstep(0.35, 0.95, l); x = mix(x, smoothstep(vec3(0.0), vec3(1.0), x), 0.30);
	vec2 c = (suv - 0.5) * vec2(1.0, 0.5625) * 1.75; x *= 1.0 - 0.36 * smoothstep(0.12, 1.05, dot(c, c));
#endif
	return clamp(x + (fract(52.9829189 * fract(dot(floor(suv * vec2(1600.0, 900.0)), vec2(0.06711056, 0.00583715)))) - 0.5) * 0.009, 0.0, 1.0);      // a little grain, as in the film: it also hides the steps between dark shades
}
// light a lamp leaves in the wet air between the eye and a surface: exact for a point lamp in even mist, thinning out with the distance from the lamp
float beams(vec3 eye, vec3 dir, float len, vec3 lamp, float soft, float fall) { vec3 o = lamp - eye; float m = dot(o, dir); float h = sqrt(max(dot(o, o) - m * m, 0.0) + soft); return (atan((len - m) / h) + atan(m / h)) / h * exp(-h * fall); }
#if WORLD == 1
vec3 air(vec3 x, vec3 wp, vec3 eye) {
	vec3 d = wp - eye; float len = max(length(d), 1e-3); d /= len; float in_ = indoors(wp); float room = in_ > 0.5 ? len : 3.0; float t = exp(-room * 0.016 - (1.0 - in_) * max(len - 3.0, 0.0) * 0.020);
	vec3 o = torch_at - eye, q = wp - torch_at; float m = dot(o, d), h = sqrt(max(dot(o, o) - m * m, 0.0) + 0.09); vec3 lit = torch_beam.rgb * (max(atan((min(len, m + 14.0) - m) / h), 0.0) / h * smoothstep(0.905, 0.985, dot(q, torch_dir) / max(length(q), 0.05)) * 0.00016);
	vec3 glow = vec3(0.0); if (in_ < 0.5 && wp.z < -57.2) { vec3 hl = vec3(0.0, 1.4, -57.2); vec3 mid = eye + d * min(len * 0.7, 26.0); vec3 k = mid - hl; glow = lamps_ext[0].rgb * smoothstep(0.90, 0.99, -k.z / max(length(k), 0.1)) * (1.0 - exp(-len * 0.05)) * 0.0011; }
	return x * t + lit + glow + mix(lamps_ext[3].rgb * 0.62, vec3(0.0010, 0.0016, 0.0022), in_) * (1.0 - exp(-len * 0.10));
}
#elif WORLD == 2
// headlight of the engine, the lamp in the hut, the lantern at the broken end: all in heavy rain
vec3 air(vec3 x, vec3 wp, vec3 eye) {
	vec3 d = wp - eye; float len = max(length(d), 1e-3); d /= len; float both = indoors(wp) * indoors(eye); float t = exp(-len * mix(0.036, 0.012, both));
	vec3 hl = lamp_place(), hw = lamp_way(); vec3 glow = vec3(0.0); float w = 0.0;
	for (int i = 0; i < 4; i++) { float s = min(len, 34.0) * (float(i) + 0.5) / 4.0; vec3 k = eye + d * s - hl; float r = length(k); w += smoothstep(0.930, 0.998, dot(k, hw) / max(r, 0.05)) / (1.0 + r * r * 0.022) * exp(-s * 0.06); }
	glow += (lamps_ext[0].rgb + vec3(40.0, 37.0, 32.0) * train.w) * w * min(len, 34.0) * 0.00026 + lamps_ext[2].rgb * beams(eye, d, len, vec3(-1.02, 1.32, -56.4), 0.12, 0.70) * 0.0010 + lamps_ext[1].rgb * beams(eye, d, len, vec3(3.9, 2.35, -15.0), 0.20, 0.60) * 0.0009;
	vec3 o = torch_at - eye, q = wp - torch_at; float m = dot(o, d), h = sqrt(max(dot(o, o) - m * m, 0.0) + 0.09); vec3 lit = torch_beam.rgb * (max(atan((len - m) / h), 0.0) / h * smoothstep(0.905, 0.985, dot(q, torch_dir) / max(length(q), 0.05)) * 0.00020);
	return x * t + glow * (1.0 - both) + lit + mix(lamps_ext[3].rgb * 0.55, vec3(0.0010, 0.0017, 0.0023), both) * (1.0 - exp(-len * 0.085));
}
#else
vec3 sky_of(vec3 d) { return vec3(0.0012, 0.0020, 0.0030) + dawn.rgb * (0.6 + 1.5 * smoothstep(0.35, -0.02, d.y)); }
vec3 air(vec3 x, vec3 wp, vec3 eye) {
	vec3 d = wp - eye; float len = max(length(d), 1e-3); d /= len; float in_ = indoors(wp); float out_ = 1.0 - in_ * indoors(eye);      // 0 when the whole view lies inside
	vec3 some = eye + d * min(len, 15.0);      // how much of the yard's mist lies in between: judged by the first metres, or far things would show the border as a line in the sky
	float yard = max(smoothstep(-1.4, -4.4, mix(eye.x, some.x, 0.6)), 0.7 * smoothstep(15.0, 22.0, some.z)) * out_; float t = exp(-len * (0.012 + 0.034 * yard)); x = mix(x, sky_of(d), smoothstep(38.0, 88.0, len) * out_);      // the land ends in the haze
	vec3 glow = lamps_ext[0].rgb * beams(eye, d, len, vec3(0.55, 3.45, -1.55), 0.30, 0.45) * 0.0009 + lamps_ext[1].rgb * (beams(eye, d, len, vec3(0.55, 2.80, 3.55), 0.20, 0.80) + 0.7 * beams(eye, d, len, vec3(0.55, 2.85, 10.5), 0.20, 0.80)) * 0.00045 + lamps_ext[2].rgb * mix(0.25, 1.0, yard) * beams(eye, d, len, vec3(-9.42, 6.10, -7.02), 0.80, 0.17) * 0.0007;
	vec3 mid = eye + d * min(len * 0.6, 9.0) - vec3(-9.42, 4.0, -7.02); float near = dot(mid, mid) / 45.0; glow += lamps_ext[2].rgb * (1.0 - t) * yard * 0.0022 / (1.0 + near * near);      // the yard's own mist, lit from the lamp
	// the flashlight's own cone, from behind it: the narrow part at the lens is a mesh (beam.gdshader)
	vec3 o = torch_at - eye, q = wp - torch_at; float m = dot(o, d), h = sqrt(max(dot(o, o) - m * m, 0.0) + 0.09); vec3 lit = torch_beam.rgb * (max(atan((len - m) / h), 0.0) / h * smoothstep(0.905, 0.985, dot(q, torch_dir) / max(length(q), 0.05)) * 0.00016);
	if (hall_mist > 0.0 && wp.z < -2.4) {
		float mist = haze(eye,d,len,-4.75) + haze(eye,d,len,-7.55) + haze(eye,d,len,-10.55);
		x += lamps_ext[2].rgb * 0.00013 * mist * hall_mist * smoothstep(2.4, 3.4, -wp.z);
	}
	return x * t + glow * out_ + 0.51 * lit + mix(vec3(0.0021, 0.0034, 0.0049), vec3(0.0045, 0.0070, 0.010), out_) * (1.0 - exp(-len * 0.092)) + dawn.rgb * 1.5 * out_ * (1.0 - in_) * (1.0 - exp(-max(len - 3.0, 0.0) * 0.040));
}
#endif
