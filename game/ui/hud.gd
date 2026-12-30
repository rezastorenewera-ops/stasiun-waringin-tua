extends CanvasLayer
## Opening title, hints, pause menu, settings window and frame counter. Everything is built here, so it scales with the window.
const MenuList = preload("res://ui/menu_list.gd")
var backdrop := ColorRect.new()
var shade := ShaderMaterial.new()
var logo := Control.new()
var message := Label.new()
var menu_fade: Tween
signal map_asked
var pause_view := preload("res://ui/pause_screen.gd").new()
var speaker: Label
var narration: Label
var captions := VBoxContainer.new()
var cinematic := false
var puzzle := preload("res://ui/sandi.gd").new()
var before_pause: Array[Control] = []
var puzzle_focus: Control
signal resume_asked; signal closed; signal home_asked; signal began; signal resumed; signal changed(what: String); signal quit_asked; signal restart_wanted
const Settings = preload("res://core/settings.gd"); const Look = preload("res://ui/look.gd"); const SettingsWindow = preload("res://ui/settings_window.gd"); const Touch = preload("res://ui/touch.gd")
var body: Font = load("res://ui/fonts/Inter-Regular.otf"); var strong: Font = load("res://ui/fonts/Inter-Medium.otf"); var thin: Font = load("res://ui/fonts/InterDisplay-Light.otf")
var black := ColorRect.new(); var title := MenuList.new(); var hint: Label; var fps: Label; var menu := ColorRect.new(); var dot := ColorRect.new(); var settings := SettingsWindow.new(); var touch := Touch.new(); var buttons := {}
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
	full(backdrop)
	shade.shader = preload("res://ui/menu.gdshader")
	backdrop.material = shade
	page.add_child(backdrop)
	full(logo)
	logo.draw.connect(draw_title)
	page.add_child(logo)
	page.add_child(title)
	if resumable: title.option(button("judul","Lanjutkan",func() -> void: resume_asked.emit()))
	title.option(button("judul","Main baru" if resumable else "Mulai",func() -> void: began.emit()))
	if finished_once: title.option(button("judul","Pilih bab",func() -> void: choose(true)))
	title.option(button("judul","Pengaturan",settings.open))
	title.option(button("judul","Keluar",func() -> void: quit_asked.emit()))
	chooser.hide()
	page.add_child(chooser)
	for i in 4:
		chooser.option(button("bab",["Kereta Terakhir","Penumpang ke-63","Kali Lawang","Karbon Biru"][i],func() -> void: choose(false); chapter_asked.emit(6 if i == 3 else i+1)))
	chooser.option(button("bab","Kembali",func() -> void: choose(false)))
	message.text = Settings.note
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_font_size_override("font_size",17)
	message.add_theme_color_override("font_color",Look.DIM)
	logo.add_child(message)
	story_page()
	page.add_child(puzzle)
	full(menu)
	menu.color = Color.TRANSPARENT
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
	page.add_child(settings)
	settings.visibility_changed.connect(menu_layers)
	notebook.visibility_changed.connect(menu_layers)
	pause_view.changed_view.connect(menu_layers)
	settings.changed.connect(func(w: String) -> void: changed.emit(w)); settings.restart_wanted.connect(func() -> void: restart_wanted.emit()); settings.closed.connect(func() -> void: buttons[("jeda" if menu.visible else "judul") + "/Pengaturan"].grab_focus())
	fps = text("", 18, strong); fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; fps.position = Vector2(20, 16); fps.mouse_filter = Control.MOUSE_FILTER_IGNORE; fps.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9)); fps.add_theme_constant_override("shadow_outline_size", 6); page.add_child(fps); get_viewport().size_changed.connect(fit); fit(); buttons["judul/Lanjutkan" if resumable else "judul/Mulai"].grab_focus()
