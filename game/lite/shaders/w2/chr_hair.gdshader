// written by tools/build_dunia.gd from ../chr_hair.gdshader
shader_type spatial;
#define WORLD 2
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
#define TEXTURED
#define HAIR
#define SOFT 0.8
#include "res://lite/shaders/character.gdshaderinc"
