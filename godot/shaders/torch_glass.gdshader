shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
global uniform vec4 torch_state;     // x = on
uniform float energy = 40.0; uniform vec3 off_colour = vec3(0.02);
void fragment() { float f = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0); ALBEDO = mix(off_colour, vec3(1.0, 0.95, 0.86) * energy * (0.25 + 0.75 * pow(f, 3.0)), torch_state.x); }