func draw_title() -> void:
	var x := maxf(page.size.x*0.078,touch.margin.x+20)
	var y := page.size.y*0.51
	var scale_ := clampf(page.size.x/1500.0,0.76,1.35)
	var tracked := Look.TRACKED.duplicate() as FontVariation
	tracked.spacing_glyph = roundi(12*scale_)
	logo.draw_string(tracked,Vector2(x+4,y-37*scale_),"STASIUN",HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(21*scale_),Look.TEXT)
	logo.draw_string(Look.DISPLAY,Vector2(x,y+36*scale_),"Waringin Tua",HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(70*scale_),Look.TEXT)

func menu_layers() -> void:
	# Submenus replace the foreground; the scene is shaded only once.
	if not awake and not menu.visible:
		title.visible = not settings.visible and not chooser.visible
		logo.visible = not settings.visible
	pause_view.visible = menu.visible and not (notebook.visible or settings.visible)
	var opening := not backdrop.visible
	backdrop.visible = menu.visible or settings.visible or title.visible or chooser.visible
	var wide: bool = settings.visible or notebook.visible or (menu.visible and pause_view.expanded)
	shade.set_shader_parameter("coverage", 1.0 if wide else 0.0)
	if menu_fade: menu_fade.kill()
	if not backdrop.visible: return
	if opening and menu.visible and not wide:
		shade.set_shader_parameter("strength",0.0)
		menu_fade = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		menu_fade.tween_property(shade,"shader_parameter/strength",1.0,0.17)
	else:
		shade.set_shader_parameter("strength",1.0)

func fit() -> void: 
	var v := get_viewport().get_visible_rect().size; scale = Vector2.ONE * maxf(minf(v.y / (720.0 if Settings.touch else 1080.0), v.x / 1280.0), 0.5); page.size = v / scale
	var width := clampf(page.size.x*0.23,305,430)
	for list in [title,chooser]:
		list.size = Vector2(width,360)
		list.position = Vector2(page.size.x*0.92-width,page.size.y*0.5-180)
	message.position = Vector2(page.size.x*0.08,page.size.y*0.84)
	message.size = Vector2(page.size.x*0.48,85)
	logo.queue_redraw()
	if not Settings.touch:
		place_dialogue()
		return
	var full_ := DisplayServer.window_get_size(); var safe := DisplayServer.get_display_safe_area() if OS.has_feature("mobile") else Rect2i(Vector2i.ZERO, full_); var l := maxf(safe.position.x, 0.0); var r := maxf(full_.x - safe.end.x, 0.0)
	if l + r > full_.x * 0.25: l = 0.0; r = 0.0
	safe_bottom = maxf(0.0,full_.y-safe.end.y) * v.y / maxf(full_.y,1.0) / scale.y if safe.has_area() else 0.0
	touch.margin = Vector2(maxf(l * v.x / maxf(full_.x, 1.0) / scale.x + 8.0, 24.0), maxf(r * v.x / maxf(full_.x, 1.0) / scale.x + 8.0, 24.0)); fps.position = Vector2(touch.margin.x, 12); touch.queue_redraw()
	place_dialogue()
# ---- one place decides when the thumbs have buttons: never over a menu, a paper, a page of the story or a recording
var awake := false; var quiet := false      # the game has begun; a film is running
func thumbs() -> void:
	touch.cinematic = cinematic
	var on: bool = Settings.touch and awake and not (quiet or puzzle.visible or menu.visible or sheet.visible or tapper.visible or film.visible or last.visible or title.visible or chooser.visible)
	if touch.visible != on: touch.visible = on; touch.calm()
## A tap that closes something counts when the finger is lifted, and after everything that belongs to it has been handed out: a phone sends each tap twice, as a touch and as a mouse, and the second one would press whatever lies underneath
func tap_on(c: Control, what: Callable) -> void:
	c.gui_input.connect(func(e: InputEvent) -> void:
		if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT): return
		if e.pressed: c.set_meta("tapped", true)
		elif c.get_meta("tapped", false): c.set_meta("tapped", false); what.call_deferred())
