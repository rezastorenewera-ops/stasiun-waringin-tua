shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, ambient_light_disabled;
#include "res://shaders/common.gdshaderinc"
uniform float streak_time = 0.0167; uniform float gain = 1.0; uniform mat4 cam_fix = mat4(1.0); uniform mat4 cam_was = mat4(1.0);
varying float a_; varying vec3 wp;
void vertex() {      // water gathers on the roof edge, lets go, falls under gravity
	float per = 0.55 + 1.9 * INSTANCE_CUSTOM.x; float t = mod(scene_time + INSTANCE_CUSTOM.y * per, per); vec3 c = MODEL_MATRIX[3].xyz; float y = c.y - 4.905 * t * t; float tb = max(t - streak_time, 0.0); float yb = max(c.y - 4.905 * tb * tb, y + 0.004);
	vec3 cam = INV_VIEW_MATRIX[3].xyz; vec3 s = normalize(cross(vec3(0.0, 1.0, 0.0), c - cam)); float dist = distance(c, cam); float w = max(0.0012, dist * 0.0004); a_ = clamp(0.0012 / w, 0.0, 1.0) * smoothstep(1.0, 3.0, dist);
	wp = mix((cam_fix * vec4(c.x, y, c.z, 1.0)).xyz, (cam_was * vec4(c.x, yb, c.z, 1.0)).xyz, VERTEX.y + 0.5) + s * VERTEX.x * 2.0 * w; if (y < 0.0) wp = vec3(0.0, -500.0, 0.0); VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}
void fragment() { if (CAMERA_POSITION_WORLD.y < 0.0) discard; ALBEDO = vec3(1.0); ALPHA = a_ * (1.0 - pow(abs(UV.x * 2.0 - 1.0), 2.0)) * 0.34; EMISSION = gi_sky.rgb * 0.3; }
void light() { float c = clamp(-dot(VIEW, LIGHT) * 0.5 + 0.5, 0.0, 1.0); DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (0.10 + 0.9 * pow(c, 6.0)) * gain; }
