extends ColorRect
## The settings window: four tabs, mouse, keyboard or gamepad. Every change is felt at once; only a change of renderer asks first.
signal closed; signal changed(what: String); signal restart_wanted
const Settings = preload("res://core/settings.gd"); const Look = preload("res://ui/look.gd"); const Switch = preload("res://ui/switch_button.gd")
const TABS := [["grafis", "Grafis"], ["suara", "Suara"], ["kontrol", "Kontrol"], ["teks","Teks"]]
var frame := PanelContainer.new(); var tabs := {}; var pages := {}; var about: Label; var at := "grafis"; var fields := {}; var asking: Control = null; var listening := ""; var key_buttons := {}; var filling := false
func text(s: String, size := 22, c := Look.TEXT) -> Label: var l := Label.new(); l.text = s; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); return l
func _init() -> void: visible = false; color = Color.TRANSPARENT; theme = Look.theme(); mouse_filter = Control.MOUSE_FILTER_STOP
func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(frame)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); frame.add_child(v)
	var head := MarginContainer.new(); for m in [["left", 32], ["right", 18], ["top", 0], ["bottom", 4]]: head.add_theme_constant_override("margin_" + m[0], m[1])
	var tt := text("Pengaturan", 48, Look.TEXT)
	tt.add_theme_font_override("font",Look.DISPLAY)
	head.add_child(tt)
	v.add_child(head)
	var strip := HBoxContainer.new(); strip.add_theme_constant_override("separation", 0); var pad := MarginContainer.new(); pad.add_theme_constant_override("margin_left", 22); pad.add_child(strip); v.add_child(pad); var group := ButtonGroup.new()
	for t in TABS: var b := Button.new(); b.text = t[1]; b.custom_minimum_size = Vector2(153,56); b.theme_type_variation = "Tab"; b.toggle_mode = true; b.button_group = group; b.focus_mode = FOCUS_NONE; b.pressed.connect(open_tab.bind(t[0])); strip.add_child(b); tabs[t[0]] = b
	var rule := ColorRect.new(); rule.color = Color(1,1,1,0.27); rule.custom_minimum_size.y = 1; v.add_child(rule); var body := Control.new(); body.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(body)
	for t in TABS:
		var s := ScrollContainer.new(); s.set_anchors_preset(PRESET_FULL_RECT); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.follow_focus = true; s.scroll_deadzone = 14; var m := MarginContainer.new(); for k in [["left", 32], ["right", 32], ["top", 8], ["bottom", 8]]: m.add_theme_constant_override("margin_" + k[0], k[1])
		m.size_flags_horizontal = SIZE_EXPAND_FILL; var c := VBoxContainer.new(); c.add_theme_constant_override("separation", 2); m.add_child(c); s.add_child(m); body.add_child(s); pages[t[0]] = c
	var rule2 := rule.duplicate(); v.add_child(rule2); var foot := MarginContainer.new(); for k in [["left", 32], ["right", 32], ["top", 10], ["bottom", 4]]: foot.add_theme_constant_override("margin_" + k[0], k[1])
	var fh := HBoxContainer.new(); fh.add_theme_constant_override("separation", 14); about = text("", 18, Look.DIM); about.size_flags_horizontal = SIZE_EXPAND_FILL; about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; about.custom_minimum_size.y = 52; fh.add_child(about)
	for y in [["Bawaan", "Atur ulang", func() -> void: Settings.reset(at); fill(); changed.emit(at)], ["Kembali", "Kembali", close]]: var b := Button.new(); b.name = y[0]; b.text = y[1]; b.custom_minimum_size = Vector2(146,56); b.size_flags_vertical = SIZE_SHRINK_CENTER; b.pressed.connect(y[2]); fh.add_child(b)
	foot.add_child(fh); v.add_child(foot)
	# ---- Grafis
	choice("grafis", "mode", "Mode grafis", "", Settings.PHONE if Settings.touch else Settings.MODES); choice("grafis", "height", "Resolusi", "", []); toggle("grafis", "full", "Layar penuh", "Mati: game berjalan di dalam jendela biasa."); toggle("grafis", "vsync", "Sinkron vertikal (VSync)", "Mencegah gambar terlihat sobek saat bergerak."); choice("grafis", "cap", "Batas FPS", "Membatasi FPS membuat %s lebih dingin dan baterainya lebih awet." % ("HP" if Settings.touch else "laptop"), ["Tanpa batas", "30", "45", "60", "90", "120", "144"])
	slide("grafis", "bright", "Kecerahan", "Atur sampai sudut tergelap masih samar terlihat.", 0.6, 1.6, 100.0, "%"); choice("grafis", "smooth", "Penghalus tepi", "Menghaluskan garis bergerigi. Sedikit lebih berat.", ["Mati", "MSAA 2x", "MSAA 4x"]); toggle("grafis", "steady", "Jaga kelancaran", "Saat FPS rendah, resolusi 3D dan penghalus tepi turun sementara." if Settings.touch else "Resolusi turun sementara saat FPS rendah."); toggle("grafis", "show_fps", "Tampilkan FPS", "Angka di pojok kiri atas." if Settings.touch else "Angka di pojok kiri atas. Tombol cepat: F3.")
	choice("teks","baseline","Posisi dialog","Jarak teks dari tepi bawah layar.",["Rendah","Standar","Lebih tinggi"])
	choice("teks","subtitle","Ukuran dialog","Ukuran nama pembicara dan teks percakapan.",["Kecil","Sedang","Besar"])
	# ---- Suara
	slide("suara", "master", "Volume utama", "Semua suara.", 0.0, 1.0, 100.0, "%"); slide("suara", "ambience", "Suasana", "Hujan, dengung lampu, dan nada tegang.", 0.0, 1.0, 100.0, "%"); slide("suara", "music", "Musik menu", "Peron Malam", 0.0, 1.0, 100.0, "%"); slide("suara", "effects", "Efek", "Langkah kaki, senter, pintu, dan bunyi di sekitarmu.", 0.0, 1.0, 100.0, "%")
	# ---- Kontrol
	slide("kontrol", "swipe", "Kecepatan geser", "Seberapa cepat pandangan berputar saat jempol kanan digeser.", 0.2, 3.0, 100.0, "%"); slide("kontrol", "thumb", "Ukuran tombol", "", 0.8, 1.4, 100.0, "%"); toggle("kontrol", "shake", "Goyang HP untuk mengocok senter", "Mati: pakai tombol kocok di layar."); toggle("kontrol", "buzz", "Getar", "")
	slide("kontrol", "mouse", "Kecepatan mouse", "", 0.2, 3.0, 100.0, "%"); slide("kontrol", "stick", "Kecepatan stik gamepad", "", 0.2, 3.0, 100.0, "%"); toggle("kontrol", "invert", "Balik sumbu vertikal", "Menggeser ke atas berarti melihat ke bawah." if Settings.touch else "Mouse ke atas berarti melihat ke bawah.")
	var h := text("Tombol", 18, Look.DIM); h.custom_minimum_size.y = 46; h.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; pages.kontrol.add_child(h)
	for a in Settings.KEYS: var b := Button.new(); b.custom_minimum_size = Vector2(220, 0); b.pressed.connect(func() -> void: listen(a)); row("kontrol", Settings.KEYS[a][1], "Klik, lalu tekan tombol baru. Kalau tombolnya sudah dipakai, keduanya bertukar.", b); key_buttons[a] = b
	for k in fields: if k in (["full", "vsync", "mouse", "stick"] if Settings.touch else ["swipe", "thumb", "shake", "buzz"]): line(k).visible = false
	if not Settings.touch and not ResourceLoader.exists("res://core/main.tscn"):
		line("mode").visible = false
	if Settings.touch:
		h.visible = false; for b in key_buttons.values(): b.get_parent().get_parent().visible = false
		for c in find_children("*", "Control", true, false): if c is PanelContainer and c != frame or c is OptionButton or c is Button: c.mouse_filter = MOUSE_FILTER_PASS      # so that a thumb on a row can scroll the page
	resized.connect(fit); fit(); open_tab("grafis")
