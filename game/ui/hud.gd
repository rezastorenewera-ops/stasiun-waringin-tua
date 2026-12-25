extends CanvasLayer
## Opening title, hints, pause menu and frame counter. Everything is built here, so it scales with the window.
signal began; signal resumed; signal quality_changed; signal quit_asked
const Settings = preload("res://core/settings.gd")
var body: Font = load("res://ui/fonts/Inter-Regular.otf"); var strong: Font = load("res://ui/fonts/Inter-Medium.otf"); var thin: Font = load("res://ui/fonts/InterDisplay-Light.otf")
var black := ColorRect.new(); var title := VBoxContainer.new(); var hint := Label.new(); var fps := Label.new(); var menu := ColorRect.new(); var dot := ColorRect.new(); var picks: Array[Button] = []; var note := Label.new()
var page := Control.new(); var hint_t := 0.0; var times := PackedFloat32Array(); var fps_in := 0.0; var fade := 1.0; var fade_to := 1.0; var fade_rate := 1.0
func text(s: String, size: int, f: Font, a := 1.0) -> Label: var l := Label.new(); l.text = s; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", Color(0.90, 0.92, 0.93, a)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return l
func full(c: Control) -> void: c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
func button(s: String, f: Callable) -> Button:
	var b := Button.new(); b.text = s; b.flat = true; b.add_theme_font_override("font", body); b.add_theme_font_size_override("font_size", 26); b.add_theme_color_override("font_color", Color(0.72, 0.76, 0.78)); b.add_theme_color_override("font_hover_color", Color(1, 0.93, 0.80)); b.add_theme_color_override("font_focus_color", Color(1, 0.93, 0.80)); b.add_theme_color_override("font_pressed_color", Color(1, 0.86, 0.62))
	var fo := StyleBoxFlat.new(); fo.bg_color = Color(1, 1, 1, 0.05); fo.set_content_margin_all(8); fo.content_margin_left = 22; fo.content_margin_right = 22; var no := StyleBoxEmpty.new(); no.set_content_margin_all(8); no.content_margin_left = 22; no.content_margin_right = 22; b.add_theme_stylebox_override("focus", fo); b.add_theme_stylebox_override("normal", no); b.add_theme_stylebox_override("hover", no); b.add_theme_stylebox_override("pressed", no); b.pressed.connect(f); return b
