extends RefCounted
## Everything the player can set. Kept in user://settings.cfg
const FILE := "user://settings.cfg"
const ENGINE := "user://mesin.cfg"       # read by the engine itself at start (project setting application/config/project_settings_override): which renderer to open
const LITE := 4
const MODES := ["Sinematik", "Tinggi", "Sedang", "Rendah", "Sangat Rendah"]
const ABOUT := ["Persis seperti videonya. Untuk kartu grafis kencang.", "Hampir tidak bisa dibedakan dari Sinematik, tapi jauh lebih ringan.", "Kabut dan pantulan sedikit lebih lembut.", "Untuk kartu grafis lama yang masih mendukung Vulkan.", "Untuk grafis bawaan (Intel HD dan sejenisnya). Cahaya stasiun sudah dihitung sebelumnya, jadi sangat ringan."]
const PHONE := ["Tinggi", "Sedang", "Hemat"]; const PHONE_LINES := [1080, 800, 600]
const PHONE_ABOUT := ["Paling tajam, tepi dihaluskan. Untuk HP yang kencang.", "Ketajaman dan kelancaran seimbang. Untuk kebanyakan HP kelas menengah.", "Paling ringan dan paling hemat baterai. Cahayanya tetap sama."]
const CAPS := [0, 30, 45, 60, 90, 120, 144]
const HEIGHTS := [2160, 1600, 1440, 1200, 1080, 1050, 900, 800, 768, 720, 600, 540, 480]
const KEYS := {"maju": [KEY_W, "Maju"], "mundur": [KEY_S, "Mundur"], "kiri": [KEY_A, "Kiri"], "kanan": [KEY_D, "Kanan"], "cepat": [KEY_SHIFT, "Jalan cepat"], "senter": [KEY_F, "Senter"], "aksi": [KEY_E, "Aksi: ambil, buka, baca"], "kocok": [KEY_R, "Kocok senter"], "umpan": [KEY_Q, "Lempar umpan"], "peta": [KEY_M, "Peta"], "jeda": [KEY_ESCAPE, "Menu jeda"]}
const FIRST := {"phone": 1, "height": 0, "window": false, "vsync": true, "cap": 0, "bright": 1.0, "show_fps": false, "subtitle": 1, "baseline": 1, "steady": true, "smooth": 0, "master": 1.0, "ambience": 1.0, "music": 1.0, "effects": 1.0, "mouse": 1.0, "stick": 1.0, "invert": false, "swipe": 1.0, "thumb": 1.0, "buzz": true, "shake": true}
static var quality := LITE
static var chosen := false          # false until a mode has been picked, by the player or for the graphics card
static var note := ""               # something to tell on the title page
static var height := 0              # lines of the 3D picture; 0 = as many as suit the mode
static var window := false
static var vsync := true
static var cap := 0
static var bright := 1.0
static var show_fps := false
static var subtitle := 1
static var baseline := 1
static var steady := true           # light mode: give up resolution before smoothness
static var smooth := 0              # light mode: multisampling 0 / 2x / 4x
static var master := 1.0
static var ambience := 1.0
static var music := 1.0
static var paused_audio := false  # runtime only, never written to settings
static var effects := 1.0
static var mouse := 1.0
static var stick := 1.0
static var invert := false
static var touch := OS.has_feature("mobile") or OS.get_environment("SENTUH") == "1"      # thumbs instead of keys. SENTUH=1 tries it on a computer
static var phone := 1               # one of PHONE
static var swipe := 1.0
static var thumb := 1.0             # size of the buttons
static var buzz := true
static var shake := true            # shaking the phone shakes the flashlight
static var keys := {}               # action -> physical key, where it differs from KEYS
static var ease := 1.0              # what "steady" has taken off the resolution