func start() -> void: awake = true; logo.hide(); backdrop.hide(); title.visible = false; settings.visible = false; veil(0.0, 2.6); thumbs()
func arrive() -> void: awake = false; logo.hide(); backdrop.hide(); touch.visible = false; title.visible = false; settings.visible = false; fade = 1.0; fade_to = 1.0      # from another chapter: no title page
func pause(on: bool) -> void:
	if on and not menu.visible:
		if puzzle.visible:
			puzzle_focus = get_viewport().gui_get_focus_owner()
			puzzle.suspend(true)
		for item in [puzzle, prompt, film, sheet, last, tapper, captions, hint, kept, dot, middle, more, narration, cell, fps]:
			if item.visible:
				before_pause.append(item)
				item.hide()
	elif not on:
		for item in before_pause: item.show()
		before_pause.clear()
	menu.visible = on
	thumbs()
	touch.calm()
	if on:
		pause_view.update_page(get_parent().chapter, maxf(touch.margin.x,touch.margin.y) if Settings.touch else 0.0)
		pause_view.show_map(false)
		buttons["jeda/Lanjutkan"].grab_focus()
	else:
		settings.visible = false; notebook.visible = false; menu_layers(); var f := get_viewport().gui_get_focus_owner(); if f: f.release_focus()
		if puzzle.visible:
			puzzle.suspend(false)
			if is_instance_valid(puzzle_focus) and puzzle.is_ancestor_of(puzzle_focus) and puzzle_focus.is_visible_in_tree():
				puzzle_focus.grab_focus()
		puzzle_focus = null
