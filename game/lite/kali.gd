extends "res://lite/dunia_lampu.gd"
## Kali Lawang in the storm: the engine with its lamp, the hut, the switch and the broken bridge. And KA 63, once it rolls again.
@export var crowd: Dictionary = {}; @export var crowd_mats: Dictionary = {}; @export var necks: Dictionary = {}; @export var people: Array = []
const SWITCH := 10.0; const BEND := 17.0; const LAND := -28.0      # where the siding begins, how tight it is; where the bridge begins
var gone := 0.0; var speed := 0.0; var speed_to := 0.0; var pull := 0.45; var thrown := false      # metres KA 63 has rolled; the switch lies to the siding
var third: Node3D = null; var windows := 0.0; var windows_to := 0.0; var beam_k := 0.0
func born() -> void:
	night = Vector4(0.030, 0.043, 0.064, 0.0); near_lamps = ["gardu", "lentera", "sorot"]; strength = {"sorot": 3.0, "gardu": 0.55, "lentera": 0.55}; tones = {"sorot": Color(1.0, 0.93, 0.80)}; steady = {"sorot": true}; storm = true; flash_in = 6.0; seat_all()
func seat_all() -> void:      # who sits at the windows on the side one sees
	crowd_mats.luar.set_shader_parameter("floor_y", 1.25)
	var rng := RandomNumberGenerator.new(); rng.seed = 63; var kinds := ["peci", "kerudung", "topi", "sanggul", "pemuda", "nenek"]; var lists := {}; var n := 0
	for r in 11: for x in [0.98, 0.50]: var k: String = kinds[rng.randi() % kinds.size()]; lists[k] = lists.get(k, []) + [Vector3(x, 1.67, 1.45 + 0.81 * r)]; n += 1
	for k in lists: for q in ["badan", "kepala"]:
		var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.use_colors = true; m.mesh = load(crowd["%s.%s" % [k, q]].badan); m.instance_count = lists[k].size(); var mi := MultiMeshInstance3D.new(); mi.multimesh = m; mi.name = "Orang_%s_%s" % [k, q]; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.material_override = crowd_mats["luar"]; prop("gerbong").add_child(mi); mi.visible = false
		for i in lists[k].size(): var at: Vector3 = lists[k][i]; var c := Color.from_hsv(rng.randf(), 0.2, 0.7, 0.25 * (rng.randi() % 4 + 0.1 + 0.8 * rng.randf())); m.set_instance_custom_data(i, c); m.set_instance_color(i, Color.WHITE); m.set_instance_transform(i, Transform3D(Basis(), at + (Vector3(necks[k][0], necks[k][2], -necks[k][1]) if q == "kepala" else Vector3.ZERO)))
func place_of(p: Vector3) -> String: return "gardu" if absf(p.x - 5.6) < 1.36 and absf(p.z + 15.0) < 1.56 else "luar"
func inside(q: Vector3) -> float: return 1.0 if place_of(q) == "gardu" else 0.0
func under(q: Vector3) -> String: return "kayu" if q.z < LAND or place_of(q) == "gardu" else "batu" if absf(q.x) < 1.9 else "wet"
func track(d: float) -> Vector3:      # d metres in front of where the engine stood
	if d <= SWITCH or not thrown: return Vector3(0, 0, -d)
	var s := d - SWITCH; var a := minf(s / BEND, PI / 2.0); return Vector3(-BEND + BEND * cos(a) - maxf(s - BEND * PI / 2.0, 0.0), 0, -SWITCH - BEND * sin(a))
func vehicle(n: String, d: float, a: float, b: float) -> void: var f := track(d - a); var r := track(d - b); var w := (f - r).normalized(); var q := prop(n); q.position = f + w * a; q.rotation = Vector3(0, atan2(-w.x, -w.z), 0)
func put_train(d: float) -> void: gone = d; vehicle("loko", d, 2.3, 8.3); vehicle("gerbong", d - 11.1, 2.05, 9.15)
func roll(on: bool) -> void: speed_to = 7.5 if on else 0.0; windows_to = 1.0 if on else windows_to
func blink(seconds := 0.17) -> void: wink = seconds
var wink := -1.0
func third_man(m: Node3D) -> void: third = m
func tick(dt: float, cam: Camera3D, player: Node3D) -> void:
	time += dt; RenderingServer.global_shader_parameter_set("alive", Vector4(time, 0, 0, 0)); var master: Node3D = get_parent().get_node("StationMaster"); walk_in(dt, player, master); swing_doors(dt)
	if third: if folk.size() < 3: meet(third)
	if third and folk.size() > 2: breathe(folk[2], third.global_position, dt)
	wink = maxf(wink - dt, -1.0); dim = move_toward(dim, 0.0 if wink > 0.0 else 1.0, dt / (0.05 if wink > 0.0 else 0.10)); speed = move_toward(speed, speed_to, pull * dt); if speed > 0.0: put_train(gone + speed * dt)
	windows = move_toward(windows, windows_to, dt * 0.8); beam_k = windows; var l: Node3D = prop("loko"); var at := l.to_global(Vector3(0, 1.55, -0.12)); RenderingServer.global_shader_parameter_set("train", Vector4(at.x, at.z, l.rotation.y, beam_k)); for m in prop("gerbong").get_children(): if m is MultiMeshInstance3D: m.visible = windows > 0.01
	lamps(dt); if glow.has("bola_jendela"): glow.bola_jendela.set_shader_parameter("energy", 0.62 * windows); glow.bola_jendela.set_shader_parameter("colour", Color(1.0, 0.66, 0.34))
	if beam_k > 0.0: glow.bola_sorot.set_shader_parameter("energy", 22.0 * beam_k); glow.bola_sorot.set_shader_parameter("colour", tones.sorot); halo.L_sorot_0.set_shader_parameter("energy", 0.32 * beam_k); $Halos/L_sorot_0.global_position = at
	light_and_shadow(player, master)
