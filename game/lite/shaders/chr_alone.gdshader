shader_type spatial;
// the Caller: the crowd's cloth and skin, but only one of him, and dripping wet
render_mode unshaded, fog_disabled, shadows_disabled;
#define TEXTURED
#define CROWD
#define ALONE
#include "res://lite/shaders/character.gdshaderinc"
