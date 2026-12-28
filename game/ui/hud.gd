extends CanvasLayer
## Opening title, hints, pause menu, settings window and frame counter. Everything is built here, so it scales with the window.
signal map_asked
var pause_view := preload("res://ui/pause_screen.gd").new()
var speaker: Label
var narration: Label
var captions := VBoxContainer.new()
var cinematic := false
var prompt_before_pause := false
signal resume_asked; signal closed; signal home_asked; signal began; signal resumed; signal changed(what: String); signal quit_asked; signal restart_wanted
const Settings = preload("res://core/settings.gd"); const Look = preload("res://ui/look.gd"); const SettingsWindow = preload("res://ui/settings_window.gd"); const Touch = preload("res://ui/touch.gd")
var body: Font = load("res://ui/fonts/Inter-Regular.otf"); var strong: Font = load("res://ui/fonts/Inter-Medium.otf"); var thin: Font = load("res://ui/fonts/InterDisplay-Light.otf")
var black := ColorRect.new(); var title := VBoxContainer.new(); var hint: Label; var fps: Label; var menu := ColorRect.new(); var dot := ColorRect.new(); var settings := SettingsWindow.new(); var touch := Touch.new(); var buttons := {}
var page := Control.new(); var hint_t := 0.0; var hint_key := ""; var times := PackedFloat32Array(); var fps_in := 0.0; var fade := 1.0; var fade_to := 1.0; var fade_rate := 1.0
func text(s: String, size: int, f: Font, a := 1.0) -> Label: var l := Label.new(); l.text = s; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", Color(0.90, 0.92, 0.93, a)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return l
func full(c: Control) -> void: c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
func gap(h: float) -> Control: var c := Control.new(); c.custom_minimum_size.y = h; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
func button(where: String, s: String, f: Callable) -> Button: var b := Button.new(); b.text = s; b.theme_type_variation = "Big"; b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; b.custom_minimum_size.x = 300; b.pressed.connect(f); buttons[where + "/" + s] = b; return b
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; page.mouse_filter = Control.MOUSE_FILTER_IGNORE; page.theme = Look.theme(); add_child(page)
	dot.color = Color(1, 1, 1, 0.0); dot.size = Vector2(4, 4); dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE); dot.mouse_filter = Control.MOUSE_FILTER_IGNORE; page.add_child(dot)
	hint = text("", 24, body); hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); hint.offset_top = -150 if Settings.touch else -120; hint.offset_bottom = -100 if Settings.touch else -70; hint.modulate.a = 0.0; hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8)); hint.add_theme_constant_override("shadow_outline_size", 8); page.add_child(hint); page.add_child(touch)
	full(black); black.color = Color(0, 0, 0, 1); page.add_child(black)
	full(title); title.alignment = BoxContainer.ALIGNMENT_CENTER; title.add_theme_constant_override("separation", 6); title.add_child(text("STASIUN  WARINGIN  TUA", 64, thin)); title.add_child(text("Kereta terakhirnya belum pernah berangkat.", 24, body, 0.62)); title.add_child(gap(24 if Settings.touch else 56))
	if resumable: title.add_child(button("judul", "Lanjutkan", func() -> void: resume_asked.emit()))
	title.add_child(button("judul", "Main baru" if resumable else "Mulai", func() -> void: began.emit())); if finished_once: title.add_child(button("judul", "Pilih bab", func() -> void: choose(true)))
	title.add_child(button("judul", "Pengaturan", settings.open)); title.add_child(button("judul", "Keluar", func() -> void: quit_asked.emit())); title.add_child(gap(12 if Settings.touch else 40)); title.add_child(text("Paling seru pakai headphone di ruangan gelap.", 18, body, 0.5)); title.add_child(text(Settings.note, 18, body, 0.42)); page.add_child(title)
	full(chooser); chooser.alignment = BoxContainer.ALIGNMENT_CENTER; chooser.add_theme_constant_override("separation", 6); chooser.visible = false; chooser.add_child(text("Pilih bab", 44, thin)); chooser.add_child(gap(26))
	for i in 3: chooser.add_child(button("bab", ["Kereta Terakhir", "Penumpang ke-63", "Kali Lawang"][i], func() -> void: choose(false); chapter_asked.emit(i + 1)))
	chooser.add_child(gap(14)); chooser.add_child(button("bab", "Kembali", func() -> void: choose(false))); page.add_child(chooser)
	story_page()
	full(menu)
	menu.color = Color(0.013,0.037,0.043,0.93)
	menu.mouse_filter = Control.MOUSE_FILTER_STOP
	menu.visible = false
	page.add_child(menu)
	menu.add_child(pause_view)
	pause_view.close_map.connect(func() -> void: map_asked.emit())
	pause_view.add_option(button("jeda","Lanjutkan",func() -> void: resumed.emit()))
	pause_view.add_option(button("jeda","Peta",func() -> void: map_asked.emit()))
	pause_view.add_option(button("jeda","Catatan",func() -> void: journal_asked.emit()))
	pause_view.add_option(button("jeda","Pengaturan",settings.open))
	pause_view.add_option(button("jeda","Keluar",func() -> void: quit_asked.emit()))
	book_page()
	page.add_child(settings); settings.changed.connect(func(w: String) -> void: changed.emit(w)); settings.restart_wanted.connect(func() -> void: restart_wanted.emit()); settings.closed.connect(func() -> void: buttons[("jeda" if menu.visible else "judul") + "/Pengaturan"].grab_focus())
	fps = text("", 18, strong); fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; fps.position = Vector2(20, 16); fps.mouse_filter = Control.MOUSE_FILTER_IGNORE; fps.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9)); fps.add_theme_constant_override("shadow_outline_size", 6); page.add_child(fps); get_viewport().size_changed.connect(fit); fit(); buttons["judul/Lanjutkan" if resumable else "judul/Mulai"].grab_focus()
