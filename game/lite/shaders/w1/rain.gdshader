// written by tools/build_dunia.gd from ../rain.gdshader
shader_type spatial;
#define WORLD 1
// streaks in a box that travels with the camera; none under the roofs
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://lite/shaders/common.gdshaderinc"

uniform sampler2D roof_tex : filter_nearest, repeat_disable;       // height of whatever stands under the sky
uniform vec2 LO = vec2(-18.0, -16.0); uniform vec2 HI = vec2(10.0, 24.0); const vec3 BOX = vec3(24.0, 9.0, 24.0);
varying float lum;
void vertex() {
	vec4 r = INSTANCE_CUSTOM; float sp = 5.3 + 3.95 * r.w; vec3 cam = INV_VIEW_MATRIX[3].xyz; vec3 p; p.y = mod(r.z * BOX.y - scene_time * sp - cam.y, BOX.y) - BOX.y * 0.36 + cam.y;
#if WORLD == 1
	const vec3 SLOPE = vec3(0.06, 1.0, -1.7);      // the train runs into it
#else
	const vec3 SLOPE = vec3(0.085, 1.0, 0.06);
#endif
	// Wind is shared by adjacent drops. A tiny per-drop drift breaks up the curtain.
	float gust = sin(scene_time * 0.76 + r.y * 1.7) * 0.036 + sin(scene_time * 1.82) * 0.012;
	vec3 slope = SLOPE + vec3(gust + (r.x - 0.5) * 0.038, 0.0, (r.z - 0.5) * 0.048);
	vec2 dr = slope.xz * p.y; p.xz = mod(r.xy * BOX.xz + dr - cam.xz, BOX.xz) - BOX.xz * 0.5 + cam.xz;
	vec2 g = vec2(p.x, -p.z); float top = textureLod(roof_tex, (g - LO) / (HI - LO), 0.0).r;
#if WORLD == 2
	bool hid = p.y < top + 0.02 || p.y < -8.5;
#else
	bool hid = p.y < top + 0.02 || p.y < -1.0 || dawn.w > 0.99;
#endif
	 float dist = distance(p, cam); float shutter = mix(0.009, 0.021, r.w * r.w) + r.z * 0.002;
	vec3 tail = p + slope * sp * shutter; vec3 side = normalize(cross(p - tail, p - cam)); float px = dist * 0.0011; float wd = 0.00086 + 0.00104 * r.w; float w = max(wd, px * 0.5);
	vec3 l = p - torch_at; float d = length(l); float beam = smoothstep(0.86, 0.97, dot(l / max(d, 0.01), torch_dir)) / (1.0 + d * d * 0.35) * torch_state.x; lum = clamp(wd / w, 0.0, 1.0) * smoothstep(0.75, 2.7, dist) * (1.0 - smoothstep(8.0, 14.0, dist)) *
#if WORLD == 1
	(0.10 + 1.1 * smoothstep(5.0, 1.6, abs(p.x)) * step(-49.0, p.z) * min(1.0, 6.0 * (lamps_of(p.z > -14.5 ? 1 : p.z > -31.5 ? 2 : 3)[0].r + lamps_of(p.z > -14.5 ? 1 : p.z > -31.5 ? 2 : 3)[1].r) / 24.0) + step(p.z, -57.3) * 1.4 * min(lamps_ext[0].r, 1.0) * smoothstep(0.88, 0.98, normalize(p - vec3(0.0, 1.4, -57.2)).z * -1.0) + 0.9 * beam);
#elif WORLD == 2
	(0.24 + 3.2 * min(lamps_ext[0].r / 40.0 + train.w, 1.0) * smoothstep(0.92, 0.99, dot(normalize(p - lamp_place()), lamp_way())) / (1.0 + 0.004 * dot(p - lamp_place(), p - lamp_place())) + 0.9 * beam);
#else
	(0.22 + 1.7 / (1.0 + 0.02 * dot(p - vec3(-9.42, 4.0, -7.02), p - vec3(-9.42, 4.0, -7.02))) + 0.9 * beam) * (1.0 - dawn.w);
#endif

	lum *= (0.62 + 0.56 * r.w) * smoothstep(top, top + 0.12, p.y);
	vec3 q = mix(p, tail, VERTEX.y + 0.5) + side * VERTEX.x * w * 2.0; if (hid) q = vec3(0.0, -500.0, 0.0); VERTEX = (inverse(MODEL_MATRIX) * vec4(q, 1.0)).xyz;
}
void fragment() { float e = 1.0 - abs(UV.x * 2.0 - 1.0);
	e *= smoothstep(0.0, 0.58, UV.y) * (1.0 - smoothstep(0.84, 1.0, UV.y)); ALBEDO = vec3(0.78, 0.88, 1.0) * lum * e; }
