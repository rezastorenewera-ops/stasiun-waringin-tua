extends Node3D
## Runs the game: reads the controls, then moves explorer, camera, station and sound in that order, once per drawn frame.
const Settings = preload("res://core/settings.gd"); const Curves = preload("res://core/curves.gd")
@onready var player = $Player
@onready var cam = $Camera3D
@onready var station = $Station
@onready var master = $StationMaster
@onready var sound = $Sound
@onready var hud = $Hud
const Story = preload("res://core/bab.gd")
const SCENES := {1: "res://lite/main.tscn", 2: "res://lite/bab2.tscn", 3: "res://lite/bab3.tscn", 4: "res://lite/penutup.tscn", 5: "res://lite/buruk.tscn"}; const TALES := {1: "res://core/chapter.gd", 2: "res://core/bab2.gd", 3: "res://core/bab3.gd", 4: "res://core/penutup.gd", 5: "res://core/buruk.gd"}
const Book = preload("res://core/warisan.gd")
@export var part := 1
static var stay := false       # a test looks at where the way would lead, without going there
static var arriving := {}    # on the way from one chapter to the next: {carry, resume}
var chapter: Node = null     # the story, where the station has all its rooms
const KEEP := "user://lanjut.cfg"      # where the player stood when the game reopens itself in another graphics mode
enum {TITLE, PLAY, PAUSED, COMING}
var state := TITLE
var look := Vector2.ZERO
var told := {}
var lost := -1.0            # seconds since the light failed in front of him
var elapsed := 0.0
var alive := 0.0
var auto: Node = null       # a test at the controls

func _enter_tree() -> void:
	if Book.AREAS.has(arriving.get("to",0)): part = arriving.to
	get_node("Hud").resumable = Story.saved(Settings.testing()) > 0 and not Settings.testing(); get_node("Hud").finished_once = Settings.recall("tamat", false) and part == 1
func _ready() -> void:
	Settings.read(); Settings.actions(); if Settings.lite(): Settings.quality = Settings.LITE
	elif Settings.quality == Settings.LITE: Settings.quality = 3 if not Settings.testing() else 0      # opened by hand with the other renderer
	hud.style_captions(); Settings.buses(); sound.setup(player, station, master); Settings.place(get_window()); Settings.apply(get_window(), station); get_window().size_changed.connect(func() -> void: Settings.rescale(get_window())); cam.snap(player.global_position, player.rotation.y); pointer(true)
	hud.map_asked.connect(toggle_map)
	hud.buttons["jeda/Peta"].visible = "places" in station and not station.places.is_empty()
	hud.buttons["jeda/Catatan"].visible = hud.buttons["jeda/Peta"].visible
	hud.began.connect(begin); hud.resumed.connect(func() -> void: pause(false)); hud.changed.connect(retune); hud.restart_wanted.connect(func() -> void: note_down(); Settings.restart(get_tree())); hud.quit_asked.connect(leave); Input.joy_connection_changed.connect(func(_d: int, on: bool) -> void: if not on and state == PLAY: pause(true))
	if Settings.touch: hud.touch.pressed.connect(tapped)
	if "places" in station and not station.places.is_empty(): chapter = load("res://core/arsip.gd").new(part) if Book.AREAS.has(part) else load(TALES[part]).new(); add_child(chapter); chapter.setup(self); hud.resume_asked.connect(carry_on); hud.journal_asked.connect(func() -> void: hud.journal(chapter.journal())); hud.closed.connect(chapter.use); hud.home_asked.connect(func() -> void: home()); hud.chapter_asked.connect(func(n: int) -> void: if n == 1: begin() else: go(n, {"charge": 0.7}))
	get_tree().auto_accept_quit = false; if not arriving.is_empty(): state = COMING; hud.arrive(); pointer(false)
	frame(0.0); var a := OS.get_cmdline_user_args()
	if a.is_empty() and part == 1: take_up()
	if part == 1 and state == TITLE and arriving.is_empty(): sound.menu_music(true)
	if a.size() > 0 and ResourceLoader.exists("res://tests/%s.gd" % a[0]): auto = load("res://tests/%s.gd" % a[0]).new(); auto.game = self; add_child(auto)
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: leave()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and auto == null:
		if state == PLAY: pause(true)
		elif is_node_ready(): sound.freeze(true)
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED] and auto == null:
		if is_node_ready() and state != PAUSED and not leaving: sound.freeze(false)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST: back()      # Android's own back gesture