func fit() -> void: 
	var v := get_viewport().get_visible_rect().size; scale = Vector2.ONE * maxf(minf(v.y / (720.0 if Settings.touch else 1080.0), v.x / 1280.0), 0.5); page.size = v / scale
	if not Settings.touch: return
	var full_ := DisplayServer.window_get_size(); var safe := DisplayServer.get_display_safe_area() if OS.has_feature("mobile") else Rect2i(Vector2i.ZERO, full_); var l := maxf(safe.position.x, 0.0); var r := maxf(full_.x - safe.end.x, 0.0)
	if l + r > full_.x * 0.25: l = 0.0; r = 0.0
	touch.margin = Vector2(maxf(l * v.x / maxf(full_.x, 1.0) / scale.x + 8.0, 24.0), maxf(r * v.x / maxf(full_.x, 1.0) / scale.x + 8.0, 24.0)); fps.position = Vector2(touch.margin.x, 12); touch.queue_redraw()
# ---- one place decides when the thumbs have buttons: never over a menu, a paper, a page of the story or a recording
var awake := false; var quiet := false      # the game has begun; a film is running
func thumbs() -> void:
	touch.cinematic = cinematic
	var on: bool = Settings.touch and awake and not (quiet or menu.visible or sheet.visible or tapper.visible or film.visible or last.visible or title.visible or chooser.visible)
	if touch.visible != on: touch.visible = on; touch.calm()
## A tap that closes something counts when the finger is lifted, and after everything that belongs to it has been handed out: a phone sends each tap twice, as a touch and as a mouse, and the second one would press whatever lies underneath
func tap_on(c: Control, what: Callable) -> void:
	c.gui_input.connect(func(e: InputEvent) -> void:
		if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT): return
		if e.pressed: c.set_meta("tapped", true)
		elif c.get_meta("tapped", false): c.set_meta("tapped", false); what.call_deferred())
func start() -> void: awake = true; title.visible = false; settings.visible = false; veil(0.0, 2.6); thumbs()
func arrive() -> void: awake = false; touch.visible = false; title.visible = false; settings.visible = false; fade = 1.0; fade_to = 1.0      # from another chapter: no title page
func pause(on: bool) -> void:
	if on and not menu.visible: prompt_before_pause = prompt.visible
	prompt.visible = not on and prompt_before_pause
	menu.visible = on
	for item in [captions, aim_box, hint, kept, dot, middle, more, narration]: item.visible = not on
	cell.visible = not on and not Settings.touch
	thumbs()
	touch.calm()
	if on:
		pause_view.update_page(get_parent().chapter, maxf(touch.margin.x,touch.margin.y) if Settings.touch else 0.0)
		pause_view.show_map(false)
		buttons["jeda/Lanjutkan"].grab_focus()
	else:
		settings.visible = false; notebook.visible = false; var f := get_viewport().gui_get_focus_owner(); if f: f.release_focus()
