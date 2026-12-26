// The light picture (graphics mode "Sangat Rendah"): every surface works out its own light, tone curve and grade, so the scene is drawn once.
// Lamps are baked into four channels; column g of lamps_* is the live colour * energy of lamp group g.
global uniform float scene_time;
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
const vec4 SC = vec4(1.0, 0.2, 0.2, 1.0);
const vec4 CSC = vec4(0.25, 0.05, 0.02, 1.0);
const float TORCH_FAR = 24.0;

// the OpenGL renderer hands texture colours over as they are stored (4.8), so they are turned into light here
vec3 lin(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
mat4 lamps_of(int z) { if (z == 1) return lamps_int; if (z == 2) return lamps_wing; if (z == 3) return lamps_shed; if (z == 4) return lamps_car; return lamps_ext; }
// how much a point belongs to the inside of the building (hall, shed, offices) or of the carriage
float indoors(vec3 p) {
	float h = (1.0 - smoothstep(-2.6, -1.8, p.z)) * step(-1.72, p.x); float w = smoothstep(3.40, 3.62, p.x) * step(p.x, 8.4); float c = step(abs(p.x + 7.9), 1.36) * step(abs(p.z + 9.95), 8.76) * step(0.3, p.y) * step(p.y, 3.0); return max(max(h, w), c);
}
// the last train: its headlight sweeping along the platform, then the row of lit windows going by
vec3 train_light(vec3 p, vec3 n) {
	if (train.z + train.w < 0.001) return vec3(0.0);
	vec3 h = vec3(-4.35, 2.4, train.x) - p; float r = length(h); vec3 hd = h / r; float cone = smoothstep(0.80, 0.985, hd.z); vec3 e = vec3(1.0, 0.90, 0.72) * train.z * cone * max(dot(n, hd), 0.0) / (1.0 + r * r * 0.012);
	float along = p.z - train.x; float dx = max(p.x + 3.0, 0.15); float on = smoothstep(13.0, 16.0, along) * smoothstep(63.0, 60.0, along); vec3 l = normalize(vec3(-dx, 1.55 - p.y, 0.0)); float row = mix(0.62 + 0.38 * sin((along - 0.9) * 4.42), 0.62, smoothstep(0.6, 3.2, dx));
	return e + vec3(1.0, 0.70, 0.36) * train.w * on * row * max(dot(n, l) * 0.85 + 0.15, 0.0) / (0.55 + dx * 0.9);
}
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
	x *= 1.0 + 0.9 * smoothstep(0.45, 2.2, max(max(x.r, x.g), x.b));      // stands in for the film's bloom on very bright spots
	x = tone(x); float l = dot(x, vec3(0.2126, 0.7152, 0.0722)); x = mix(vec3(l), x, 0.93);
	x += vec3(-0.0035, 0.0012, 0.0045) * smoothstep(0.35, 0.02, l) + vec3(0.010, 0.002, -0.010) * smoothstep(0.35, 0.95, l); x = mix(x, smoothstep(vec3(0.0), vec3(1.0), x), 0.30);
	vec2 c = (suv - 0.5) * vec2(1.0, 0.5625) * 1.75; x *= 1.0 - 0.36 * smoothstep(0.12, 1.05, dot(c, c));
	return clamp(x + (fract(52.9829189 * fract(dot(floor(suv * vec2(1600.0, 900.0)), vec2(0.06711056, 0.00583715)))) - 0.5) * 0.009, 0.0, 1.0);      // a little grain, as in the film: it also hides the steps between dark shades
}
// light a lamp leaves in the wet air between the eye and a surface: exact for a point lamp in even mist, thinning out with the distance from the lamp
float beams(vec3 eye, vec3 dir, float len, vec3 lamp, float soft, float fall) { vec3 o = lamp - eye; float m = dot(o, dir); float h = sqrt(max(dot(o, o) - m * m, 0.0) + soft); return (atan((len - m) / h) + atan(m / h)) / h * exp(-h * fall); }
vec3 air(vec3 x, vec3 wp, vec3 eye) {
	vec3 d = wp - eye; float len = max(length(d), 1e-3); d /= len; float in_ = indoors(wp); float out_ = 1.0 - in_ * indoors(eye);      // 0 when the whole view lies inside
	float yard = max(smoothstep(-1.4, -4.4, mix(eye.x, wp.x, 0.6)), 0.7 * smoothstep(15.0, 22.0, wp.z)) * out_; float t = exp(-len * (0.012 + 0.034 * yard));
	vec3 glow = lamps_ext[0].rgb * beams(eye, d, len, vec3(0.55, 3.45, -1.55), 0.30, 0.45) * 0.0021 + lamps_ext[1].rgb * (beams(eye, d, len, vec3(0.55, 2.80, 3.55), 0.20, 0.80) + 0.7 * beams(eye, d, len, vec3(0.55, 2.85, 10.5), 0.20, 0.80)) * 0.00045 + lamps_ext[2].rgb * mix(0.25, 1.0, yard) * beams(eye, d, len, vec3(-9.42, 6.10, -7.02), 0.80, 0.17) * 0.0007;
	vec3 mid = eye + d * min(len * 0.6, 9.0) - vec3(-9.42, 4.0, -7.02); float near = dot(mid, mid) / 45.0; glow += lamps_ext[2].rgb * (1.0 - t) * yard * 0.0022 / (1.0 + near * near);      // the yard's own mist, lit from the lamp
	// the flashlight's own cone, from behind it: the narrow part at the lens is a mesh (beam.gdshader)
	vec3 o = torch_at - eye, q = wp - torch_at; float m = dot(o, d), h = sqrt(max(dot(o, o) - m * m, 0.0) + 0.09); vec3 lit = torch_beam.rgb * (max(atan((len - m) / h), 0.0) / h * smoothstep(0.905, 0.985, dot(q, torch_dir) / max(length(q), 0.05)) * 0.00016);
	return x * t + glow * out_ + lit + mix(vec3(0.0055, 0.0085, 0.0110), vec3(0.0010, 0.0017, 0.0023), 1.0 - in_) * (1.0 - exp(-len * 0.12));
}
