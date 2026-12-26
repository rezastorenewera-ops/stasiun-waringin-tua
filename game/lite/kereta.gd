extends "res://lite/dunia_lampu.gd"
## KA 63 on its way: four carriages that stand still while the land, the rain and the lamps beside the track go by. And the people in it.
@export var crowd: Dictionary = {}; @export var crowd_mats: Dictionary = {}; @export var necks: Dictionary = {}; @export var people: Array = []
var speed := 14.0; var speed_to := 14.0; var pull := 1.6      # metres a second; how hard it changes
var gone := 0.0; var beacon := 1e9; var beacon_in := 6.0; var beacon_side := 1.0
var bridge := 0.0                          # metres to the broken end of the bridge; 0: not in sight
var sway := Vector3.ZERO; var jolt := 0.0  # what the camera feels
var heads: Array = []                      # [group, place in the group, base, neck, bowed, turned towards the player: 0..1, own mood, carriage, where the head is, where it is going]
var watching := false; var hide := {}      # everybody looks at the player; kinds of people who are not there (seat 63 for the last scene)
func born() -> void:
	night = Vector4(0.026, 0.038, 0.058, 0.0); near_lamps = ["tiga1", "tiga2", "depan", "dapur", "kondektur", "kamar4", "kabin", "mesin"]; strength = {"sorot": 3.2, "mesin": 0.7, "kabin": 0.55, "tiga1": 0.42, "tiga2": 0.42, "depan": 0.55, "dapur": 0.6, "kondektur": 0.5, "kamar4": 0.6}; tones = {"sorot": Color(1.0, 0.93, 0.80), "mesin": Color(1.0, 0.50, 0.30)}; steady = {"sorot": true}
	for n in ["tiga1", "tiga2", "depan", "kondektur", "kabin", "mesin", "sorot"]: lamp(n, true, true)
	seat_all()
func seat_all() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 63; var lists := {}; var men := ["peci", "topi", "pemuda", "peci", "pemuda"]; var women := ["kerudung", "sanggul", "nenek", "kerudung"]
	for i in people.size():
		var p: Array = people[i]; var k: String = p[5]
		if k == "duduk": k = men[rng.randi() % men.size()] if rng.randf() < 0.55 else women[rng.randi() % women.size()]
		elif k == "berdiri": k = ["b_peci", "b_kerudung", "b_pemuda"][rng.randi() % 3]
		if not lists.has([k, p[4]]): lists[[k, p[4]]] = []
		lists[[k, p[4]]].append(i)
	for key in lists:
		var k: String = key[0]; var L: Array = lists[key]; var mm := {"near": 0, "who": []}; mm.n = L.size(); groups.append(mm)
		for part in ["badan", "kepala"]:      # far away: light; the few close by: every fold, eyes; and one outline for the flashlight's shadow
			for d in ["badan", "dekat", "bayang"]:
				var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = d != "bayang"; m.use_colors = d != "bayang"; m.mesh = load(crowd["%s.%s%s" % [k, part, "_d" if d == "dekat" else ""]]["bayang" if d == "bayang" else "badan"]); m.instance_count = L.size(); var mi := MultiMeshInstance3D.new(); mi.multimesh = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.name = "Orang_%s_%s_%s_%s" % [k, key[1], part, d]
				if d != "bayang": mi.material_override = look_of(key[1], part)
				else: mi.layers = 1 << 19
				$Station.add_child(mi); mm[part + d] = m
		for j in L.size():
			var p: Array = people[L[j]]; var s := rng.randf_range(0.94, 1.04) * (0.95 if k in ["kerudung", "sanggul", "nenek", "b_kerudung"] else 1.0); var b := Transform3D(Basis(Vector3.UP, deg_to_rad(float(p[3]) + rng.randf_range(-5.0, 5.0))).scaled(Vector3.ONE * s), Vector3(p[0], p[2], -p[1])); var c: Color = CLOTHES[rng.randi() % CLOTHES.size()]; c = c * rng.randf_range(0.7, 1.15); c.a = ([0.0, 1.0, 2.0, 3.0][rng.randi() % 4] + 0.1 + 0.8 * rng.randf()) * 0.25
			mm["badanbayang"].set_instance_transform(j, b); mm.who.append([b, c, Transform3D(), -1, false])      # base, colours, head, slot, close by
			for part in ["badanbadan", "badandekat", "kepalabadan", "kepaladekat"]: mm[part].set_instance_color(j, Color.WHITE)      # OpenGL multiplies the vertex colours by this, and leaves it at zero
			var n: Array = necks[k]; heads.append([mm, j, b, Vector3(n[0], n[2], -n[1]), rng.randf_range(-0.62, -0.34) if not k.begins_with("b_") else rng.randf_range(-0.45, -0.2), 0.0, rng.randf(), key[1], Vector2.ZERO, Vector2.ZERO]); if k == "masinis": heads[-1][4] = -0.72
		sort(mm)
	turn_heads(Vector3.ZERO, 0.0)