func say(s: String, seconds := 5.0, key := "") -> void: hint.text = s; hint_t = seconds; hint_key = key
func unsay(key: String) -> void: if hint_key == key: hint_t = 0.0; hint_key = ""      # done what it asked for
# ---- the chapter: what he thinks, what there is to do, what lies in front of him
var resumable := false      # a night was left unfinished
var finished_once := false      # the end was reached before: every chapter can be opened from the title page
signal chapter_asked(n: int)
var chooser := VBoxContainer.new()
func choose(on: bool) -> void: chooser.visible = on; title.visible = not on; buttons["bab/Kereta Terakhir" if on else "judul/Pilih bab"].grab_focus()
var line: Label; var line_t := 0.0; var aim_box := VBoxContainer.new(); var aim_text: Label; var aim_t := 0.0; var middle: Label; var middle_t := 0.0; var middle_over := false; var prompt: Label; var kept: Label; var kept_t := 0.0; var cell := Control.new(); var charge := 1.0; var cell_a := 0.0
var sheet := ColorRect.new(); var sheet_head: Label; var sheet_body: Label; var film := Control.new(); var film_dot := ColorRect.new(); var film_time: Label; var film_base := 0.0; var last := VBoxContainer.new()
func shadowed(l: Label) -> Label: l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85)); l.add_theme_constant_override("shadow_outline_size", 8); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
func story_page() -> void:
	var t: bool = Settings.touch; var at := black.get_index()
	captions.draw.connect(draw_subtitle_bg)
	captions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	captions.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	captions.grow_horizontal = Control.GROW_DIRECTION_BOTH
	captions.grow_vertical = Control.GROW_DIRECTION_BEGIN
	captions.offset_bottom = -78 if t else -86
	captions.add_theme_constant_override("separation",3)
	captions.modulate.a = 0.0
	page.add_child(captions)
	speaker = shadowed(text("",18,strong))
	line = shadowed(text("",26,body))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = 640 if t else 810
	for l in [speaker,line]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		captions.add_child(l)
	aim_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	aim_box.offset_top = 49
	aim_box.modulate.a = 0.0
	aim_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aim_text = shadowed(text("",23,strong))
	aim_text.add_theme_color_override("font_color",Look.AMBER)
	aim_box.add_child(aim_text)
	aim_why = shadowed(text("",18,body))
	aim_why.visible = false
	aim_box.add_child(aim_why)
	page.add_child(aim_box)
	prompt = shadowed(text("", 24, strong)); prompt.set_anchors_preset(Control.PRESET_CENTER); prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH; prompt.offset_top = 70; prompt.visible = false; page.add_child(prompt)
	kept = shadowed(text("Tersimpan", 18, body, 0.75)); kept.set_anchors_preset(Control.PRESET_TOP_RIGHT); kept.grow_horizontal = Control.GROW_DIRECTION_BEGIN; kept.offset_right = -222 if t else -40; kept.offset_top = 34; kept.modulate.a = 0.0; page.add_child(kept)
	cell.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); cell.offset_left = 44; cell.offset_top = -64; cell.mouse_filter = Control.MOUSE_FILTER_IGNORE; cell.draw.connect(draw_cell); cell.visible = not t; page.add_child(cell)
	# paper
	full(sheet); sheet.color = Color(0, 0, 0, 0.55); sheet.mouse_filter = Control.MOUSE_FILTER_STOP; sheet.visible = false; tap_on(sheet, func() -> void: closed.emit())
	var paper := PanelContainer.new(); var st := StyleBoxFlat.new(); st.bg_color = Color(0.80, 0.75, 0.63); st.set_content_margin_all(38); st.content_margin_left = 50; st.content_margin_right = 50; st.shadow_color = Color(0, 0, 0, 0.6); st.shadow_size = 24; paper.add_theme_stylebox_override("panel", st); paper.custom_minimum_size.x = 720; paper.set_anchors_preset(Control.PRESET_CENTER); paper.grow_horizontal = Control.GROW_DIRECTION_BOTH; paper.grow_vertical = Control.GROW_DIRECTION_BOTH; paper.rotation_degrees = -0.6; paper.mouse_filter = Control.MOUSE_FILTER_IGNORE; sheet.add_child(paper)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 16); paper.add_child(v); sheet_head = text("", 26, strong); sheet_body = text("", 21, body)
	for l in [sheet_head, sheet_body]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_color_override("font_color", Color(0.13, 0.11, 0.10)); l.custom_minimum_size.x = 620; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(l)
	var foot := shadowed(text("Ketuk buat nutup" if t else "%s buat nutup" % Settings.key_name("aksi"), 19, body, 0.7)); foot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); foot.offset_top = -46; foot.offset_bottom = -14; sheet.add_child(foot); page.add_child(sheet)
	# the recording
	full(film); film.visible = false; film.draw.connect(draw_film); film_dot.color = Color(0.95, 0.12, 0.08); film_dot.size = Vector2(16, 16); film_dot.position = Vector2(64, 58); film.add_child(film_dot); var r := shadowed(text("REC", 26, strong)); r.position = Vector2(90, 48); film.add_child(r); film_time = shadowed(text("", 26, strong)); film_time.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); film_time.offset_left = 64; film_time.offset_top = -84; film.add_child(film_time); page.add_child(film)
	middle = shadowed(text("", 32, thin)); full(middle); middle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; middle.modulate.a = 0.0; middle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; middle.offset_left = 90; middle.offset_right = -90; page.add_child(middle)
	narration = shadowed(text("NARASI",18,strong))
	narration.add_theme_color_override("font_color",Look.AMBER)
	narration.set_anchors_preset(Control.PRESET_TOP_WIDE)
	narration.anchor_top = 0.5
	narration.anchor_bottom = 0.5
	narration.offset_top = -144
	narration.offset_bottom = -112
	narration.modulate.a = 0.0
	page.add_child(narration)
	middle.offset_left = 150
	middle.offset_right = -150
	middle.add_theme_font_size_override("font_size",29)
	middle.add_theme_font_override("font",body)
	more = text("Ketuk buat lanjut" if t else "%s buat lanjut" % Settings.key_name("aksi"), 18, body, 0.6); more.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); more.offset_top = -70; more.offset_bottom = -40; more.modulate.a = 0.0; page.add_child(more); full(tapper); tapper.mouse_filter = Control.MOUSE_FILTER_STOP; tapper.visible = false; tap_on(tapper, func() -> void: closed.emit()); page.add_child(tapper)
	full(last); last.alignment = BoxContainer.ALIGNMENT_CENTER; last.add_theme_constant_override("separation", 8); last.visible = false; page.add_child(last); at += 0
