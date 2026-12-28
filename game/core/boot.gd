extends Control
## First page: opens the picture the player chose. The film's picture needs Vulkan, the light one OpenGL, and the engine can only hold one of them,
## so a change means opening the program once more. Whatever goes wrong with Vulkan, the light picture always works.
const Settings = preload("res://core/settings.gd"); const Gpu = preload("res://core/gpu.gd")
const FILM := "res://core/main.tscn"; const LIGHT := "res://lite/main.tscn"
const Look = preload("res://ui/look.gd")
var path := ""
var t := 0.0
var skip := false
var failed := false
var fade := 0.0
func _ready() -> void:
	Settings.read(); var test := Settings.testing(); path = LIGHT if Settings.lite() else FILM
	if test: get_tree().change_scene_to_file.call_deferred(path); return
	DisplayServer.mouse_set_mode(DisplayServer.MOUSE_MODE_HIDDEN)
	resized.connect(queue_redraw)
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
func _input(event: InputEvent) -> void:
	if t > 0.7 and event.is_pressed() and (event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton):
		skip = true
		get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if Settings.testing(): return
	t += dt
	var status := ResourceLoader.load_threaded_get_status(path)
	if status in [ResourceLoader.THREAD_LOAD_FAILED,ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
		failed = true
		set_process(false)
	elif status == ResourceLoader.THREAD_LOAD_LOADED and (skip or t >= 4.8):
		fade += dt
		if fade >= 0.42:
			set_process(false)
			get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(path))
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("080807"))
	var scale_by := minf(size.x/1180.0,size.y/660.0)
	draw_set_transform(size*0.5,0,Vector2.ONE*scale_by)
	var a := 1.0 if failed else smoothstep(0,0.55,t)*(1.0-smoothstep(0,0.4,fade))
	var ivory := Color(Look.TEXT,a)
	var muted := Color(Look.AMBER,a*0.68)
	var heading := "Data tidak lengkap" if failed else "Peringatan"
	var lines := ["Game tidak bisa dimuat.","Periksa berkas instalasi."] if failed else ["Game ini mengandung kilatan cahaya,","suara keras, dan kejutan mendadak."]
	draw_string(Look.DISPLAY,Vector2(-500,-37),heading,HORIZONTAL_ALIGNMENT_CENTER,1000,50,ivory)
	for i in lines.size():
		draw_string(Look.BODY,Vector2(-500,25+i*39),lines[i],HORIZONTAL_ALIGNMENT_CENTER,1000,26,Color(ivory,a*0.84))
	if failed: return
	# A three-lamp signal remains alive on devices still loading the station.
	for i in 3:
		var level := 0.26+0.68*pow(maxf(0,cos(3.1*t-i*1.5)),3)
		draw_circle(Vector2((i-1)*15,222),3.0,Color(muted,muted.a*level),true,-1,true)