func say(s: String, seconds := 5.0, key := "") -> void: hint.text = s; hint_t = seconds; hint_key = key
func unsay(key: String) -> void: if hint_key == key: hint_t = 0.0; hint_key = ""      # done what it asked for
# ---- the chapter: what he thinks, what there is to do, what lies in front of him
var resumable := false      # a night was left unfinished
var finished_once := false      # the end was reached before: every chapter can be opened from the title page
signal chapter_asked(n: int)
var chooser := MenuList.new()
func choose(on: bool) -> void: chooser.visible = on; title.visible = not on; buttons["bab/Kereta Terakhir" if on else "judul/Pilih bab"].grab_focus()
var line: Label; var line_t := 0.0; var middle: Label; var middle_t := 0.0; var middle_over := false; var prompt: Label; var kept: Label; var kept_t := 0.0; var cell := Control.new(); var charge := 1.0; var cell_a := 0.0
var sheet := ColorRect.new(); var sheet_head: Label; var sheet_body: Label; var film := Control.new(); var film_dot := ColorRect.new(); var film_time: Label; var film_base := 0.0; var last := VBoxContainer.new()
func shadowed(l: Label) -> Label: l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85)); l.add_theme_constant_override("shadow_outline_size", 8); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
func story_page() -> void:
	var t: bool = Settings.touch; var at := black.get_index()
	captions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	captions.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	captions.grow_horizontal = Control.GROW_DIRECTION_BOTH
	captions.grow_vertical = Control.GROW_DIRECTION_BEGIN
	captions.alignment = BoxContainer.ALIGNMENT_END
	captions.add_theme_constant_override("separation",2)
	captions.modulate.a = 0.0
	page.add_child(captions)
	speaker = shadowed(text("",18,strong))
	line = shadowed(text("",26,body))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speaker.add_theme_font_override("font",Look.TRACKED)
	speaker.add_theme_color_override("font_color", Look.AMBER)
	line.add_theme_color_override("font_color", Color.WHITE)
	for l in [speaker,line]:
		l.add_theme_constant_override("shadow_outline_size", 3)
		l.add_theme_constant_override("outline_size", 4)
		l.add_theme_color_override("font_outline_color", Color(0,0,0,0.78))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		captions.add_child(l)
	prompt = shadowed(text("", 24, strong)); prompt.set_anchors_preset(Control.PRESET_CENTER); prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH; prompt.offset_top = 70; prompt.visible = false; page.add_child(prompt)
	kept = shadowed(text("Tersimpan", 18, body, 0.75)); kept.set_anchors_preset(Control.PRESET_TOP_RIGHT); kept.grow_horizontal = Control.GROW_DIRECTION_BEGIN; kept.offset_right = -222 if t else -40; kept.offset_top = 34; kept.modulate.a = 0.0; page.add_child(kept)
	cell.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); cell.offset_left = 44; cell.offset_top = -64; cell.mouse_filter = Control.MOUSE_FILTER_IGNORE; cell.draw.connect(draw_cell); cell.visible = not t; page.add_child(cell)
	# paper
	full(sheet); sheet.color = Color(0, 0, 0, 0.55); sheet.mouse_filter = Control.MOUSE_FILTER_STOP; sheet.visible = false; tap_on(sheet, func() -> void: closed.emit())
	var paper := PanelContainer.new(); var st := StyleBoxFlat.new(); st.bg_color = Color("d9caa9"); st.set_content_margin_all(43); st.content_margin_left = 50; st.content_margin_right = 50; st.shadow_color = Color(0, 0, 0, 0.6); st.shadow_size = 24; paper.add_theme_stylebox_override("panel", st); paper.custom_minimum_size.x = 720; paper.set_anchors_preset(Control.PRESET_CENTER); paper.grow_horizontal = Control.GROW_DIRECTION_BOTH; paper.grow_vertical = Control.GROW_DIRECTION_BOTH; paper.rotation_degrees = -0.6; paper.mouse_filter = Control.MOUSE_FILTER_IGNORE; sheet.add_child(paper)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 16); paper.add_child(v); sheet_head = text("", 34, Look.DISPLAY); sheet_body = text("", 22, body)
	paper.draw.connect(draw_paper.bind(paper))
	sheet_body.add_theme_constant_override("line_spacing",4)
	v.add_theme_constant_override("separation",31)
	for l in [sheet_head, sheet_body]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_color_override("font_color", Color(0.13, 0.11, 0.10)); l.custom_minimum_size.x = 620; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(l)
	var foot := shadowed(text("×" if t else Settings.key_name("aksi"), 23, body, 0.7)); foot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); foot.offset_top = -46; foot.offset_bottom = -14; sheet.add_child(foot); page.add_child(sheet)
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
	more = text("›" if t else Settings.key_name("aksi"), 21, body, 0.6); more.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); more.offset_top = -70; more.offset_bottom = -40; more.modulate.a = 0.0; page.add_child(more); full(tapper); tapper.mouse_filter = Control.MOUSE_FILTER_STOP; tapper.visible = false; tap_on(tapper, func() -> void: closed.emit()); page.add_child(tapper)
	full(last); last.alignment = BoxContainer.ALIGNMENT_CENTER; last.add_theme_constant_override("separation", 8); last.visible = false; page.add_child(last); at += 0
const Subtitles = preload("res://ui/subtitles.gd")
var safe_bottom := 0.0
var sentence := ""
var duration := 0.0
var chunks: Array[String] = []
var chunk_index := 0