func draw_subtitle_bg() -> void:
	if not Settings.backdrop: return
	var fs := line.get_theme_font_size("font_size")
	var width := minf(line.size.x, maxf(230.0, body.get_string_size(line.text,HORIZONTAL_ALIGNMENT_CENTER,-1,fs).x))
	captions.draw_rect(Rect2((captions.size.x-width)/2-22,-9,width+44,captions.size.y+19),Color(0.01,0.023,0.028,0.69))

func style_captions() -> void:
	line.add_theme_font_size_override("font_size",[22,26,32][Settings.subtitle])
	speaker.add_theme_font_size_override("font_size",[16,18,21][Settings.subtitle])
	captions.queue_redraw()

func tell(s: String, seconds := 4.0, who := "Aku · dalam hati") -> void:
	line.text = s.strip_edges().trim_prefix('"').trim_suffix('"')
	speaker.text = who.to_upper()
	speaker.add_theme_color_override("font_color", Color("9fe2dc") if who.begins_with("Aku") else Look.AMBER)
	captions.queue_redraw()
	line_t = seconds
func goal(s: String, show := true, why := "") -> void: aim_on = s != ""; aim_t = 4.0 if show and s != "" else 0.0; if s != "": aim_text.text = s; aim_why.text = why
var aim_on := false; var aim_why: Label; var more: Label; var tapper := Control.new(); var notebook := ColorRect.new(); var notebook_text: Label
func story(s: String) -> void:      # a page of the story on black; "" when it is over
	tapper.visible = s != ""; middle.modulate.a = 0.0; middle.text = s; middle_t = 999.0 if s != "" else 0.0; middle_over = true; more.modulate.a = 0.0