static func read() -> void:
	if touch: cap = 60; smooth = 0
	var c := ConfigFile.new(); if c.load(FILE) != OK: return
	phone = clampi(int(c.get_value("gambar", "hp", phone)), 0, 2); swipe = clampf(float(c.get_value("kontrol", "geser", swipe)), 0.2, 3.0); thumb = clampf(float(c.get_value("kontrol", "ukuran", thumb)), 0.8, 1.4); buzz = bool(c.get_value("kontrol", "getar", buzz)); shake = bool(c.get_value("kontrol", "goyang", shake))
	baseline = clampi(int(c.get_value("teks","posisi",1)),0,2)
	subtitle = clampi(int(c.get_value("teks","ukuran",1)),0,2)
	chosen = c.has_section_key("gambar", "mode"); quality = clampi(int(c.get_value("gambar", "mode", LITE)), 0, LITE)
	height = maxi(int(c.get_value("gambar", "tinggi", 0)), 0); window = bool(c.get_value("gambar", "jendela", window)); vsync = bool(c.get_value("gambar", "vsync", vsync)); cap = int(c.get_value("gambar", "batas_fps", cap)); cap = cap if cap in CAPS else 0; bright = clampf(float(c.get_value("gambar", "terang", bright)), 0.6, 1.6); show_fps = bool(c.get_value("gambar", "fps", show_fps)); steady = bool(c.get_value("gambar", "jaga_lancar", steady)); smooth = clampi(int(c.get_value("gambar", "penghalus", smooth)), 0, 2)
	master = clampf(float(c.get_value("suara", "utama", master)), 0.0, 1.0); ambience = clampf(float(c.get_value("suara", "suasana", ambience)), 0.0, 1.0); music = clampf(float(c.get_value("suara", "musik", music)), 0.0, 1.0); effects = clampf(float(c.get_value("suara", "efek", effects)), 0.0, 1.0)
	mouse = clampf(float(c.get_value("kontrol", "mouse", mouse)), 0.2, 3.0); stick = clampf(float(c.get_value("kontrol", "stik", stick)), 0.2, 3.0); invert = bool(c.get_value("kontrol", "balik", invert)); keys = {}
	for a in KEYS:
		var k := int(c.get_value("tombol", a, 0)); if k > 0: keys[a] = k
static func write() -> void:
	var c := ConfigFile.new(); c.load(FILE); c.set_value("gambar", "mode", quality); c.set_value("gambar", "tinggi", height); c.set_value("gambar", "jendela", window); c.set_value("gambar", "vsync", vsync); c.set_value("gambar", "batas_fps", cap); c.set_value("gambar", "terang", bright); c.set_value("gambar", "fps", show_fps); c.set_value("gambar", "jaga_lancar", steady); c.set_value("gambar", "penghalus", smooth)
	c.set_value("teks","ukuran",subtitle)
	c.set_value("teks","posisi",baseline)
	c.set_value("suara", "utama", master); c.set_value("suara", "suasana", ambience); c.set_value("suara", "musik", music); c.set_value("suara", "efek", effects); c.set_value("kontrol", "mouse", mouse); c.set_value("kontrol", "stik", stick); c.set_value("kontrol", "balik", invert)
	c.set_value("gambar", "hp", phone); c.set_value("kontrol", "geser", swipe); c.set_value("kontrol", "ukuran", thumb); c.set_value("kontrol", "getar", buzz); c.set_value("kontrol", "goyang", shake)
	if c.has_section("tombol"): c.erase_section("tombol")
	for a in keys: c.set_value("tombol", a, keys[a])
	c.save(FILE)
static func remember(key: String, v: Variant) -> void: var c := ConfigFile.new(); c.load(FILE); c.set_value("mulai", key, v); c.save(FILE)      # notes of the start-up page to itself
static func recall(key: String, v: Variant) -> Variant: var c := ConfigFile.new(); c.load(FILE); return c.get_value("mulai", key, v)

# ---- the two pictures
static func lite() -> bool: return RenderingServer.get_current_rendering_method() == "gl_compatibility"
static func method(q: int) -> String: return "gl_compatibility" if q == LITE else "forward_plus"
static func restart(tree: SceneTree) -> void:      # the renderer is fixed for as long as the program runs
	var c := ConfigFile.new(); c.set_value("rendering", "renderer/rendering_method", method(quality)); c.set_value("rendering", "renderer/rendering_method.template", method(quality)); c.save(ENGINE)
	OS.set_restart_on_exit(true, PackedStringArray() if OS.has_feature("template") else PackedStringArray(["--path", ProjectSettings.globalize_path("res://")])); tree.quit()

