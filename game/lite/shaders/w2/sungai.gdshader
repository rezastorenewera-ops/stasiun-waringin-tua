// written by tools/build_dunia.gd from ../sungai.gdshader
shader_type spatial;
#define WORLD 2
// Kali Lawang in flood, seen from the bridge: brown water running across under it, foam round the pier, the lantern and the lightning lying on it
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://lite/shaders/common.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = wpos.xz; float t = scene_time; vec3 a = texture(noise_tex, g * vec2(0.035, 0.09) - vec2(t * 0.085, 0.0)).rgb, b = texture(noise_tex, g * vec2(0.13, 0.31) - vec2(t * 0.30, t * 0.02)).rgb, c = texture(noise_tex, g * vec2(0.5, 0.9) - vec2(t * 0.9, 0.0)).rgb;
	vec3 n = normalize(vec3((a.r - 0.5) * 0.7 + (b.r - 0.5) * 0.6 + (c.r - 0.5) * 0.35, 1.0, (a.g - 0.5) * 0.9 + (b.g - 0.5) * 0.7 + (c.g - 0.5) * 0.35)); vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	float foam = smoothstep(0.60, 0.78, b.b * 0.6 + a.b * 0.5) * (0.35 + 0.65 * c.b); float pier = smoothstep(3.6, 2.3, length((wpos.xz - vec2(1.5, -43.0)) * vec2(0.55, 1.0))); foam = max(foam, pier * (0.4 + 0.6 * c.r));
	vec3 sky = lamps_ext[3].rgb; float fr = 0.04 + 0.96 * pow(1.0 - max(dot(n, v), 0.0), 5.0); vec3 col = vec3(0.034, 0.028, 0.020) * sky * 1.6 + vec3(0.30, 0.29, 0.26) * foam * sky * 0.9 + sky * fr * 0.55;
	vec3 lamp = vec3(-1.02, 1.32, -56.4); vec3 l = lamp - wpos; float r2 = dot(l, l); l = normalize(l); col += lamps_ext[2].rgb * glint(n, v, l, 0.30, 0.04) * 0.55 / (1.0 + r2 * 0.02);
	vec3 tl = torch_at - wpos; float tr = length(tl); tl /= tr; col += torch_beam.rgb * smoothstep(0.93, 0.985, -dot(tl, torch_dir)) * (vec3(0.034, 0.028, 0.020) + foam * 0.22) * max(dot(n, tl), 0.0) / (2.0 + tr * tr) * 0.9;
	ALBEDO = finish(air(col, wpos, CAMERA_POSITION_WORLD), SCREEN_UV);
}
