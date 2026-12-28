shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, ambient_light_disabled;
#include "res://shaders/common.gdshaderinc"
uniform float streak_time = 0.0167;      // seconds of travel drawn per rendered frame (director shortens it while capturing sub-frames)
uniform float gain = 1.0;
uniform mat4 cam_fix = mat4(1.0); uniform mat4 cam_was = mat4(1.0);      // capture only: undo the anti-aliasing jitter at the head of the streak, and carry the tail along with the camera's own motion
varying float alpha; varying vec3 wp;
uniform vec2 span = vec2(-9.0, 17.0);      // how far along the platform this curtain of rain reaches
#define LO vec3(-15.0, span.x, -1.1)
#define HI vec3(7.5, span.y, 7.4)
void vertex() {
	vec4 r = INSTANCE_CUSTOM; float speed = 6.6 + 2.6 * r.w; float H = HI.z - LO.z; float ph = fract(r.z + scene_time * speed / H); float cyc = floor(r.z + scene_time * speed / H);
	vec2 g = LO.xy + fract(r.xy + hash22(vec2(cyc * 0.713 + r.w * 91.0, r.x * 53.0))) * (HI.xy - LO.xy); float z = HI.z - ph * H;
	vec3 d = vec3(RAIN_DIR.xy * (0.85 + 0.3 * r.w), RAIN_DIR.z); vec3 b = vec3(g + d.xy * (z / d.z), z); vec2 g0 = b.xy - RAIN_DIR.xy * (b.z / RAIN_DIR.z);
	bool hid = z < rain_top(g0) + 0.02 || rain_top(g0) < -2.5 || (abs(g0.x) < 3.3 && g0.y > -15.0 && r.w > 0.34);      // only a few drops find the holes in the roof
	vec3 c = vec3(b.x, b.z, -b.y); vec3 cam = INV_VIEW_MATRIX[3].xyz; float dist = distance(c, cam); vec3 tail = (cam_was * vec4(c - vec3(d.x, d.z, -d.y) / abs(d.z) * speed * streak_time * mix(0.61, 1.16, r.w), 1.0)).xyz; c = (cam_fix * vec4(c, 1.0)).xyz; vec3 side = normalize(cross(c - tail, c - cam));
	float px = dist * 0.00068; float wd = 0.0009 + 0.0009 * r.w; float w = max(wd, px * 0.55); alpha = clamp(wd / w, 0.0, 1.0) * smoothstep(0.9, 3.2, dist) * smoothstep(26.0, 14.0, dist);
	wp = mix(c, tail, VERTEX.y + 0.5) + side * VERTEX.x * w * 2.0; if (hid) wp = vec3(0.0, -500.0, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() { if (CAMERA_POSITION_WORLD.y < 0.0 && wp.y < 0.0) discard; float e = 1.0 - pow(abs(UV.x * 2.0 - 1.0), 2.0); ALBEDO = vec3(1.0); ALPHA = alpha * e * smoothstep(0.0,0.58,UV.y) * (1.0 - smoothstep(0.85,1.0,UV.y)) * 0.48; EMISSION = gi_sky.rgb * 0.35 * gain; }
void light() { float c = clamp(-dot(VIEW, LIGHT) * 0.5 + 0.5, 0.0, 1.0); DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (0.035 + 0.55 * pow(c, 7.0)) * gain; }