# ---- picture
static func testing() -> bool: return DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().is_empty()
static func mode_name() -> String: return PHONE[phone] if touch else MODES[quality]
static func lines() -> int: return PHONE_LINES[phone] if touch else 720      # of the light picture, when the player has not picked a number
static func screen() -> Vector2i:
	if touch and DisplayServer.get_name() != "headless": return DisplayServer.window_get_size()
	return DisplayServer.screen_get_size(DisplayServer.window_get_current_screen()) if DisplayServer.get_name() != "headless" else Vector2i(1920, 1080)
static func sizes() -> Array[Vector2i]:      # what the resolution list offers; full screen keeps the shape of the screen
	var s := screen(); var a: Array[Vector2i] = []
	for h in [1080, 900, 800, 720, 600, 540, 480] if touch else HEIGHTS:
		var v := Vector2i(roundi(h * 16.0 / 9.0 / 2.0) * 2, h) if window else Vector2i(roundi(float(h) * s.x / s.y / 2.0) * 2, h)
		if h < s.y and v.x < s.x or (h == s.y and not window): a.append(v)
	return a
static func auto_size() -> Vector2i:
	var s := screen()
	if window: s = Vector2i(1280, 720) if s.y <= 1080 else Vector2i(1920, 1080)
	return Vector2i(roundi(float(lines()) * s.x / s.y / 2.0) * 2, lines()) if quality == LITE and s.y > lines() else s
static func drawn(root: Window) -> Vector2i: return Vector2i(Vector2(root.size) * root.scaling_3d_scale)
static func place(root: Window) -> void:      # full screen or window, and the window's size
	if testing() or OS.has_feature("mobile"): return
	if not window:
		if root.mode != Window.MODE_FULLSCREEN: root.mode = Window.MODE_FULLSCREEN
	else:
		if root.mode != Window.MODE_WINDOWED: root.mode = Window.MODE_WINDOWED
		var h := height if height > 0 else auto_size().y; root.size = Vector2i(roundi(h * 16.0 / 9.0 / 2.0) * 2, h); root.move_to_center()
static func rescale(root: Window) -> void:
	var full := float(maxi(root.size.y, 1)); var want := float(height) if height > 0 else (float(lines()) if quality == LITE else full); var k := clampf(want / full, 0.2, 1.0)
	if lite():
		root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		root.scaling_3d_scale = maxf(k * ease, 0.2)
		# Leave UI and the stored quality preset untouched when the GPU is late.
		var budget := touch and steady and ease <= 0.77
		root.mesh_lod_threshold = (1.25 if budget else 0.9) / root.scaling_3d_scale
		root.msaa_3d = Viewport.MSAA_DISABLED if budget else [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][smooth]
	else: root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2; root.scaling_3d_scale = clampf(k * [1.0, 0.77, 0.67, 0.50, 0.50][quality], 0.25, 1.0)
static func apply(root: Window, station: Node3D) -> void:
	var rs := RenderingServer; Engine.max_fps = cap if cap < 120 or not touch else 0; if not testing(): DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	rescale(root); sound(); station.brightness(bright)
	if lite(): return
	# FSR 2 also supplies the anti-aliasing: at scale 1.0 every pixel is drawn, and it only gathers them over time
	root.fsr_sharpness = 0.6; root.use_debanding = true
	# the softness of the shadows is fixed in project.godot: changing it rebuilds every shader and the picture stands still meanwhile
	var q := mini(quality, 3); root.positional_shadow_atlas_size = [8192, 8192, 4096, 4096][q]; root.mesh_lod_threshold = [1.0, 1.0, 1.5, 2.5][q]
	rs.environment_set_ssao_quality([rs.ENV_SSAO_QUALITY_HIGH, rs.ENV_SSAO_QUALITY_MEDIUM, rs.ENV_SSAO_QUALITY_LOW, rs.ENV_SSAO_QUALITY_VERY_LOW][q], true, 0.5, 2, 50, 300)
	rs.environment_set_ssil_quality([rs.ENV_SSIL_QUALITY_MEDIUM, rs.ENV_SSIL_QUALITY_LOW, rs.ENV_SSIL_QUALITY_VERY_LOW, rs.ENV_SSIL_QUALITY_VERY_LOW][q], true, 0.5, 4, 50, 300)
	rs.environment_set_volumetric_fog_volume_size([96, 96, 80, 64][q], [96, 96, 80, 64][q]); station.detail(q)