signal journal_asked
func journal(s: String) -> void: notebook_text.text = s; notebook.visible = true
func close_journal() -> void: notebook.visible = false; if menu.visible: buttons["jeda/Catatan"].grab_focus()
func card(s: String, seconds := 3.0, over := false) -> void: middle.text = s; middle_t = seconds; middle_over = over
func saved() -> void: kept_t = 2.6
func offer(s: String) -> void:
	if Settings.touch: touch.offer(s)
	else: prompt.visible = s != ""; prompt.text = "[ %s ]   %s" % [Settings.key_name("aksi"), s]
func note(head: String, words: String) -> void: sheet_head.text = head; sheet_body.text = words; sheet.visible = true; thumbs()
func close_note() -> void: sheet.visible = false
func rec(on: bool, _at: String) -> void: film.visible = on; thumbs(); fps.modulate.a = 0.0 if on else 1.0
func rec_time(from: String, t: float) -> void: var p := from.split(":"); var s := int(p[2]) + int(t); film_time.text = "31-08   %s:%02d:%02d:%02d" % [p[0], int(p[1]) + s / 60, s % 60, int(fmod(t, 1.0) * 25.0)]; film_dot.visible = fmod(t, 1.0) < 0.55; film.queue_redraw()
func credits(rows: Array) -> void:
	for c in last.get_children(): c.queue_free()
	for r in rows: last.add_child(gap(r[1]) if r[0] == "" else text(r[0], r[1], thin if r[1] > 30 else body, 1.0 if r[1] > 24 else 0.65))
	last.add_child(gap(26)); last.add_child(button("tamat", "Kembali ke judul", func() -> void: home_asked.emit())); last.visible = true; thumbs(); last.modulate.a = 0.0; create_tween().tween_property(last, "modulate:a", 1.0, 1.6); buttons["tamat/Kembali ke judul"].grab_focus()
func book_page() -> void:      # "Catatan": the goal and what he knows so far
	full(notebook); notebook.color = Color(0, 0, 0, 0.72); notebook.mouse_filter = Control.MOUSE_FILTER_STOP; notebook.visible = false; tap_on(notebook, close_journal); page.add_child(notebook)
	var paper := PanelContainer.new(); var st := StyleBoxFlat.new(); st.bg_color = Color(0.80, 0.75, 0.63); st.set_content_margin_all(26); st.content_margin_left = 44; st.content_margin_right = 44; st.shadow_color = Color(0, 0, 0, 0.6); st.shadow_size = 24; paper.add_theme_stylebox_override("panel", st); paper.set_anchors_preset(Control.PRESET_CENTER); paper.grow_horizontal = Control.GROW_DIRECTION_BOTH; paper.grow_vertical = Control.GROW_DIRECTION_BOTH; paper.rotation_degrees = 0.4; paper.mouse_filter = Control.MOUSE_FILTER_IGNORE; notebook.add_child(paper)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); paper.add_child(v); var head := text("Catatanku", 26, strong); notebook_text = text("", 20, body)
	for l in [head, notebook_text]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_color_override("font_color", Color(0.13, 0.11, 0.10)); l.custom_minimum_size.x = 900; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(l)
	var foot := shadowed(text("Ketuk buat nutup" if Settings.touch else "%s buat nutup" % Settings.key_name("jeda"), 19, body, 0.7)); foot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); foot.offset_top = -40; foot.offset_bottom = -10; notebook.add_child(foot)
func draw_cell() -> void:
	var a := cell_a; var w := 74.0; var c := Color(1.0, 0.45, 0.30, 0.9 * a) if charge < 0.25 else Color(0.93, 0.94, 0.94, 0.75 * a); cell.draw_rect(Rect2(0, 0, w, 24), Color(0.93, 0.94, 0.94, 0.45 * a), false, 2.0); cell.draw_rect(Rect2(w + 2, 7, 5, 10), Color(0.93, 0.94, 0.94, 0.45 * a)); cell.draw_rect(Rect2(4, 4, (w - 8) * charge, 16), c)
