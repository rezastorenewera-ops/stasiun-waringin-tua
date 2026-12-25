shader_type spatial;
// the dark the body leaves on the ground between the feet
render_mode unshaded, fog_disabled, blend_mul, depth_draw_never, shadows_disabled;
uniform float k = 0.62; instance uniform vec4 feet = vec4(-0.08, 0.0, 0.08, 0.0);
varying vec2 lp;
void vertex() { lp = VERTEX.xz; }
void fragment() { float a = 0.75 * exp(-dot((lp - feet.xy) * vec2(9.0, 5.2), (lp - feet.xy) * vec2(9.0, 5.2))), b = 0.75 * exp(-dot((lp - feet.zw) * vec2(9.0, 5.2), (lp - feet.zw) * vec2(9.0, 5.2))); float c = 0.55 * exp(-dot(lp, lp) * 9.0); ALBEDO = vec3(1.0 - k * (1.0 - (1.0 - a) * (1.0 - b) * (1.0 - c))); }
