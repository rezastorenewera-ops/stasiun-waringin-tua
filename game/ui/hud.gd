extends CanvasLayer
## Opening title, hints, pause menu, settings window and frame counter. Everything is built here, so it scales with the window.
signal began; signal resumed; signal changed(what: String); signal quit_asked; signal restart_wanted
const Settings = preload("res://core/settings.gd"); const Look = preload("res://ui/look.gd"); const SettingsWindow = preload("res://ui/settings_window.gd"); const Touch = preload("res://ui/touch.gd")
var body: Font = load("res://ui/fonts/Inter-Regular.otf"); var strong: Font = load("res://ui/fonts/Inter-Medium.otf"); var thin: Font = load("res://ui/fonts/InterDisplay-Light.otf")
var black := ColorRect.new(); var title := VBoxContainer.new(); var hint := Label.new(); var fps := Label.new(); var menu := ColorRect.new(); var dot := ColorRect.new(); var settings := SettingsWindow.new(); var touch := Touch.new(); var buttons := {}
var page := Control.new(); var hint_t := 0.0; var times := PackedFloat32Array(); var fps_in := 0.0; var fade := 1.0; var fade_to := 1.0; var fade_rate := 1.0
func text(s: String, size: int, f: Font, a := 1.0) -> Label: var l := Label.new(); l.text = s; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", Color(0.90, 0.92, 0.93, a)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return l
func full(c: Control) -> void: c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
func gap(h: float) -> Control: var c := Control.new(); c.custom_minimum_size.y = h; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
func button(where: String, s: String, f: Callable) -> Button: var b := Button.new(); b.text = s; b.theme_type_variation = "Big"; b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; b.custom_minimum_size.x = 300; b.pressed.connect(f); buttons[where + "/" + s] = b; return b
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; page.mouse_filter = Control.MOUSE_FILTER_IGNORE; page.theme = Look.theme(); add_child(page)
	dot.color = Color(1, 1, 1, 0.0); dot.size = Vector2(4, 4); dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE); dot.mouse_filter = Control.MOUSE_FILTER_IGNORE; page.add_child(dot)
	hint = text("", 24, body); hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); hint.offset_top = -150 if Settings.touch else -120; hint.offset_bottom = -100 if Settings.touch else -70; hint.modulate.a = 0.0; hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8)); hint.add_theme_constant_override("shadow_outline_size", 8); page.add_child(hint); page.add_child(touch)
	full(black); black.color = Color(0, 0, 0, 1); page.add_child(black)
	full(title); title.alignment = BoxContainer.ALIGNMENT_CENTER; title.add_theme_constant_override("separation", 6); title.add_child(text("STASIUN  WARINGIN  TUA", 64, thin)); title.add_child(text("Kereta terakhir belum pernah diberangkatkan.", 24, body, 0.62)); title.add_child(gap(24 if Settings.touch else 56))
	title.add_child(button("judul", "Mulai", func() -> void: began.emit())); title.add_child(button("judul", "Pengaturan", settings.open)); title.add_child(button("judul", "Keluar", func() -> void: quit_asked.emit())); title.add_child(gap(12 if Settings.touch else 40)); title.add_child(text("Pakai headphone di ruangan gelap.", 18, body, 0.5)); title.add_child(text(Settings.note, 18, body, 0.42)); page.add_child(title)
	full(menu); menu.color = Color(0.0, 0.004, 0.008, 0.72); menu.mouse_filter = Control.MOUSE_FILTER_STOP; menu.visible = false; var v := VBoxContainer.new(); full(v); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 6); menu.add_child(v)
	v.add_child(text("Jeda", 44, thin)); v.add_child(gap(26)); v.add_child(button("jeda", "Lanjutkan", func() -> void: resumed.emit())); v.add_child(button("jeda", "Pengaturan", settings.open)); v.add_child(button("jeda", "Keluar", func() -> void: quit_asked.emit())); page.add_child(menu)
	page.add_child(settings); settings.changed.connect(func(w: String) -> void: changed.emit(w)); settings.restart_wanted.connect(func() -> void: restart_wanted.emit()); settings.closed.connect(func() -> void: buttons[("jeda" if menu.visible else "judul") + "/Pengaturan"].grab_focus())
	fps = text("", 18, strong); fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; fps.position = Vector2(20, 16); fps.mouse_filter = Control.MOUSE_FILTER_IGNORE; fps.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9)); fps.add_theme_constant_override("shadow_outline_size", 6); page.add_child(fps); get_viewport().size_changed.connect(fit); fit(); buttons["judul/Mulai"].grab_focus()
func fit() -> void: 
	var v := get_viewport().get_visible_rect().size; scale = Vector2.ONE * maxf(minf(v.y / (720.0 if Settings.touch else 1080.0), v.x / 1280.0), 0.5); page.size = v / scale
	if not Settings.touch: return
	var full_ := DisplayServer.window_get_size(); var safe := DisplayServer.get_display_safe_area() if OS.has_feature("mobile") else Rect2i(Vector2i.ZERO, full_); var l := maxf(safe.position.x, 0.0); var r := maxf(full_.x - safe.end.x, 0.0)
	if l + r > full_.x * 0.25: l = 0.0; r = 0.0
	touch.margin = Vector2(maxf(l * v.x / maxf(full_.x, 1.0) / scale.x + 8.0, 24.0), maxf(r * v.x / maxf(full_.x, 1.0) / scale.x + 8.0, 24.0)); fps.position = Vector2(touch.margin.x, 12); touch.queue_redraw()
func start() -> void: touch.visible = Settings.touch; title.visible = false; settings.visible = false; veil(0.0, 2.6)
func pause(on: bool) -> void:
	menu.visible = on; hint.visible = not on; touch.visible = Settings.touch and not on; touch.calm()
	if on: buttons["jeda/Lanjutkan"].grab_focus()
	else:
		settings.visible = false; var f := get_viewport().gui_get_focus_owner(); if f: f.release_focus()
func say(s: String, seconds := 5.0) -> void: hint.text = s; hint_t = seconds
func veil(to: float, seconds: float) -> void: fade_to = to; fade_rate = 1.0 / maxf(seconds, 0.01)
func tick(dt: float, aiming: float) -> void:
	fade = move_toward(fade, fade_to, dt * fade_rate); black.color.a = fade * fade * (3.0 - 2.0 * fade); hint_t -= dt; hint.modulate.a = move_toward(hint.modulate.a, 0.85 if hint_t > 0.0 else 0.0, dt * 1.6); dot.color.a = move_toward(dot.color.a, 0.38 * aiming, dt * 2.0)
func count(dt: float) -> void:      # real time between two pictures, before the game shortens long ones
	fps.visible = Settings.show_fps; times.append(dt)
	if times.size() > 240: times.remove_at(0)
	fps_in -= dt
	if fps_in <= 0.0 and times.size() > 4:
		fps_in = 0.5; var s := 0.0; for x in times: s += x
		var t := times.duplicate(); t.sort(); var slow := t[maxi(int(t.size() * 0.99) - 1, 0)]; var r := Settings.drawn(get_window()); var w := get_window().size
		fps.text = "%s FPS   (terendah %s)   %s   3D %d × %d, layar %d × %d\n%s   %s" % [num(times.size() / s), num(1.0 / maxf(slow, 0.0001)), Settings.mode_name(), r.x, r.y, w.x, w.y, RenderingServer.get_video_adapter_name(), "OpenGL" if Settings.lite() else "Vulkan"]
func num(x: float) -> String: return str(roundi(x)) if x >= 10.0 else "%.1f" % x