func fit() -> void:
	var width := clampf(size.x*0.64,950.0,1210.0)
	width = minf(width,size.x*0.90)
	var height := minf(920.0,size.y - (54.0 if Settings.touch else 96.0))
	frame.custom_minimum_size = Vector2(width,height)
	frame.size = frame.custom_minimum_size
	frame.position = Vector2(size.x-width-maxf(40.0,(size.x-width)*0.20), (size.y-height)*0.5)
func line(k: String) -> Control: var c: Control = fields[k]; return c.get_parent().get_parent() if not c is HSlider else c.get_parent().get_parent().get_parent()
func row(tab: String, name_: String, help: String, c: Control) -> void:
	var p := PanelContainer.new()
	var pad := Vector4(15,4,10,4)
	var plain := Look.box(Color.TRANSPARENT,0,pad)
	var lit := Look.box(Color(1,1,1,0.115),0,pad)
	lit.border_color = Look.TEXT
	lit.border_width_left = 2
	p.add_theme_stylebox_override("panel", plain); var h := HBoxContainer.new(); var l := text(name_); l.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(l); c.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(c); p.add_child(h); p.custom_minimum_size.y = 58 if Settings.touch else 56; pages[tab].add_child(p); p.set_meta("help", help)
	var show_ := func() -> void: about.text = p.get_meta("help"); p.add_theme_stylebox_override("panel", lit)
	var hide_ := func() -> void: p.add_theme_stylebox_override("panel", plain)
	var f: Control = c if c.focus_mode != FOCUS_NONE else c.get_child(1); f.set_meta("row", p); f.focus_entered.connect(show_); f.focus_exited.connect(hide_); p.mouse_entered.connect(show_); p.mouse_exited.connect(hide_)