# ---- smoothness first (light mode): lower the resolution when the machine cannot keep up, raise it again when it can
static var seen := 0.0; static var frames := 0; static var wait := 3.0; static var before := 0.0; static var calm := 0.0
static var late_frames := 0
static func reset_scale() -> void:
	ease = 1.0
	before = 0.0
	calm = 0.0
	wait = 3.0
	seen = 0.0
	frames = 0
	late_frames = 0

static func watch(dt: float, root: Window) -> void:
	if not lite() or not steady: return
	seen += dt
	frames += 1
	if dt > 1.0 / 24.0: late_frames += 1
	# Don't wait through three seconds of severe stutter on entry. Require
	# a run of slow frames so a single load, shader compile or resume is safe.
	if touch and ease == 1.0 and seen >= 0.80 and frames >= 8 and late_frames * 4 >= frames * 3 and frames / seen < 20.0:
		reset_scale()
		ease = 0.76
		wait = 1.5
		rescale(root)
		return
	if seen < 1.5: return
	var fps := frames / seen
	seen = 0.0
	frames = 0
	late_frames = 0
	wait -= 1.5
	if wait > 0.0: return
	var top := 60.0 if cap == 0 else minf(cap, 60.0); var goal := top * 0.80
	# On low-end phones, a 14 FPS scene can take several reductions to
	# catch up. Do not oscillate between two scales when both are too slow.
	var struggling := touch and fps < minf(24.0,goal)
	if before > 0.0 and not struggling and fps < before * 1.03:
		ease = minf(ease + 0.12, 1.0)
		rescale(root)
		wait = 12.0
		before = 0.0
		return
	before = 0.0
	if fps < goal and ease > 0.60:
		before = fps
		ease = maxf(ease - (0.24 if struggling and ease > 0.88 else 0.12),0.60)
		rescale(root)
		wait = 1.5
		calm = 0.0
	elif fps > top * 0.97 and ease < 1.0:
		calm += 1.5; if calm > 20.0: calm = 0.0; ease = minf(ease + 0.12, 1.0); rescale(root); wait = 3.0
	else: calm = 0.0

static func hum(ms: int, strength := 0.5) -> void: if touch and buzz: Input.vibrate_handheld(ms, strength)

# ---- sound
static func buses() -> void:
	for n in ["Suasana", "Musik", "Efek"]:
		if AudioServer.get_bus_index(n) < 0: AudioServer.add_bus(); var i := AudioServer.bus_count - 1; AudioServer.set_bus_name(i, n); AudioServer.set_bus_send(i, "Master")
static func sound() -> void:
	buses(); for x in [["Master", master], ["Suasana", ambience], ["Musik", music], ["Efek", effects]]: var i := AudioServer.get_bus_index(x[0]); AudioServer.set_bus_volume_db(i, linear_to_db(maxf(x[1] * x[1], 0.0001))); AudioServer.set_bus_mute(i, x[1] <= 0.0 or (i == 0 and paused_audio))

# ---- controls
static func key(a: String) -> int: return keys.get(a, KEYS[a][0])
static func key_name(a: String) -> String:
	var k := key(a); var s := {KEY_ESCAPE: "Esc", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_SPACE: "Spasi", KEY_ENTER: "Enter", KEY_TAB: "Tab", KEY_UP: "Panah atas", KEY_DOWN: "Panah bawah", KEY_LEFT: "Panah kiri", KEY_RIGHT: "Panah kanan"}
	if s.has(k): return s[k]
	var c := DisplayServer.keyboard_get_keycode_from_physical(k as Key) if DisplayServer.get_name() != "headless" else k; return OS.get_keycode_string(c if c != 0 else k)
static func bind(a: String, k: int) -> void:      # a key that is already taken changes places
	var old := key(a)
	for b in KEYS: if b != a and key(b) == k: put(b, old)
	put(a, k); actions()
