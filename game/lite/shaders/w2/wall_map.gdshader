// written by tools/build_dunia.gd from ../wall_map.gdshader
shader_type spatial;
#define WORLD 2
render_mode unshaded, fog_disabled, shadows_disabled;
#define WALL
#define LMAP
#include "res://lite/shaders/world.gdshaderinc"