func place_dialogue() -> void:
	var font_size := line.get_theme_font_size("font_size")
	var w := minf(page.size.x*0.73,font_size*35.0)
	var offset := 0.0
	if Settings.touch:
		# Reserve the largest reachable control, whether visible or not.
		# Keep the centre fixed when the action button appears mid-line.
		var left := touch.margin.x + 168.0 + Touch.RING + 18.0
		var right := touch.margin.y + 326.0*Settings.thumb + 18.0
		var centered := page.size.x - 2.0*maxf(left,right)
		if centered < 560.0:
			w = minf(w,minf(560.0,page.size.x-left-right))
			offset = clampf(0.0,left+w*0.5-page.size.x*0.5,page.size.x*0.5-right-w*0.5)
		else:
			w = minf(w,centered)
	w = maxf(260.0,floorf(w)) if page.size.x >= 640 else 920.0
	var inset := maxf(safe_bottom + 12.0,page.size.y * [0.06,0.10,0.15][Settings.baseline])
	line.custom_minimum_size.x = w
	captions.offset_left = offset-w*0.5
	captions.offset_right = offset+w*0.5
	captions.offset_top = -roundf(inset)-font_size*4.5
	captions.offset_bottom = -roundf(inset)
	var thought := not speaker.visible and sentence.begins_with("(") and sentence.ends_with(")")
	if thought:
		var room := w-10.0-Subtitles.width(body,font_size,"()")
		chunks = Subtitles.split(sentence.substr(1,sentence.length()-2),body,font_size,room)
		for i in chunks.size(): chunks[i] = "(%s)" % chunks[i]
	else:
		chunks = Subtitles.split(sentence,body,font_size,w-10.0)
	chunk_index = -1
	update_chunk()

func update_chunk() -> void:
	var index := clampi(floori((1.0-line_t/maxf(duration,0.01))*chunks.size()),0,chunks.size()-1)
	if index == chunk_index: return
	chunk_index = index
	line.text = chunks[index]

func style_captions() -> void:
	var sizes := [23,27,32] if Settings.touch else [27,32,38]
	line.add_theme_font_size_override("font_size",sizes[Settings.subtitle])
	speaker.add_theme_font_size_override("font_size",[16,18,21][Settings.subtitle] if Settings.touch else [18,21,25][Settings.subtitle])
	place_dialogue()

# Unvoiced thoughts use parentheses. An explicit speaker (including Aku)
# always means spoken dialogue. Narration uses story() independently.
func tell(s: String, seconds := 4.0, who := "") -> void:
	var words := s.strip_edges()
	if (words.begins_with('"') and words.ends_with('"')) or (words.begins_with("“") and words.ends_with("”")):
		words = words.substr(1,words.length()-2)
	speaker.text = who.strip_edges().to_upper()
	speaker.visible = not speaker.text.is_empty()
	if not speaker.visible and not words.is_empty() and not (words.begins_with("(") and words.ends_with(")")):
		words = "(" + words + ")"
	sentence = words
	duration = seconds
	line_t = seconds
	place_dialogue()
var more: Label; var tapper := Control.new(); var notebook := ColorRect.new(); var notebook_text: Label
func story(s: String) -> void:      # a page of the story on black; "" when it is over
	tapper.visible = s != ""; middle.modulate.a = 0.0; middle.text = s; middle_t = 999.0 if s != "" else 0.0; middle_over = true; more.modulate.a = 0.0
signal journal_asked
func journal(s: String) -> void:
	notebook_text.text = s
	notebook.visible = true
	notebook.get_node("Kembali").grab_focus()
func close_journal() -> void: notebook.visible = false; if menu.visible: buttons["jeda/Catatan"].grab_focus()
func card(s: String, seconds := 3.0, over := false) -> void: middle.text = s; middle_t = seconds; middle_over = over
func saved() -> void: kept_t = 2.6
func offer(s: String) -> void:
	if Settings.touch: touch.offer(s)
	else: prompt.visible = s != ""; prompt.text = "[ %s ]" % Settings.key_name("aksi")