func go(n: int, carry := {}, resume := false) -> void: arriving = {"carry": carry, "resume": resume, "to": n, "elapsed": elapsed}; if not stay: get_tree().change_scene_to_file.call_deferred(SCENES[Book.AREAS.get(n,n)])
func home() -> void: arriving = {}; get_tree().change_scene_to_file.call_deferred(SCENES[1])
func arrive() -> void:      # the next chapter begins behind the black picture
	var a := arriving; elapsed = a.get("elapsed",0.0); arriving = {}; state = PLAY; player.control = true; if auto == null: pointer(false)
	hud.awake = true; if a.get("resume", false) and chapter.resume(): hud.veil(0.0, 2.0)
	else: chapter.carried = a.get("carry", {}); chapter.begin()
	frame(0.0)
var leaving := false
func leave() -> void:
	if leaving: return
	leaving = true
	if chapter: chapter.suspend()
	hud.hide()
	Settings.write()
	Settings.remember("film_dibuka", false)
	set_process(false)
	set_process_unhandled_input(false)
	sound.stop_all()
	# Give the audio mixer a chance to release pending playback buffers.
	# Fixed-frame tests can finish dozens of frames inside a single mix.
	var until := Time.get_ticks_msec() + 180
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
	# Let the scene release its resources while the renderer and mixer
	# are still running. The timer belongs to the tree, not this scene.
	var tree := get_tree()
	tree.create_timer(0.08,true,false,true).timeout.connect(tree.quit)
	tree.unload_current_scene.call_deferred()
func retune(what: String) -> void:      # only what the setting touches, so a slider moves without hitches
	match what:
		"master", "ambience", "music", "effects", "suara": Settings.sound()
		"teks","subtitle","baseline": hud.style_captions()
		"bright": station.brightness(Settings.bright)
		"mouse", "stick", "invert", "tombol", "show_fps", "swipe", "shake", "buzz": pass
		"thumb", "kontrol": hud.touch.queue_redraw(); hud.place_dialogue()
		"layar", "grafis": Settings.place(get_window()); Settings.apply(get_window(), station)
		_: Settings.apply(get_window(), station)
# ---- the game reopens itself for another renderer: put everything back where it was
func note_down() -> void:
	if state == TITLE: return
	var c := ConfigFile.new(); if chapter: c.set_value("main", "lanjut", true); c.save(KEEP); return      # the last checkpoint knows everything
	for k in STAY: c.set_value("main", k[0] + "." + k[1], get(k[0]).get(k[1]) if k[0] != "game" else get(k[1]))
	c.save(KEEP)
const STAY := [["player", "position"], ["player", "yaw"], ["player", "torch_up"], ["player", "lit"], ["cam", "yaw"], ["cam", "pitch"], ["station", "time"], ["station", "door_t"], ["station", "door_level"], ["master", "visible"], ["master", "seen"], ["game", "told"], ["game", "lost"]]
func take_up() -> void:
	var c := ConfigFile.new(); if c.load(KEEP) != OK: return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KEEP))
	if c.has_section_key("main", "lanjut"):
		if chapter and Story.saved(Settings.testing()) > 0: carry_on()
		return
	for k in STAY: (get(k[0]) if k[0] != "game" else self).set(k[1], c.get_value("main", k[0] + "." + k[1]))
	var y: float = cam.yaw; var t: float = cam.pitch; player.rotation.y = player.yaw; cam.snap(player.global_position, y); cam.pitch = t; if player.torch_up: player.arm = 1.0; player.settle = 1.0; player.power = 1.0; player.lit = true; cam.aim_w = 1.0
	begin(); hud.fade = 0.0; hud.fade_to = 0.0; frame(0.0); pause(true)
func begin() -> void:
	if state != TITLE: return
	sound.menu_music(false)
	state = PLAY; hud.start(); player.control = true; if auto == null: pointer(false)
	if chapter and not carrying: chapter.begin()
var carrying := false
func carry_on() -> void:
	var n := Story.saved(Settings.testing()); if n != part and n > 0: go(n, {}, true); return
	carrying = true; begin(); if not chapter.resume(): chapter.begin()      # a damaged file: the chapter starts over instead of a night without a story
	frame(0.0)
func pause(on: bool) -> void:
	if on == (state == PAUSED): return
	state = PAUSED if on else PLAY
	look = Vector2.ZERO
	cam.owed = 0.0
	sound.freeze(on)
	if on and chapter: chapter.suspend()
	hud.pause(on)
	pointer(on or hud.puzzle.visible)
	if not on:
		direct_map = false
		Settings.write()
