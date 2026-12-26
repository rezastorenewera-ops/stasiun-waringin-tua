// written by tools/build_dunia.gd from ../floor.gdshader
shader_type spatial;
#define WORLD 2
render_mode unshaded, fog_disabled, shadows_disabled;
#define FLOOR
#define LMAP
#include "res://lite/shaders/world.gdshaderinc"
