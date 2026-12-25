extends Node3D
## Runs the game: reads the controls, then moves explorer, camera, station and sound in that order, once per drawn frame.
const Settings = preload("res://core/settings.gd"); const Curves = preload("res://core/curves.gd")
@onready var player = $Player
@onready var cam = $Camera3D
@onready var station = $Station
@onready var master = $StationMaster
@onready var sound = $Sound
@onready var hud = $Hud
enum {TITLE, PLAY, PAUSED}
var state := TITLE
var look := Vector2.ZERO
var told := {}
var lost := -1.0            # seconds since the light failed in front of him
var auto: Node = null       # a test at the controls

func _ready() -> void:
	Settings.read(); Settings.actions(); Settings.apply(get_window(), station); sound.setup(player, station, master); cam.snap(player.global_position, player.rotation.y)
	hud.began.connect(begin); hud.resumed.connect(func() -> void: pause(false)); hud.quality_changed.connect(func() -> void: Settings.apply(get_window(), station); Settings.write()); hud.quit_asked.connect(leave); Input.joy_connection_changed.connect(func(_d: int, on: bool) -> void: if not on and state == PLAY: pause(true))
	get_tree().auto_accept_quit = false; frame(0.0); var a := OS.get_cmdline_user_args()
	if a.size() > 0 and ResourceLoader.exists("res://tests/%s.gd" % a[0]): auto = load("res://tests/%s.gd" % a[0]).new(); auto.game = self; add_child(auto)
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: leave()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == PLAY and auto == null: pause(true)
func leave() -> void: Settings.write(); get_tree().quit()
func begin() -> void:
	if state != TITLE: return
	state = PLAY; hud.title.visible = false; hud.veil(0.0, 2.6); player.control = true; if auto == null: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func pause(on: bool) -> void: state = PAUSED if on else PLAY; hud.pause(on); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED; if not on: Settings.write()
func _unhandled_input(e: InputEvent) -> void:
	if auto: return
	if state == TITLE and (e.is_action_pressed("mulai") or (e is InputEventMouseButton and e.pressed)): begin()
	elif e.is_action_pressed("fps"): Settings.show_fps = not Settings.show_fps
	elif e.is_action_pressed("jeda") and state != TITLE: pause(state == PLAY)
	elif state == PLAY and e is InputEventMouseMotion: look += e.screen_relative * 0.0019 * Settings.mouse
	elif state == PLAY and e.is_action_pressed("senter"): player.toggle_torch()
func _process(dt: float) -> void:
	if auto: return
	hud.count(dt); dt = minf(dt, 0.1)
	if state == PLAY:
		var stick := Vector2(Input.get_axis("lihat_kiri", "lihat_kanan"), Input.get_axis("lihat_atas", "lihat_bawah")); look += stick * stick.length() * dt * Vector2(2.6, 1.8); player.wish = Input.get_vector("kiri", "kanan", "mundur", "maju"); player.brisk = Input.is_action_pressed("cepat")
	else: player.wish = Vector2.ZERO
	frame(0.0 if state == PAUSED else dt); hud.tick(dt, player.arm if state == PLAY else 0.0)
func frame(dt: float) -> void:      # everything that happens between two pictures
	cam.turn(look); look = Vector2.ZERO; player.cam_yaw = cam.yaw; player.cam_pitch = cam.pitch; player.aim_at = cam.aim_point if cam.aim_point != Vector3.ZERO else player.global_position + Vector3(0, 1.3, -8)
	player.tick(dt); cam.tick(dt, player, player.torch_up, player.walk); if state != PAUSED and dt > 0.0: story(dt)
	master.tick(dt, player); station.tick(dt, cam, player); sound.tick(dt, cam)
func once(k: String) -> bool:
	if told.has(k): return false
	told[k] = true; return true
func story(dt: float) -> void:
	if state == TITLE: return
	var p: Vector3 = player.global_position; var inside := p.z < -2.6
	if station.time > 3.0 and once("jalan"): hud.say("W A S D untuk berjalan, mouse untuk melihat", 7.0)
	if p.z > 12.9 and cam.yaw != 0.0 and absf(cam.yaw) > 2.2 and once("gerbang"): sound.at("gate_rattle", Vector3(0.55, 1.1, 14.9), -4.0); hud.say("Gerbangnya terantai.", 4.0)
	if p.z < 0.9 and once("lampu"): station.fail_door()
	if p.z < -0.2 and not player.torch_up and station.door_t > 6.6 and once("senter"): hud.say("F untuk senter", 6.0)
	var near: float = p.distance_to(master.global_position); var want := 0.0
	if master.visible and inside: want = 0.45 + 0.55 * smoothstep(8.0, 4.0, near)
	sound.dread = move_toward(sound.dread, want, dt * (0.22 if want > sound.dread else 2.5))
	# come too close and the light goes; when it is back, he is not
	if master.visible and near < 4.1 and lost < 0.0:
		lost = 0.0; if player.lit: player.fail(Curves.CELL)
	if lost >= 0.0 and master.visible:
		lost += dt
		if lost > (Curves.CELL_DEAD - Curves.CELL[0][0]) + 0.75: master.leave(); sound.flat("breath_4", -10.0)