func choice(tab: String, key: String, name_: String, help: String, items: Array) -> void:
	var o := OptionButton.new(); o.custom_minimum_size = Vector2(366,46); o.alignment = HORIZONTAL_ALIGNMENT_RIGHT; o.fit_to_longest_item = false; for s in items: o.add_item(s)
	o.item_selected.connect(func(i: int) -> void: if not filling: picked(key, i)); row(tab, name_, help, o); fields[key] = o
func toggle(tab: String, key: String, name_: String, help: String) -> void: var b := Switch.new(); b.toggled.connect(flipped.bind(key)); row(tab, name_, help, b); fields[key] = b
func flipped(on: bool, key: String) -> void:
	if filling: return
	Settings.set_value("window" if key == "full" else key, not on if key == "full" else on); fill(); changed.emit("layar" if key == "full" else key)
func slide(tab: String, key: String, name_: String, help: String, lo: float, hi: float, times: float, unit: String) -> void:
	var h := HBoxContainer.new(); h.focus_mode = FOCUS_NONE; h.add_theme_constant_override("separation", 16); var n := text("", 20, Look.DIM); n.custom_minimum_size.x = 70; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = 0.05; s.custom_minimum_size = Vector2(300, 48 if Settings.touch else 40); h.add_child(n); h.add_child(s)
	s.value_changed.connect(func(v: float) -> void:
		n.text = "%d%s" % [roundi(v * times), unit]
		if not filling: Settings.set_value(key, v); changed.emit(key))
	row(tab, name_, help, h); fields[key] = s
func fill() -> void:      # show what is set now
	filling = true; var q: OptionButton = fields.mode; q.select(Settings.phone if Settings.touch else Settings.quality); q.get_parent().get_parent().set_meta("help", Settings.PHONE_ABOUT[Settings.phone] if Settings.touch else Settings.ABOUT[Settings.quality]); var light := Settings.quality == Settings.LITE
	var r: OptionButton = fields.height; r.clear(); var a := Settings.auto_size(); r.add_item("%s (%d × %d)" % ["Otomatis" if light or Settings.window else "Sesuai layar", a.x, a.y]); r.set_item_metadata(0, 0); var sel := 0
	for v in Settings.sizes(): r.add_item("%d × %d" % [v.x, v.y]); r.set_item_metadata(r.item_count - 1, v.y); if v.y == Settings.height: sel = r.item_count - 1
	r.select(sel); r.get_parent().get_parent().set_meta("help", "Ukuran jendela game." if Settings.window else "Gambar 3D dibuat sebesar ini lalu dipaskan ke layar. Tulisan tetap tajam. Makin kecil, makin ringan.")
	fields.full.button_pressed = not Settings.window; for k in ["vsync", "steady", "show_fps", "invert", "shake", "buzz"]: fields[k].button_pressed = Settings.get_value(k)
	fields.baseline.select(Settings.baseline); fields.subtitle.select(Settings.subtitle); fields.cap.select(maxi(Settings.CAPS.find(Settings.cap), 0)); fields.smooth.select(Settings.smooth)
	for k in ["bright", "master", "ambience", "music", "effects", "mouse", "stick", "swipe", "thumb"]: var s: HSlider = fields[k]; s.set_value_no_signal(Settings.get_value(k)); s.value_changed.emit(s.value)
	for k in ["smooth", "steady"]: fields[k].get_parent().get_parent().visible = light      # the other modes have both built in
	for b in key_buttons: key_buttons[b].text = Settings.key_name(b)
	for k in fields: if fields[k] is Button: fields[k].queue_redraw()
	filling = false
