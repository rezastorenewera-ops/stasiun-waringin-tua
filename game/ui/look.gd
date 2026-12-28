extends RefCounted
## The look of every menu: one theme, built once
const TEXT := Color("f4f2eb")
const DIM := Color(0.96,0.95,0.93,0.74)
const AMBER := Color("ebdaca")
const DISPLAY := preload("res://ui/fonts/Spectral-Regular.ttf")
const BODY := preload("res://ui/fonts/Inter-Regular.otf")
static var TRACKED: FontVariation = spaced()

static func spaced() -> FontVariation:
	var font := FontVariation.new()
	font.base_font = preload("res://ui/fonts/Inter-Medium.otf")
	font.spacing_glyph = 5
	return font

static var made: Theme
static func box(c: Color, radius := 4, pad := Vector4(14, 8, 14, 8), line := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(radius); s.content_margin_left = pad.x; s.content_margin_top = pad.y; s.content_margin_right = pad.z; s.content_margin_bottom = pad.w
	if line.a > 0.0: s.border_color = line; s.set_border_width_all(1)
	return s
static func disc(size: int, c: Color) -> Texture2D:
	var im := Image.create(size, size, false, Image.FORMAT_RGBA8); var r := size * 0.5
	for y in size: for x in size: im.set_pixel(x, y, Color(c.r, c.g, c.b, clampf(r - Vector2(x + 0.5 - r, y + 0.5 - r).length(), 0.0, 1.0)))
	return ImageTexture.create_from_image(im)
static func theme() -> Theme:
	if made: return made
	var t := Theme.new(); t.default_font = load("res://ui/fonts/Inter-Regular.otf"); t.default_font_size = 22; var strong: Font = load("res://ui/fonts/Inter-Medium.otf")
	var pad := Vector4(15,9,15,9)
	var rest := box(Color.TRANSPARENT,0,pad)
	var over := box(Color(1,1,1,0.065),0,pad)
	var down := box(Color(1,1,1,0.14),0,pad)
	var focus := box(Color.TRANSPARENT,0,pad)
	focus.border_width_bottom = 2
	focus.border_color = TEXT
	var off := box(Color.TRANSPARENT,0,pad)
	for k in ["Button", "OptionButton"]:
		for x in [["normal", rest], ["hover", over], ["pressed", down], ["hover_pressed", down], ["focus", focus], ["disabled", off]]: t.set_stylebox(x[0], k, x[1])
		for x in [["font_color", TEXT], ["font_hover_color", Color.WHITE], ["font_focus_color", Color.WHITE], ["font_pressed_color", AMBER], ["font_hover_pressed_color", AMBER], ["font_disabled_color", Color(1, 1, 1, 0.25)]]: t.set_color(x[0], k, x[1])
	t.set_constant("arrow_margin", "OptionButton", 14)
	var pop := box(Color(0.065,0.065,0.065,0.96), 4, Vector4(6, 6, 6, 6), Color(1, 1, 1, 0.16)); t.set_stylebox("panel", "PopupMenu", pop); t.set_stylebox("hover", "PopupMenu", box(Color(1,1,1,0.15), 3)); t.set_color("font_color", "PopupMenu", TEXT); t.set_color("font_hover_color", "PopupMenu", Color.WHITE); t.set_constant("v_separation", "PopupMenu", 26 if OS.has_feature("mobile") else 14); t.set_constant("item_start_padding", "PopupMenu", 10); t.set_constant("item_end_padding", "PopupMenu", 18)
	var none := ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8)); var on := Image.create(16, 16, false, Image.FORMAT_RGBA8); on.blit_rect(disc(8, AMBER).get_image(), Rect2i(0, 0, 8, 8), Vector2i(4, 4)); t.set_icon("radio_checked", "PopupMenu", ImageTexture.create_from_image(on)); t.set_icon("radio_unchecked", "PopupMenu", none)
	var groove := box(Color(1, 1, 1, 0.29), 2, Vector4(0, 2, 0, 2)); var fill := box(TEXT, 2, Vector4(0, 2, 0, 2)); t.set_stylebox("slider", "HSlider", groove); t.set_stylebox("grabber_area", "HSlider", fill); t.set_stylebox("grabber_area_highlight", "HSlider", fill); t.set_icon("grabber", "HSlider", disc(15, TEXT)); t.set_icon("grabber_highlight", "HSlider", disc(19, Color.WHITE)); t.set_icon("grabber_disabled", "HSlider", disc(20, Color(0.4, 0.4, 0.4)))
	var bar := box(Color(1, 1, 1, 0.05), 4, Vector4(4, 0, 4, 0)); t.set_stylebox("scroll", "VScrollBar", bar); for k in ["grabber", "grabber_highlight", "grabber_pressed"]: t.set_stylebox(k, "VScrollBar", box(Color(1, 1, 1, 0.22), 4, Vector4(4, 0, 4, 0)))
	t.set_type_variation("Tab","Button")
	for pair in [["normal",rest],["hover",over],["pressed",focus],["hover_pressed",focus],["focus",focus]]:
		t.set_stylebox(pair[0],"Tab",pair[1])
	t.set_font("font","Tab",strong)
	t.set_color("font_color","Tab",DIM)
	t.set_color("font_pressed_color","Tab",TEXT)
	t.set_color("font_hover_pressed_color","Tab",TEXT)
	t.set_type_variation("Big","Button")
	for state in ["normal","hover","pressed","focus"]:
		t.set_stylebox(state,"Big",StyleBoxEmpty.new())
	t.set_font("font","Big",BODY)
	t.set_font_size("font_size","Big",30)
	t.set_color("font_color","Big",DIM)
	for state in ["hover","focus","pressed"]:
		t.set_color("font_" + state + "_color","Big",TEXT)
	made = t
	return t