func draw_film() -> void:      # tape: dark lines, a tear that wanders down, corners of the finder
	var s := film.size; var t := Time.get_ticks_msec() * 0.001; film.draw_rect(Rect2(Vector2.ZERO, s), Color(0.10, 0.14, 0.12, 0.16))
	var y := 0.0
	while y < s.y: film.draw_line(Vector2(0, y), Vector2(s.x, y), Color(0, 0, 0, 0.13), 1.0); y += 4.0
	var b := fmod(t * 90.0, s.y + 160.0) - 80.0; film.draw_rect(Rect2(0, b, s.x, 34), Color(0.8, 0.9, 0.85, 0.035)); film.draw_rect(Rect2(0, b + 34, s.x, 3), Color(1, 1, 1, 0.10))
	for i in 14: var q := Vector2(randf() * s.x, randf() * s.y); film.draw_line(q, q + Vector2(randf_range(10, 70), 0), Color(1, 1, 1, randf() * 0.16), 1.5)
	for c in [Vector2(40, 34), Vector2(s.x - 40, 34), Vector2(40, s.y - 34), Vector2(s.x - 40, s.y - 34)]: var d := Vector2(1 if c.x < s.x * 0.5 else -1, 1 if c.y < s.y * 0.5 else -1); film.draw_line(c, c + Vector2(44 * d.x, 0), Color(1, 1, 1, 0.55), 2.0); film.draw_line(c, c + Vector2(0, 44 * d.y), Color(1, 1, 1, 0.55), 2.0)
func story_tick(dt: float) -> void:
	var page_open := sheet.visible or tapper.visible or last.visible or middle_t > 0.0
	if not page_open: line_t -= dt
	var speaking := line_t > 0.0 and not page_open
	captions.modulate.a = move_toward(captions.modulate.a, 1.0 if speaking else 0.0, dt * 6.0)
	var free := not (page_open or speaking or film.visible or cinematic or fade > 0.45)
	if free and hint_t <= 0.0: aim_t -= dt
	aim_box.modulate.a = move_toward(aim_box.modulate.a, 1.0 if Settings.guidance and free and aim_t > 0.0 and hint_t <= 0.0 else 0.0, dt * 5.0)
	kept_t -= dt
	kept.modulate.a = move_toward(kept.modulate.a, 0.85 if free and kept_t > 0.0 and aim_t <= 0.0 else 0.0, dt * 3.0)
	if free: hint_t -= dt
	hint.modulate.a = move_toward(hint.modulate.a, 0.85 if free and hint_t > 0.0 else 0.0, dt * 5.0)
	more.modulate.a = move_toward(more.modulate.a, 0.85 if tapper.visible and middle_t < 997.0 else 0.0, dt * 1.2)
	middle_t -= dt
	middle.modulate.a = move_toward(middle.modulate.a, (0.95 if middle_over or fade < 0.5 else 0.0) if middle_t > 0.0 else 0.0, dt * 2.0)
	narration.modulate.a = middle.modulate.a if tapper.visible else 0.0
	cell.queue_redraw()
func veil(to: float, seconds: float) -> void: fade_to = to; fade_rate = 1.0 / maxf(seconds, 0.01)
func tick(dt: float, aiming: float) -> void:
	thumbs()
	if menu.visible or sheet.visible: return
	story_tick(dt)
	fade = move_toward(fade, fade_to, dt * fade_rate)
	black.color.a = fade * fade * (3.0 - 2.0 * fade)
	dot.color.a = move_toward(dot.color.a, 0.0 if cinematic else 0.38 * aiming, dt * 2.0)

func count(dt: float) -> void:
	fps.visible = Settings.show_fps and not (menu.visible or settings.visible or cinematic or film.visible or tapper.visible)
	if not fps.visible: return
	times.append(dt)
	if times.size() > 60: times.remove_at(0)
	fps_in -= dt
	if fps_in <= 0.0 and times.size() > 4:
		fps_in = 0.5
		var elapsed := 0.0
		for duration in times: elapsed += duration
		fps.text = "%d FPS" % roundi(times.size() / maxf(elapsed,0.001))
