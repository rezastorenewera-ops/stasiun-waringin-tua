extends Control
## First page: opens the picture the player chose. The film's picture needs Vulkan, the light one OpenGL, and the engine can only hold one of them,
## so a change means opening the program once more. Whatever goes wrong with Vulkan, the light picture always works.
const Settings = preload("res://core/settings.gd"); const Gpu = preload("res://core/gpu.gd")
const FILM := "res://core/main.tscn"; const LIGHT := "res://lite/main.tscn"
var path := ""; var label: Label; var t := 0.0
func _ready() -> void:
	Settings.read(); var test := Settings.testing(); path = LIGHT if Settings.lite() else FILM
	if test: get_tree().change_scene_to_file.call_deferred(path); return
	label = Label.new()
	DisplayServer.mouse_set_mode(DisplayServer.MOUSE_MODE_HIDDEN); label.text = "Memuat"; label.add_theme_font_override("font", load("res://ui/fonts/Inter-Regular.otf")); label.add_theme_color_override("font_color", Color(0.9, 0.92, 0.93, 0.6)); label.set_anchors_and_offsets_preset(PRESET_CENTER); label.grow_horizontal = GROW_DIRECTION_BOTH; label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; add_child(label)
	if OS.has_feature("mobile") or not ResourceLoader.exists(FILM): Settings.quality = Settings.LITE; path = LIGHT; ResourceLoader.load_threaded_request(path); return      # one picture there, made for it
	if not Settings.window: get_window().mode = Window.MODE_FULLSCREEN
	if not Settings.chosen:
		var g := Gpu.suggest(); Settings.quality = g[0]; Settings.write(); Settings.remember("dipilih_untuk", g[1])
	if Settings.recall("film_dibuka", false) and Settings.quality != Settings.LITE:      # the film's picture was being opened when the program last stopped
		Settings.quality = Settings.LITE; Settings.write(); Settings.remember("pesan", "Mode sebelumnya gagal dibuka, jadi sekarang dipakai Sangat Rendah.")
	Settings.remember("film_dibuka", false)
	if Settings.lite() != (Settings.quality == Settings.LITE):
		if not Settings.recall("sudah_ulang", false): Settings.remember("sudah_ulang", true); Settings.restart(get_tree()); return
		# asked for Vulkan and still got OpenGL
		if Settings.lite(): Settings.quality = Settings.LITE; Settings.write(); Settings.remember("pesan", "Vulkan tidak tersedia di komputer ini, jadi dipakai mode Sangat Rendah.")
		else: Settings.quality = 3
	Settings.remember("sudah_ulang", false); if not Settings.lite(): Settings.remember("film_dibuka", true)
	Settings.note = Settings.recall("pesan", ""); Settings.remember("pesan", "")
	if Settings.note == "" and Settings.recall("dipilih_untuk", "") != "": Settings.note = "Grafis %s dipilih otomatis untuk %s. Bisa diganti di Pengaturan." % [Settings.MODES[Settings.quality], Settings.recall("dipilih_untuk", "")]; Settings.remember("dipilih_untuk", "")
	ResourceLoader.load_threaded_request(path)
func _process(dt: float) -> void:
	if label == null: return
	t += dt; label.add_theme_font_size_override("font_size", maxi(int(size.y / 1080.0 * (36.0 if Settings.touch else 24.0)), 14)); label.text = "Memuat" + ".".repeat(int(t * 2.0) % 4)
	match ResourceLoader.load_threaded_get_status(path):
		ResourceLoader.THREAD_LOAD_LOADED: get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(path)); set_process(false)
		ResourceLoader.THREAD_LOAD_FAILED: label.text = "Data game tidak lengkap. Pasang ulang gamenya."; set_process(false)
