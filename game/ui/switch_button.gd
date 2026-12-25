extends Button
## An on/off switch that says what it is
func _init() -> void: toggle_mode = true; custom_minimum_size = Vector2(150, 44); toggled.connect(func(_o: bool) -> void: queue_redraw()); flat = true; var e := StyleBoxEmpty.new(); for k in ["normal", "hover", "pressed", "hover_pressed"]: add_theme_stylebox_override(k, e)
func _draw() -> void:
	var on := button_pressed; var r := Rect2(size.x - 58, size.y * 0.5 - 14, 54, 28); var s := StyleBoxFlat.new(); s.set_corner_radius_all(14); s.anti_aliasing = true; s.bg_color = Color(1.0, 0.80, 0.52, 0.90) if on else Color(1, 1, 1, 0.13); draw_style_box(s, r)
	draw_circle(Vector2(r.end.x - 14 if on else r.position.x + 14, r.get_center().y), 10.0, Color(0.10, 0.09, 0.08) if on else Color(0.80, 0.82, 0.83), true, -1.0, true)
	var f := get_theme_default_font(); var t := "Nyala" if on else "Mati"; var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x; draw_string(f, Vector2(r.position.x - 14 - w, size.y * 0.5 + 7), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.86, 0.88, 0.89, 0.9 if on else 0.55))