func pointer(on: bool) -> void: if not Settings.touch: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
var direct_map := false
func toggle_map() -> void:
	if not chapter or hud.settings.visible or hud.notebook.visible: return
	if state == PLAY:
		if chapter.reading or not chapter.leaves.is_empty() or hud.last.visible or chapter.film >= 0.0: return
		pause(true)
		direct_map = true
		hud.pause_view.show_map(true)
	elif state == PAUSED:
		if hud.pause_view.expanded:
			hud.pause_view.show_map(false)
			if direct_map: pause(false)
			else: hud.buttons["jeda/Peta"].grab_focus()
			direct_map = false
		else:
			direct_map = false
			hud.pause_view.show_map(true)

func back() -> void:
	if state == PAUSED and hud.pause_view.expanded: toggle_map()
	elif hud.notebook.visible: hud.close_journal()
	elif hud.settings.visible: hud.settings.step_back()
	elif hud.chooser.visible: hud.choose(false)
	elif hud.last.visible: home()
	elif state == PLAY and chapter and chapter.reading: chapter.close()
	elif state in [PLAY, PAUSED]: pause(state == PLAY)
	elif state == TITLE: leave()
func tapped(what: String) -> void:      # a button on the glass
	if state != PLAY: return
	match what:
		"senter":
			if player.control: player.toggle_torch(); Settings.hum(18, 0.35)
		"aksi": if chapter: chapter.use(); Settings.hum(18, 0.35)
		"umpan": if part >= 6: chapter.lure()
		"kocok": player.shake(); Settings.hum(120, 0.5)
		"peta": toggle_map()
		"jeda": pause(true)
func _unhandled_input(e: InputEvent) -> void:
	if auto: return
	if e.is_action_pressed("fps"): Settings.show_fps = not Settings.show_fps
	elif e.is_action_pressed("peta"): toggle_map()
	elif (e.is_action_pressed("jeda") or (state == PAUSED and e.is_action_pressed("ui_cancel"))) and state in [PLAY, PAUSED]: back()
	elif state == PLAY and e is InputEventMouseMotion and not Settings.touch: look += e.screen_relative * 0.0019 * Settings.mouse * Vector2(1, -1 if Settings.invert else 1)
	elif state == PLAY and e.is_action_pressed("senter") and player.control: player.toggle_torch()
	elif state == PLAY and part >= 6 and e.is_action_pressed("umpan"): chapter.lure()
	elif state == PLAY and e.is_action_pressed("aksi") and chapter: chapter.use()
	elif state == PLAY and player.control and e.is_action_pressed("kocok"): player.shake()
func _process(dt: float) -> void:
	if auto: return
	hud.count(dt)
	if state == PLAY and not hud.last.visible: elapsed += minf(dt,1.0)
	if state == PLAY and not (chapter and (chapter.reading or not chapter.leaves.is_empty())):
		Settings.watch(dt, get_window())
	if alive < 6.0: alive += minf(dt, 0.1); if alive >= 6.0: Settings.remember("film_dibuka", false)      # the picture runs: this mode is safe to open again
	dt = minf(dt, 0.1)
	if state == PLAY:
		var stick := Vector2(Input.get_axis("lihat_kiri", "lihat_kanan"), Input.get_axis("lihat_atas", "lihat_bawah")); look += stick * stick.length() * dt * Vector2(2.6, -1.8 if Settings.invert else 1.8) * Settings.stick; player.wish = Input.get_vector("kiri", "kanan", "mundur", "maju"); player.brisk = Input.is_action_pressed("cepat")
		if Settings.touch:
			var t = hud.touch; look += t.take() * Vector2(3.4, -3.4 if Settings.invert else 3.4) * Settings.swipe * (0.78 if player.torch_up else 1.0)
			if t.walk != Vector2.ZERO: player.wish = t.walk; player.brisk = t.brisk
			t.lit = player.lit; t.charge = player.charge if player.draining else 1.0; t.shown.kocok = player.draining and player.charge < 0.16; t.tick(dt)
			if player.control and Settings.shake and t.shown.kocok: var g := Input.get_accelerometer(); jolt = lerpf(jolt, (g - gravity).length(), 0.3); gravity = gravity.lerp(g, 0.1); if jolt > 11.0: jolt = 0.0; player.shake()
		hud.charge = player.charge; hud.cell_a = move_toward(hud.cell_a, 1.0 if player.draining and player.torch_up else 0.0, dt * 2.0)
	else: player.wish = Vector2.ZERO
	if state in [TITLE, COMING] and Settings.lite() and warm < warm_at().size() * 2: warm_up(dt); return
	if state == COMING: arrive(); return
	if state == PAUSED or (chapter and chapter.reading): look = Vector2.ZERO      # nothing at all moves, not even a camera that was still on its way
	else: frame(dt)
	hud.cinematic = chapter != null and chapter.locked
	hud.quiet = chapter != null and chapter.film >= 0.0; hud.tick(dt, player.arm if state == PLAY else 0.0)
