// written by tools/build_dunia.gd from ../chr_face.gdshader
shader_type spatial;
#define WORLD 1
render_mode unshaded, fog_disabled, shadows_disabled;
#define TEXTURED
#define CLOTH_MAPS
#define SOFT 0.72      // light travels through skin
#include "res://lite/shaders/character.gdshaderinc"
