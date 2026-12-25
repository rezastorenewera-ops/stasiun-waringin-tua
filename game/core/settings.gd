extends RefCounted
## Picture quality, mouse and volume. Kept in user://settings.cfg
const FILE := "user://settings.cfg"
const NAMES := ["Sinematik", "Seimbang", "Ringan"]
const HINT := ["Persis seperti videonya", "Hampir sama, untuk kartu grafis menengah", "Untuk kartu grafis lama; detail sedikit lebih lembut"]
static var quality := 0          # 0 = exactly the film's picture
static var mouse := 1.0
static var volume := 1.0
static var show_fps := true
static var window := false

static func read() -> void:
	var c := ConfigFile.new()
	if c.load(FILE) != OK: return
	quality = clampi(int(c.get_value("gambar", "kualitas", quality)), 0, 2); window = bool(c.get_value("gambar", "jendela", window)); show_fps = bool(c.get_value("gambar", "fps", show_fps)); mouse = clampf(float(c.get_value("kontrol", "mouse", mouse)), 0.2, 3.0); volume = clampf(float(c.get_value("suara", "volume", volume)), 0.0, 1.0)
static func write() -> void:
	var c := ConfigFile.new(); c.set_value("gambar", "kualitas", quality); c.set_value("gambar", "jendela", window); c.set_value("gambar", "fps", show_fps); c.set_value("kontrol", "mouse", mouse); c.set_value("suara", "volume", volume); c.save(FILE)

static func apply(root: Window, station: Node3D) -> void:
	# FSR 2 also supplies the anti-aliasing: at scale 1.0 every pixel is drawn, and it only gathers them over time
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2; root.scaling_3d_scale = [1.0, 0.77, 0.59][quality]; root.fsr_sharpness = 0.6; root.use_debanding = true
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_HIGH, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_LOW][quality])
	root.positional_shadow_atlas_size = [8192, 8192, 4096][quality]
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_HIGH, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_LOW][quality], true, 0.5, 2, 50, 300)
	RenderingServer.environment_set_ssil_quality([RenderingServer.ENV_SSIL_QUALITY_MEDIUM, RenderingServer.ENV_SSIL_QUALITY_LOW, RenderingServer.ENV_SSIL_QUALITY_VERY_LOW][quality], true, 0.5, 4, 50, 300)
	station.mirror_scale = [0.5, 0.5, 0.34][quality]; AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().is_empty(): root.mode = Window.MODE_WINDOWED if window else Window.MODE_FULLSCREEN

static func actions() -> void:
	var keys := {"maju": [KEY_W, KEY_UP], "mundur": [KEY_S, KEY_DOWN], "kiri": [KEY_A, KEY_LEFT], "kanan": [KEY_D, KEY_RIGHT], "cepat": [KEY_SHIFT], "senter": [KEY_F], "jeda": [KEY_ESCAPE, KEY_P], "fps": [KEY_F3], "mulai": [KEY_ENTER, KEY_SPACE]}
	for a in keys:
		if not InputMap.has_action(a): InputMap.add_action(a, 0.18)
		for k in keys[a]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
	for x in [["kiri", JOY_AXIS_LEFT_X, -1.0], ["kanan", JOY_AXIS_LEFT_X, 1.0], ["maju", JOY_AXIS_LEFT_Y, -1.0], ["mundur", JOY_AXIS_LEFT_Y, 1.0], ["lihat_kiri", JOY_AXIS_RIGHT_X, -1.0], ["lihat_kanan", JOY_AXIS_RIGHT_X, 1.0], ["lihat_atas", JOY_AXIS_RIGHT_Y, -1.0], ["lihat_bawah", JOY_AXIS_RIGHT_Y, 1.0], ["cepat", JOY_AXIS_TRIGGER_LEFT, 1.0]]:
		if not InputMap.has_action(x[0]): InputMap.add_action(x[0], 0.18)
		var e := InputEventJoypadMotion.new(); e.axis = x[1]; e.axis_value = x[2]; InputMap.action_add_event(x[0], e)
	for x in [["senter", JOY_BUTTON_Y], ["jeda", JOY_BUTTON_START], ["mulai", JOY_BUTTON_A]]: var e := InputEventJoypadButton.new(); e.button_index = x[1]; InputMap.action_add_event(x[0], e)
	var m := InputEventMouseButton.new(); m.button_index = MOUSE_BUTTON_RIGHT; InputMap.action_add_event("senter", m)