# behind the black title the camera visits every kind of surface once with the flashlight on, so that no shader is compiled in the middle of play
const WARM := [[Vector3(7.4, 1.5, 4.0), 0.0], [Vector3(5.2, 1.5, 11.0), 0.6], [Vector3(1.2, 1.5, -15.4), -0.7], [Vector3(-7.9, 1.8, -3.0), 0.0], [Vector3(0.6, 1.5, 7.0), 0.0], [Vector3(-1.4, 1.5, 2.0), 1.4], [Vector3(0.6, 1.5, -3.4), 0.0], [Vector3(2.0, 1.5, -12.0), 3.0], [Vector3(0.6, 1.5, 6.0), 3.1]]
func warm_at() -> Array: return WARM if Book.AREAS.get(part,part) == 1 else chapter.WARM_AT
var warm := 0; var jolt := 0.0; var gravity := Vector3.ZERO
func warm_up(dt: float) -> void:
	player.lit = true; frame(dt); var w: Array = warm_at()[warm / 2]; cam.global_transform = Transform3D(Basis(Vector3.UP, w[1]), w[0]); station.tick(0.0, cam, player); warm += 1
	if warm >= warm_at().size() * 2: player.lit = false; player.power = 0.0; player.light_up(0.0); cam.snap(player.global_position, player.yaw)
func frame(dt: float) -> void:      # everything that happens between two pictures
	# A scripted shot owns the lens. Discard any unfinished swipe, including
	# the part queued while the character was catching up to the camera.
	if not cam.post.is_empty() or (chapter and (player.at_phone or chapter.reading or not chapter.leaves.is_empty() or not is_nan(chapter.look_to))):
		cam.owed = 0.0
	else:
		cam.follow(look, player.yaw, not is_nan(player.face_to))
	look = Vector2.ZERO
	player.cam_yaw = cam.yaw; player.cam_pitch = cam.pitch; player.aim_at = cam.aim_point if cam.aim_point != Vector3.ZERO else player.global_position + Vector3(0, 1.3, -8)
	var ahead: Vector3 = -cam.global_basis.z; player.aim_at += ahead * maxf(2.0 - (player.aim_at - player.global_position - Vector3.UP * 1.3).dot(ahead), 0.0)      # up against a wall the point lies beside him: he looks past it, not back at it
	if player.receiver:
		var down: Vector3 = player.global_position + Basis(Vector3.UP,player.yaw) * Vector3(0.4,0.08,-1.5)
		player.aim_at = player.aim_at.lerp(down, smoothstep(0.0,0.45,player.lift))
	if chapter and player.at_phone and chapter.hold == "gagang":
		chapter.approach_phone(dt)
	player.tick(dt)
	var was_filming: bool = not cam.post.is_empty()
	cam.tick(dt,player,player.torch_up,player.walk)
	if state != PAUSED and dt > 0.0:
		if chapter == null: story(dt)
		elif state == PLAY: chapter.tick(dt)
	if not cam.post.is_empty():
		cam.film_frame()
	elif was_filming:
		# A cut back must test the current shoulder against the current walls.
		cam.tick(0.0,player,player.torch_up,player.walk)
	if chapter and chapter.reading: return
	master.tick(dt, player, cam); station.tick(dt, cam, player); sound.tick(dt, cam)
func once(k: String) -> bool:
	if told.has(k): return false
	told[k] = true; return true
func story(dt: float) -> void:
	if state in [TITLE, COMING]: return
	var p: Vector3 = player.global_position; var inside := p.z < -2.6
	if p.z > 12.9 and cam.yaw != 0.0 and absf(cam.yaw) > 2.2 and once("gerbang"): sound.at("gate_rattle", Vector3(0.55, 1.1, 14.9), -4.0); hud.say("Gerbangnya dirantai.", 4.0)
	if p.z < 0.9 and once("lampu"): station.fail_door()
	if player.torch_up: hud.unsay("senter")
	var near: float = p.distance_to(master.global_position); var want := 0.0
	if master.visible and inside: want = 0.45 + 0.55 * smoothstep(8.0, 4.0, near)
	sound.dread = move_toward(sound.dread, want, dt * (0.22 if want > sound.dread else 2.5))
	# come too close and the light goes; when it is back, he is not
	if master.visible and near < 4.1 and lost < 0.0:
		lost = 0.0; if player.lit: player.fail(Curves.CELL)
	if lost >= 0.0 and master.visible:
		lost += dt
		if lost > (Curves.CELL_DEAD - Curves.CELL[0][0]) + 0.75: master.leave(); sound.flat("breath_4", -10.0)