var groups: Array = []; var skins := {}
func look_of(z: String, part: String) -> ShaderMaterial:
	var k := z + part; if not skins.has(k): skins[k] = (crowd_mats[z] as ShaderMaterial).duplicate(); skins[k].set_shader_parameter("head_of", 1.0 if part == "kepala" else 0.0)
	return skins[k]
func sort(g: Dictionary) -> void:      # hand everybody a place in the light or in the detailed set
	var n := [0, 0]
	for w in g.who: var l := 1 if w[4] else 0; var d: String = "dekat" if w[4] else "badan"; w[3] = n[l]; n[l] += 1; for part in ["badan", "kepala"]: g[part + d].set_instance_custom_data(w[3], w[1]); g[part + d].set_instance_transform(w[3], w[0] if part == "badan" else w[2])
	for part in ["badan", "kepala"]: g[part + "badan"].visible_instance_count = n[0]; g[part + "dekat"].visible_instance_count = n[1]
const CLOSE := 3.6; const MOST := 6; var sort_in := 0.0
func who_is_near(cam: Camera3D) -> void:
	var at := cam.global_position; var ahead := -cam.global_basis.z; var list := []
	for g in groups:
		for i in g.who.size(): var w: Array = g.who[i]; var q: Vector3 = (w[0] as Transform3D).origin + Vector3.UP * 0.5 - at; var d := q.length() - (0.35 if w[4] else 0.0); if d < CLOSE and (d < 1.0 or q.dot(ahead) > 0.1): list.append([d, w])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); list.resize(mini(list.size(), MOST)); var now := list.map(func(a: Array) -> Array: return a[1])
	for g in groups:
		var other := false
		for w in g.who:
			var c := false
			for x in now: if is_same(x, w): c = true
			if c != w[4]: w[4] = c; other = true
		if other: sort(g)
const CLOTHES := [Color(1.0, 0.92, 0.78), Color(0.55, 0.62, 0.72), Color(0.72, 0.45, 0.34), Color(0.48, 0.52, 0.36), Color(0.85, 0.80, 0.70), Color(0.62, 0.40, 0.45), Color(0.38, 0.40, 0.44), Color(0.92, 0.78, 0.50)]
func turn_heads(to: Vector3, k: float, only := "") -> void:      # k: 0 bowed, 1 looking at a point; done in the dark
	for h in heads:
		if only != "" and h[7] != only: continue
		h[5] = k; var b: Transform3D = h[2]; var neck: Vector3 = b * (h[3] as Vector3); var want := Vector2(sin(h[6] * 40.0) * 0.12, h[4])
		if k > 0.0: var d: Vector3 = b.basis.orthonormalized().inverse() * (to + Vector3.UP * 1.45 - neck); want = want.lerp(Vector2(clampf(atan2(-d.x, -d.z), -1.45, 1.45), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.6)), k)
		set_head(h, want)
func ease_heads(dt: float, player: Node3D) -> void:      # those who look at him go on looking, a little late
	turn_n += 1; var here := place_of(player.global_position)
	for i in heads.size():
		var h: Array = heads[i]; if h[5] <= 0.0 or h[7] != here: continue
		var close_: bool = h[0].who[h[1]][4]; if not close_ and (i + turn_n) % 4 != 0: continue
		var b: Transform3D = h[2]; var d: Vector3 = b.basis.orthonormalized().inverse() * (player.global_position + Vector3.UP * 1.45 - b * (h[3] as Vector3)); var want := Vector2(clampf(atan2(-d.x, -d.z), -1.45, 1.45), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.6)); var was: Vector2 = h[8]
		if absf(want.x) > 1.4 and absf(want.x - was.x) > 1.6: continue      # he went round behind: the neck does not
		var now := was.lerp(want, 1.0 - exp(-dt * (1.0 if close_ else 4.0) * (0.9 + h[6]))); if now.distance_to(was) > 0.0015: set_head(h, now)