func picked(key: String, i: int) -> void:
	if key in ["height","cap","smooth"] or (Settings.touch and key == "mode"):
		Settings.reset_scale()
	match key:
		"mode" when Settings.touch: Settings.phone = i; Settings.height = 0; Settings.smooth = 1 if i == 0 else 0
		"mode":
			if Settings.method(i) != Settings.method(Settings.quality): ask(i); return
			Settings.quality = i
		"height": Settings.height = fields.height.get_item_metadata(i)
		"cap": Settings.cap = Settings.CAPS[i]
		"smooth": Settings.smooth = i
		"subtitle": Settings.subtitle = i
		"baseline": Settings.baseline = i
	fill(); about.text = fields[key].get_parent().get_parent().get_meta("help"); changed.emit("layar" if key == "height" else key)
func open_tab(t: String) -> void:
	at = t; for k in pages: pages[k].get_parent().get_parent().visible = k == t; tabs[k].set_pressed_no_signal(k == t)
	if visible: var f := first(pages[t]); f.grab_focus(); about.text = f.get_meta("row").get_meta("help") if f.has_meta("row") else ""
func first(c: Node) -> Control:
	for x in c.find_children("*", "Control", true, false): if x.focus_mode == FOCUS_ALL and x.is_visible_in_tree() and (x is BaseButton or x is Slider): return x
	return find_child("Kembali", true, false)
func open() -> void: visible = true; fill(); open_tab("grafis")
func close() -> void:
	stop_listening()
	if asking: drop()
	visible = false; Settings.write(); closed.emit()
func step_back() -> void:
	if asking: drop()
	else: close()
# ---- a change of renderer
func ask(q: int) -> void:
	filling = true; fields.mode.select(Settings.quality); filling = false; asking = ColorRect.new(); asking.color = Color(0, 0, 0, 0.6); asking.set_anchors_preset(PRESET_FULL_RECT); add_child(asking); var cc := CenterContainer.new(); cc.set_anchors_preset(PRESET_FULL_RECT); asking.add_child(cc)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Look.box(Color(0.04,0.04,0.04,0.91), 0, Vector4(34, 28, 34, 28), Color(1, 1, 1, 0.16))); p.custom_minimum_size.x = 620; cc.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 16); p.add_child(v); v.add_child(text("Buka ulang game?", 28, Color.WHITE))
	var l := text("Mode %s memakai mesin gambar yang berbeda, jadi game perlu dibuka ulang sebentar. Posisimu di dalam game tetap." % Settings.MODES[q], 20, Color(0.86, 0.88, 0.89, 0.75)); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 540; v.add_child(l)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_END; h.add_theme_constant_override("separation", 12); v.add_child(h); var n := Button.new(); n.name = "Batal"; n.text = "Batal"; n.pressed.connect(drop); h.add_child(n); var y := Button.new(); y.name = "Ulang"; y.text = "Buka ulang"; y.pressed.connect(func() -> void: Settings.quality = q; Settings.height = 0; Settings.write(); restart_wanted.emit()); h.add_child(y); y.grab_focus()
func drop() -> void: asking.queue_free(); asking = null; fields.mode.grab_focus()
# ---- keys
func listen(a: String) -> void: stop_listening(); listening = a; key_buttons[a].text = "Tekan tombol..."
func stop_listening() -> void: if listening != "": key_buttons[listening].text = Settings.key_name(listening); listening = ""
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if listening != "":
		if e is InputEventKey and e.pressed and not e.echo:
			var a := listening; listening = ""; get_viewport().set_input_as_handled()
			if e.physical_keycode != KEY_F3 and not (e.physical_keycode == KEY_ESCAPE and a != "jeda"): Settings.bind(a, e.physical_keycode)
			fill(); changed.emit("tombol")
		elif e is InputEventMouseButton and e.pressed: stop_listening(); get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("ui_cancel"): get_viewport().set_input_as_handled(); step_back()
	elif asking == null and e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_Q, KEY_E]:
		var index := 0
		for i in TABS.size():
			if TABS[i][0] == at: index = i
		open_tab(TABS[posmod(index + (1 if e.keycode == KEY_E else -1), TABS.size())][0])
		get_viewport().set_input_as_handled()
	elif asking == null and e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		var n := 0; for i in TABS.size(): if TABS[i][0] == at: n = i
		open_tab(TABS[posmod(n + (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), TABS.size())][0])