static func put(a: String, k: int) -> void:
	keys[a] = k; if k == KEYS[a][0]: keys.erase(a)
static func reset(tab: String) -> void:
	for k in {"teks":["subtitle","baseline"], "grafis": ["height", "window", "vsync", "cap", "bright", "show_fps", "steady", "smooth", "phone"], "suara": ["master", "ambience", "music", "effects"], "kontrol": ["mouse", "stick", "invert", "swipe", "thumb", "buzz", "shake"]}[tab]: set_value(k, 60 if k == "cap" and touch else FIRST[k])
	if tab == "kontrol": keys = {}; actions()
static func set_value(k: String, v: Variant) -> void:
	match k:
		"height": height = v
		"window": window = v
		"vsync": vsync = v
		"cap": cap = v
		"bright": bright = v
		"show_fps": show_fps = v
		"subtitle": subtitle = v
		"baseline": baseline = clampi(int(v),0,2)
		"steady": steady = v; reset_scale()
		"smooth": smooth = v
		"master": master = v
		"ambience": ambience = v
		"music": music = v
		"effects": effects = v
		"mouse": mouse = v
		"stick": stick = v
		"invert": invert = v
		"phone": phone = v
		"swipe": swipe = v
		"thumb": thumb = v
		"buzz": buzz = v
		"shake": shake = v
static func get_value(k: String) -> Variant: return {"baseline":baseline,"subtitle":subtitle,"height": height, "window": window, "vsync": vsync, "cap": cap, "bright": bright, "show_fps": show_fps, "steady": steady, "smooth": smooth, "master": master, "ambience": ambience, "music": music, "effects": effects, "mouse": mouse, "stick": stick, "invert": invert, "phone": phone, "swipe": swipe, "thumb": thumb, "buzz": buzz, "shake": shake}[k]
static func actions() -> void:
	var more := {"maju": [KEY_UP], "mundur": [KEY_DOWN], "kiri": [KEY_LEFT], "kanan": [KEY_RIGHT], "jeda": [KEY_P], "fps": [KEY_F3]}
	for a in KEYS.keys() + ["fps", "lihat_kiri", "lihat_kanan", "lihat_atas", "lihat_bawah"]:
		if InputMap.has_action(a): InputMap.action_erase_events(a)
		else: InputMap.add_action(a, 0.18)
		var all: Array = [key(a)] if KEYS.has(a) else []
		for k in more.get(a, []): if not KEYS.keys().any(func(b: String) -> bool: return key(b) == k): all.append(k)
		if a == "jeda" and not KEY_ESCAPE in all and not KEYS.keys().any(func(b: String) -> bool: return key(b) == KEY_ESCAPE): all.append(KEY_ESCAPE)      # there is always a way out
		for k in all: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
	for x in [["kiri", JOY_AXIS_LEFT_X, -1.0], ["kanan", JOY_AXIS_LEFT_X, 1.0], ["maju", JOY_AXIS_LEFT_Y, -1.0], ["mundur", JOY_AXIS_LEFT_Y, 1.0], ["lihat_kiri", JOY_AXIS_RIGHT_X, -1.0], ["lihat_kanan", JOY_AXIS_RIGHT_X, 1.0], ["lihat_atas", JOY_AXIS_RIGHT_Y, -1.0], ["lihat_bawah", JOY_AXIS_RIGHT_Y, 1.0], ["cepat", JOY_AXIS_TRIGGER_LEFT, 1.0]]: var e := InputEventJoypadMotion.new(); e.axis = x[1]; e.axis_value = x[2]; InputMap.action_add_event(x[0], e)
	for x in [["senter", JOY_BUTTON_Y], ["aksi", JOY_BUTTON_A], ["kocok", JOY_BUTTON_X], ["umpan", JOY_BUTTON_RIGHT_STICK], ["peta", JOY_BUTTON_BACK], ["jeda", JOY_BUTTON_START]]: var e := InputEventJoypadButton.new(); e.button_index = x[1]; InputMap.action_add_event(x[0], e)
	var m := InputEventMouseButton.new(); m.button_index = MOUSE_BUTTON_RIGHT; InputMap.action_add_event("senter", m)
