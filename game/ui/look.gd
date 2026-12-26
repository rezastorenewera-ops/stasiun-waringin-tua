extends RefCounted
## The look of every menu: one theme, built once
const TEXT := Color(0.86, 0.88, 0.89); const DIM := Color(0.86, 0.88, 0.89, 0.55); const AMBER := Color(1.0, 0.80, 0.52)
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
	var rest := box(Color(1, 1, 1, 0.06), 4, Vector4(18, 9, 18, 9), Color(1, 1, 1, 0.10)); var over := box(Color(1, 1, 1, 0.12), 4, Vector4(18, 9, 18, 9), Color(1, 1, 1, 0.22)); var down := box(Color(1.0, 0.80, 0.52, 0.22), 4, Vector4(18, 9, 18, 9), Color(1.0, 0.80, 0.52, 0.55)); var focus := box(Color(1, 1, 1, 0.0), 4, Vector4(18, 9, 18, 9), AMBER); focus.draw_center = false; var off := box(Color(1, 1, 1, 0.02), 4, Vector4(18, 9, 18, 9), Color(1, 1, 1, 0.05))
	for k in ["Button", "OptionButton"]:
		for x in [["normal", rest], ["hover", over], ["pressed", down], ["hover_pressed", down], ["focus", focus], ["disabled", off]]: t.set_stylebox(x[0], k, x[1])
		for x in [["font_color", TEXT], ["font_hover_color", Color.WHITE], ["font_focus_color", Color.WHITE], ["font_pressed_color", AMBER], ["font_hover_pressed_color", AMBER], ["font_disabled_color", Color(1, 1, 1, 0.25)]]: t.set_color(x[0], k, x[1])
	t.set_constant("arrow_margin", "OptionButton", 14)
	var pop := box(Color(0.075, 0.085, 0.095, 1.0), 4, Vector4(6, 6, 6, 6), Color(1, 1, 1, 0.16)); t.set_stylebox("panel", "PopupMenu", pop); t.set_stylebox("hover", "PopupMenu", box(Color(1.0, 0.80, 0.52, 0.18), 3)); t.set_color("font_color", "PopupMenu", TEXT); t.set_color("font_hover_color", "PopupMenu", Color.WHITE); t.set_constant("v_separation", "PopupMenu", 26 if OS.has_feature("mobile") else 14); t.set_constant("item_start_padding", "PopupMenu", 10); t.set_constant("item_end_padding", "PopupMenu", 18)
	var none := ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8)); var on := Image.create(16, 16, false, Image.FORMAT_RGBA8); on.blit_rect(disc(8, AMBER).get_image(), Rect2i(0, 0, 8, 8), Vector2i(4, 4)); t.set_icon("radio_checked", "PopupMenu", ImageTexture.create_from_image(on)); t.set_icon("radio_unchecked", "PopupMenu", none)
	var groove := box(Color(1, 1, 1, 0.14), 3, Vector4(0, 3, 0, 3)); var fill := box(Color(1.0, 0.80, 0.52, 0.85), 3, Vector4(0, 3, 0, 3)); t.set_stylebox("slider", "HSlider", groove); t.set_stylebox("grabber_area", "HSlider", fill); t.set_stylebox("grabber_area_highlight", "HSlider", fill); t.set_icon("grabber", "HSlider", disc(20, Color(0.93, 0.94, 0.94))); t.set_icon("grabber_highlight", "HSlider", disc(24, Color.WHITE)); t.set_icon("grabber_disabled", "HSlider", disc(20, Color(0.4, 0.4, 0.4)))
	var bar := box(Color(1, 1, 1, 0.05), 4, Vector4(4, 0, 4, 0)); t.set_stylebox("scroll", "VScrollBar", bar); for k in ["grabber", "grabber_highlight", "grabber_pressed"]: t.set_stylebox(k, "VScrollBar", box(Color(1, 1, 1, 0.22), 4, Vector4(4, 0, 4, 0)))
	t.set_type_variation("Tab", "Button"); var tr := box(Color.TRANSPARENT, 0, Vector4(24, 12, 24, 12)); var th := box(Color(1, 1, 1, 0.05), 0, Vector4(24, 12, 24, 12)); var tp := box(Color(1, 1, 1, 0.05), 0, Vector4(24, 12, 24, 12)); tp.border_color = AMBER; tp.border_width_bottom = 3; var tf := box(Color(1, 1, 1, 0.10), 0, Vector4(24, 12, 24, 12)); tf.draw_center = true
	for x in [["normal", tr], ["hover", th], ["pressed", tp], ["hover_pressed", tp], ["focus", StyleBoxEmpty.new()]]: t.set_stylebox(x[0], "Tab", x[1])
	t.set_font("font", "Tab", strong); t.set_color("font_color", "Tab", DIM); t.set_color("font_pressed_color", "Tab", Color.WHITE); t.set_color("font_hover_pressed_color", "Tab", Color.WHITE)
	t.set_type_variation("Big", "Button"); var bn := StyleBoxEmpty.new(); bn.set_content_margin_all(9); bn.content_margin_left = 30; bn.content_margin_right = 30; var bf := box(Color(1, 1, 1, 0.07), 4, Vector4(30, 9, 30, 9))
	for x in [["normal", bn], ["hover", bf], ["pressed", bf], ["focus", bf]]: t.set_stylebox(x[0], "Big", x[1])
	t.set_font_size("font_size", "Big", 28); t.set_color("font_color", "Big", Color(0.74, 0.78, 0.80)); t.set_color("font_hover_color", "Big", Color(1, 0.93, 0.80)); t.set_color("font_focus_color", "Big", Color(1, 0.93, 0.80)); t.set_color("font_pressed_color", "Big", AMBER)
	made = t; return t
