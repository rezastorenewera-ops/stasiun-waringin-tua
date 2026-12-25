shader_type spatial;
// clothes, for the shadow maps only: the same folds, no surface
render_mode cull_disabled, unshaded;
#define CLOTH
#define SHADOW_ONLY
#include "res://shaders/character.gdshaderinc"