func slider(s: String, lo: float, hi: float, v: float, f: Callable) -> HBoxContainer:
	var r := HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_theme_constant_override("separation", 20); var l := text(s, 20, body, 0.75); l.custom_minimum_size.x = 170; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; var h := HSlider.new(); h.min_value = lo; h.max_value = hi; h.step = 0.05; h.value = v; h.custom_minimum_size = Vector2(260, 34); h.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.value_changed.connect(f); r.add_child(l); r.add_child(h); return r
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; page.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(page)
	dot.color = Color(1, 1, 1, 0.0); dot.size = Vector2(4, 4); dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE); dot.mouse_filter = Control.MOUSE_FILTER_IGNORE; page.add_child(dot)
	hint = text("", 24, body); hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); hint.offset_top = -120; hint.offset_bottom = -70; hint.modulate.a = 0.0; hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8)); hint.add_theme_constant_override("shadow_outline_size", 8); page.add_child(hint)
	full(black); black.color = Color(0, 0, 0, 1); page.add_child(black)
	full(title); title.alignment = BoxContainer.ALIGNMENT_CENTER; title.add_theme_constant_override("separation", 14); title.add_child(text("STASIUN  WARINGIN  TUA", 64, thin)); title.add_child(text("Kereta terakhir belum pernah diberangkatkan.", 24, body, 0.62)); var sp := Control.new(); sp.custom_minimum_size.y = 70; title.add_child(sp); title.add_child(text("Enter atau klik untuk mulai", 22, strong, 0.85)); title.add_child(text("Pakai headphone.  W A S D jalan  ·  mouse melihat  ·  F senter  ·  Shift lebih cepat  ·  Esc menu", 18, body, 0.5)); page.add_child(title)
	full(menu); menu.color = Color(0.0, 0.004, 0.008, 0.80); menu.mouse_filter = Control.MOUSE_FILTER_STOP; menu.visible = false; var v := VBoxContainer.new(); full(v); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 10); menu.add_child(v)
	v.add_child(text("Jeda", 44, thin)); var s1 := Control.new(); s1.custom_minimum_size.y = 18; v.add_child(s1); var c := button("Lanjutkan", func() -> void: resumed.emit()); c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(c); var s2 := Control.new(); s2.custom_minimum_size.y = 14; v.add_child(s2); v.add_child(text("Kualitas gambar", 20, body, 0.55))
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 8); v.add_child(row)
	for i in 3: var b := button(Settings.NAMES[i], func() -> void: Settings.quality = i; mark(); quality_changed.emit()); row.add_child(b); picks.append(b)
	note = text("", 18, body, 0.5); v.add_child(note); var s3 := Control.new(); s3.custom_minimum_size.y = 14; v.add_child(s3); v.add_child(slider("Kecepatan mouse", 0.2, 3.0, Settings.mouse, func(x: float) -> void: Settings.mouse = x)); v.add_child(slider("Volume", 0.0, 1.0, Settings.volume, func(x: float) -> void: Settings.volume = x; AudioServer.set_bus_volume_db(0, linear_to_db(maxf(x, 0.0001)))))
	var w := button("Layar penuh / jendela", func() -> void: Settings.window = not Settings.window; quality_changed.emit()); w.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(w); var q := button("Keluar", func() -> void: quit_asked.emit()); q.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(q); page.add_child(menu)
	fps = text("", 18, strong); fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; fps.position = Vector2(20, 16); fps.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9)); fps.add_theme_constant_override("shadow_outline_size", 6); page.add_child(fps); mark(); get_viewport().size_changed.connect(fit); fit()
func fit() -> void: scale = Vector2.ONE * maxf(get_viewport().get_visible_rect().size.y / 1080.0, 0.5); page.size = get_viewport().get_visible_rect().size / scale
func mark() -> void: for i in picks.size(): picks[i].add_theme_color_override("font_color", Color(1, 0.86, 0.62) if i == Settings.quality else Color(0.55, 0.59, 0.61))
func pause(on: bool) -> void: menu.visible = on; hint.visible = not on; if on: (menu.get_child(0).get_child(2) as Button).grab_focus()
func say(s: String, seconds := 5.0) -> void: hint.text = s; hint_t = seconds
func veil(to: float, seconds: float) -> void: fade_to = to; fade_rate = 1.0 / maxf(seconds, 0.01)
func tick(dt: float, aiming: float) -> void:
	fade = move_toward(fade, fade_to, dt * fade_rate); black.color.a = fade * fade * (3.0 - 2.0 * fade); hint_t -= dt; hint.modulate.a = move_toward(hint.modulate.a, 0.85 if hint_t > 0.0 else 0.0, dt * 1.6); dot.color.a = move_toward(dot.color.a, 0.38 * aiming, dt * 2.0); note.text = Settings.HINT[Settings.quality]
func count(dt: float) -> void:      # real time between two pictures, before the game shortens long ones
	fps.visible = Settings.show_fps; times.append(dt)
	if times.size() > 240: times.remove_at(0)
	fps_in -= dt
	if fps_in <= 0.0 and times.size() > 4:
		fps_in = 0.5; var s := 0.0; for x in times: s += x
		var t := times.duplicate(); t.sort(); var slow := t[maxi(int(t.size() * 0.99) - 1, 0)]; var r := get_viewport().get_visible_rect().size; fps.text = "%s FPS   (terendah %s)   %s   %dx%d\n%s" % [num(times.size() / s), num(1.0 / maxf(slow, 0.0001)), Settings.NAMES[Settings.quality], int(r.x), int(r.y), RenderingServer.get_video_adapter_name()]
func num(x: float) -> String: return str(roundi(x)) if x >= 10.0 else "%.1f" % x