func draw_paper(paper: Control) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1974
	var w := paper.size.x
	var h := paper.size.y
	var ink := Color("723d29")
	for i in 1300:
		var p := Vector2(rng.randf_range(1,w-9),rng.randf_range(1,h-2))
		paper.draw_line(p,p+Vector2(rng.randf_range(1,8),rng.randf_range(-1,1)),Color(ink,rng.randf_range(0.01,0.085)),1.0)
	for i in 14:
		paper.draw_rect(Rect2(i,i,w-2*i,h-2*i),Color(ink,0.09/(1+i*0.35)),false,1)
	var y := 43.0 + sheet_head.size.y + 10.0
	paper.draw_line(Vector2(50,y),Vector2(w-50,y),Color(ink,0.65),1.5,true)
	paper.draw_line(Vector2(50,y+4),Vector2(w-50,y+4),Color(ink,0.33),1.0,true)
	for x in [26.0,30.0]:
		paper.draw_line(Vector2(x,1),Vector2(x,h-1),Color(ink,0.35),1.0,true)

func note(head: String, words: String) -> void: sheet_head.text = head; sheet_body.text = words; sheet.visible = true; thumbs()
func close_note() -> void: sheet.visible = false
func rec(on: bool, _at: String) -> void: film.visible = on; thumbs(); fps.modulate.a = 0.0 if on else 1.0
func rec_time(from: String, t: float) -> void: var p := from.split(":"); var s := int(p[2]) + int(t); film_time.text = "31-08   %s:%02d:%02d:%02d" % [p[0], int(p[1]) + s / 60, s % 60, int(fmod(t, 1.0) * 25.0)]; film_dot.visible = fmod(t, 1.0) < 0.55; film.queue_redraw()
func credits(rows: Array) -> void:
	for c in last.get_children(): c.queue_free()
	for r in rows: last.add_child(gap(r[1]) if r[0] == "" else text(r[0], r[1], thin if r[1] > 30 else body, 1.0 if r[1] > 24 else 0.65))
	last.add_child(gap(26)); last.add_child(button("tamat", "Kembali ke judul", func() -> void: home_asked.emit())); last.visible = true; thumbs(); last.modulate.a = 0.0; create_tween().tween_property(last, "modulate:a", 1.0, 1.6); buttons["tamat/Kembali ke judul"].grab_focus()
func book_page() -> void:      # "Catatan": what he knows so far
	full(notebook)
	notebook.color = Color.TRANSPARENT
	notebook.mouse_filter = Control.MOUSE_FILTER_STOP
	notebook.hide()
	page.add_child(notebook)
	var journal_title := text("Catatan",48,Look.DISPLAY)
	journal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	notebook.add_child(journal_title)
	var close := Button.new()
	close.name = "Kembali"
	close.text = "Kembali"
	close.pressed.connect(close_journal)
	close.custom_minimum_size = Vector2(158,56)
	notebook.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 14
	notebook.add_child(scroll)
	notebook_text = text("",23,body)
	notebook_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notebook_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	notebook_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notebook_text.add_theme_constant_override("line_spacing",9)
	notebook_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(notebook_text)
	notebook.resized.connect(func() -> void:
		var width := minf(notebook.size.x*0.75,1050.0)
		var x := (notebook.size.x-width)*0.5
		journal_title.position = Vector2(x,notebook.size.y*0.095)
		close.position = Vector2(x+width-158,notebook.size.y*0.10)
		scroll.position = Vector2(x,notebook.size.y*0.24)
		scroll.size = Vector2(width,notebook.size.y*0.67))
	notebook.visibility_changed.connect(func() -> void: scroll.scroll_vertical = 0)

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
	if speaking and chunks.size() > 1: update_chunk()
	captions.modulate.a = move_toward(captions.modulate.a, 1.0 if speaking else 0.0, dt * 6.0)
	var free := not (page_open or speaking or film.visible or cinematic or fade > 0.45)
	kept_t -= dt
	kept.modulate.a = move_toward(kept.modulate.a, 0.85 if free and kept_t > 0.0 else 0.0, dt * 3.0)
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
	if menu.visible or sheet.visible or puzzle.visible: return
	if not awake and (title.visible or chooser.visible or settings.visible):
		# Warm-up returns before tick, so no shader preparation shots leak into the title.
		fade_to = 0.0
		fade_rate = 0.94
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
