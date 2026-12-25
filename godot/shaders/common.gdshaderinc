// Shared by every surface shader of the station.
global uniform float scene_time;
global uniform float frame_seed;
global uniform vec4 gi_door;      // rgb = colour * energy of each lamp group, driven by director.gd
global uniform vec4 gi_tube;
global uniform vec4 gi_post;
global uniform vec4 gi_sky;
uniform sampler3D gi_ext : filter_linear, repeat_disable;
uniform sampler3D gi_int : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D rain_height : filter_linear, repeat_disable;

const vec3 EXT_LO = vec3(-4.6, -15.0, 0.06);  const vec3 EXT_HI = vec3(5.4, 2.07, 4.9);
const vec3 INT_LO = vec3(-1.43, 2.47, 0.06);  const vec3 INT_HI = vec3(6.5, 14.1, 4.42);

vec3 to_plan(vec3 p) { return vec3(p.x, -p.z, p.y); }     // engine axes -> survey axes (x east, y along the platform, z up)

vec4 gi_fetch(sampler3D vol, vec3 q, int g) {
	float nz = float(textureSize(vol, 0).z) / 4.0;
	vec3 n = vec3(vec2(textureSize(vol, 0).xy), nz);
	vec3 u = (clamp(q, 0.0, 1.0) * (n - 1.0) + 0.5) / n;
	return textureLod(vol, vec3(u.xy, (u.z + float(g)) / 4.0), 0.0);
}
float sh_eval(vec4 c, vec3 n) { return max(c.x + 1.75 * dot(c.yzw, n), c.x * 0.12); }

vec3 gi_volume(vec3 wp, vec3 wn) {
	vec3 b = to_plan(wp), n = to_plan(wn);
	b += n * 0.20;
	float k = smoothstep(2.12, 2.44, b.y) * step(-1.62, b.x);
	vec3 o = vec3(0.0);
	if (k < 1.0) {
		vec3 q = (b - EXT_LO) / (EXT_HI - EXT_LO);
		o += (1.0 - k) * (gi_door.rgb * sh_eval(gi_fetch(gi_ext, q, 0), n) + gi_tube.rgb * sh_eval(gi_fetch(gi_ext, q, 1), n)
			+ gi_post.rgb * sh_eval(gi_fetch(gi_ext, q, 2), n) + gi_sky.rgb * sh_eval(gi_fetch(gi_ext, q, 3), n));
	}
	if (k > 0.0) {
		vec3 q = (b - INT_LO) / (INT_HI - INT_LO);
		o += k * mix(1.0, 0.30, smoothstep(5.0, 9.0, b.y)) * smoothstep(14.8, 14.1, b.y) * (gi_door.rgb * sh_eval(gi_fetch(gi_int, q, 0), n) + gi_tube.rgb * sh_eval(gi_fetch(gi_int, q, 1), n)
			+ gi_post.rgb * sh_eval(gi_fetch(gi_int, q, 2), n) + gi_sky.rgb * sh_eval(gi_fetch(gi_int, q, 3), n));
	}
	return o;
}
// normal mapping without stored tangents (view space)
vec3 perturb(vec3 N, vec3 P, vec2 uv, vec3 tn) {
	vec3 dp1 = dFdx(P), dp2 = dFdy(P);  vec2 du1 = dFdx(uv), du2 = dFdy(uv);
	vec3 a = cross(dp2, N), b = cross(N, dp1);
	vec3 T = a * du1.x + b * du2.x, B = a * du1.y + b * du2.y;
	float s = sign(dot(cross(dp1, dp2), N)) * inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20));
	return normalize(T * s * tn.x - B * s * tn.y + N * tn.z);
}
vec3 unpack_n(vec4 t, float k) { vec2 xy = (t.xy * 2.0 - 1.0) * k; return vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.02))); }
float hash21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 hash22(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
float ign(vec2 px) { return fract(52.9829189 * fract(dot(px + frame_seed * 5.588238, vec2(0.06711056, 0.00583715)))); }
vec3 saturate_by(vec3 c, float s) { return mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, s); }

const vec2 RAIN_LO = vec2(-18.0, -16.0);  const vec2 RAIN_HI = vec2(8.0, 24.0);
const vec3 RAIN_DIR = vec3(0.085, -0.06, -1.0);          // survey axes
float rain_top(vec2 ground_xy) { return textureLod(rain_height, (ground_xy - RAIN_LO) / (RAIN_HI - RAIN_LO), 0.0).r; }
float rain_open(vec3 b) {       // 1 where the sky can reach this point
	vec2 g = b.xy - RAIN_DIR.xy * (b.z / RAIN_DIR.z);
	float s = 0.0;
	for (int i = 0; i < 4; i++) { vec2 o = vec2(float(i & 1), float(i >> 1)) * 0.10 - 0.05; s += step(rain_top(g + o), b.z + 0.10); }
	return s * 0.25;
}