var turn_n := 0
func set_head(h: Array, want: Vector2) -> void: h[8] = want; var b: Transform3D = h[2]; var t := Transform3D(b.basis * Basis(Vector3.UP, want.x) * Basis(Vector3.RIGHT, want.y), b * (h[3] as Vector3)); h[0]["kepalabayang"].set_instance_transform(h[1], t); var w: Array = h[0].who[h[1]]; w[2] = t; h[0]["kepaladekat" if w[4] else "kepalabadan"].set_instance_transform(w[3], t)
func place_of(p: Vector3) -> String: return "tiga" if p.z > -14.05 else "makan" if p.z > -31.05 else "satu" if p.z > -48.05 else "loko"
func inside(q: Vector3) -> float: return 1.0 if q.z > -57.2 else 0.0
func under(q: Vector3) -> String: return "dry" if q.z < -48.0 else "kayu"
func dark(seconds: float) -> void: black = seconds      # the current is gone for a moment; bulbs come back in fits
var black := -1.0
func blink(seconds := 0.13) -> void: wink = seconds
var wink := -1.0
func tick(dt: float, cam: Camera3D, player: Node3D) -> void:
	time += dt; var master: Node3D = get_parent().get_node("StationMaster"); walk_in(dt, player, master); swing_doors(dt)
	black = maxf(black - dt, -1.0); wink = maxf(wink - dt, -1.0); var want := 0.0 if black > 0.0 or wink > 0.0 else 1.0 if black > -0.9 or black <= -1.0 else 1.0; dim = move_toward(dim, want, dt / (0.05 if want < dim else 0.10))
	speed = move_toward(speed, speed_to, pull * dt); gone += speed * dt; if bridge > 0.0: bridge = maxf(bridge - speed * dt, 0.001); prop("jembatan").position.z = -57.0 - bridge
	# a lamp beside the track now and then; its light runs through the carriage
	beacon_in -= dt * speed / 14.0; if beacon_in < 0.0: beacon_in = randf_range(11.0, 21.0); beacon = -72.0; beacon_side = -beacon_side
	if beacon < 40.0: beacon += speed * dt
	RenderingServer.global_shader_parameter_set("train", Vector4(fmod(gone, 4000.0), beacon, 1.0 if beacon < 38.0 and bridge <= 0.0 else 0.0, beacon_side))
	var v := speed / 14.0; var joint := fmod(gone, 12.6); jolt = maxf(jolt - dt * 6.0, 0.0); if joint < speed * dt: jolt = 0.6 * v
	sway = Vector3(sin(time * 1.9) * 0.0045 + sin(time * 0.77) * 0.0060, sin(time * 5.3) * 0.0016 + jolt * 0.0022 * sin(time * 60.0), sin(time * 1.33 + 1.0) * 0.0065) * v
	RenderingServer.global_shader_parameter_set("alive", Vector4(time, sway.z * 1.5, jolt * v, 1.0 if heads.size() > 0 and heads[0][5] > 0.5 else 0.0)); ease_heads(dt, player); sort_in -= dt; if sort_in < 0.0: sort_in = 0.2; who_is_near(cam)
	for n in ["gantungan_kiri", "gantungan_kanan"]: prop(n).rotation.z = (sin(time * 1.9 + 0.6) * 0.055 + sin(time * 0.77 + 0.4) * 0.05 + jolt * 0.02) * v
	lamps(dt); light_and_shadow(player, master); rooms(cam)
func rooms(cam: Camera3D) -> void:      # carriages behind a closed door are not drawn
	var c := place_of(cam.global_position); var i := zones.find(c); var next := {"tiga": "pintu_tiga", "makan": "pintu_makan", "satu": "pintu_satu"}; var show := {c: true, "luar": true}
	for z in next: if swing[next[z]][0] > 0.01: var a: int = zones.find(z); if a == i or a + 1 == i: show[z] = true; show[zones[a + 1]] = true
	for z in zones: ($Station.get_node(String(z).capitalize()) as Node3D).visible = show.has(z)
	for m in $Station.get_children(): if m is MultiMeshInstance3D: m.visible = show.has(String(m.name).split("_")[-3])
	for p in $Props.get_children(): if not p.has_meta("rumah"): p.set_meta("rumah", place_of(p.position + Vector3(0, 0, 0.12)))
	for h in $Halos.get_children(): h.visible = show.has(place_of(h.position))
