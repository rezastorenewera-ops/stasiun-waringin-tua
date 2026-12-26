extends Node
## Chapter one, from the platform to the last train. Everything that has happened is a mark in `f`; the station is set up from those marks, so a checkpoint is just a copy of them.
const Settings = preload("res://core/settings.gd"); const Curves = preload("res://core/curves.gd"); const Words = preload("res://core/words.gd")
signal finished
var game: Node3D; var player; var station; var master; var sound; var hud; var cam
var live := true
var f := {}                               # what has happened
var kept := {}                            # the last checkpoint
var clock := 0.0
var due: Array = []                       # what is about to happen: [when, what]
var things: Array[Dictionary] = []
var focus := {}
var locked := false                       # a scene is running: no hands, no steps
var reading := false
var goal := ""
var look_to := NAN                        # the camera is being turned
var lever := 16.0
var tension := 0.0; var beat := 0.0; var falling := -1.0; var whistle := false; var film := -1.0; var hold := ""; var crank := -1.0
var spots := {
	"gerbang": [0.6, 13.6], "peron_s": [0.4, 9.6], "peron_m": [0.4, 5.6], "peron_u": [0.5, 1.6], "peron_k": [1.4, 9.7], "tanda": [-1.3, 2.9], "tangga": [-1.15, 7.0], "rel_t": [-3.5, 7.0], "rel_m": [-4.4, 2.4], "rel_a": [-5.1, -2.15], "rel_n": [-4.6, -10.0], "rel_b": [-5.1, -17.75],
	"gerbong_a": [-7.9, -2.15], "gerbong_m": [-7.9, -9.0], "gerbong_n": [-7.9, -14.6], "gerbong_k": [-7.9, -16.0], "gerbong_b": [-7.6, -17.75],
	"ambang": [0.62, -2.3], "hall_s": [1.3, -3.7], "hall_t": [5.7, -3.65], "hall_m": [1.42, -7.6], "hall_u": [1.2, -10.9], "hall_n": [1.15, -13.3], "gudang_p": [1.2, -14.7], "gudang": [1.15, -16.6], "gudang_e": [1.12, -17.9], "gudang_u": [1.35, -18.95], "gudang_m": [3.35, -18.95], "gudang_s": [4.1, -16.1],
	"lorong_u": [7.4, -3.65], "lorong_l": [7.16, -1.9], "lorong_k": [7.16, 0.4], "lorong": [7.45, 2.85], "lorong_s": [7.5, 5.0], "loket": [5.75, 2.85], "loket_m": [4.95, 4.3], "kantor": [7.4, 7.1], "kantor_m": [5.7, 8.15], "kantor_p": [4.5, 8.9], "kantor_b": [4.45, 10.7], "ambang_k": [3.4, 10.55], "luar_k": [2.5, 10.2]}
const LINKS := [["gerbang", "peron_s"], ["peron_s", "peron_m"], ["peron_m", "peron_u"], ["peron_s", "peron_k"], ["peron_k", "peron_m"], ["peron_u", "tanda"], ["peron_m", "tanda"], ["peron_m", "tangga"], ["peron_s", "tangga"], ["tangga", "tanda"], ["tangga", "rel_t", "palang"], ["rel_t", "rel_m"], ["rel_m", "rel_a"], ["rel_a", "rel_n"], ["rel_n", "rel_b"], ["rel_a", "gerbong_a", "pintu_gerbong"], ["gerbong_a", "gerbong_m"], ["gerbong_m", "gerbong_n"], ["gerbong_n", "gerbong_k"], ["gerbong_k", "gerbong_b"], ["gerbong_b", "rel_b"],
	["peron_u", "ambang"], ["ambang", "hall_s"], ["hall_s", "hall_t"], ["hall_s", "hall_m"], ["hall_m", "hall_u"], ["hall_u", "hall_n"], ["hall_n", "gudang_p"], ["gudang_p", "gudang"], ["gudang", "gudang_e"], ["gudang", "gudang_s"], ["gudang_e", "gudang_u"], ["gudang_u", "gudang_m"],
	["hall_t", "lorong_u", "pintu_hall"], ["lorong_u", "lorong_l"], ["lorong_l", "lorong_k"], ["lorong_k", "lorong"], ["lorong", "lorong_s"], ["lorong", "loket", "pintu_loket"], ["loket", "loket_m"], ["lorong_s", "kantor", "pintu_kantor"], ["kantor", "kantor_m"], ["kantor_m", "kantor_p"], ["kantor_p", "kantor_b"], ["kantor_b", "ambang_k"], ["ambang_k", "luar_k", "pintu_peron"], ["luar_k", "peron_k"]]
func has(k: String) -> bool: return bool(f.get(k, false))
func place() -> String: return "user://simpan_uji.cfg" if Settings.testing() else "user://simpan.cfg"

func setup(g: Node3D) -> void:
	game = g; player = g.player; station = g.station; master = g.master; sound = g.sound; hud = g.hud; cam = g.cam; name = "Chapter"
	player.ground = station.height; cam.ground = station.height; master.height = station.height; master.safe = station.safe_at
	var p := {}; for n in spots: var q := Vector3(spots[n][0], 0, spots[n][1]); q.y = station.height(q); p[n] = q
	master.chart(p, LINKS); master.caught.connect(fall); player.shaken.connect(func() -> void: sound.at("kocok", player.beam_from(), -6.0))
	thing("gerbang", Vector3(0.55, 1.15, 14.80), func() -> String: return "" if has("kirim") else "Periksa gerbang", gate)
	thing("pintu_hall", Vector3(6.72, 1.1, -3.65), func() -> String: return door_word("pintu_hall"), func() -> void: open_door("pintu_hall"))
	thing("pintu_loket", Vector3(6.735, 1.1, 2.85), func() -> String: return door_word("pintu_loket"), func() -> void: open_door("pintu_loket"))
	thing("pintu_kantor", Vector3(7.5, 1.1, 6.0), func() -> String: return door_word("pintu_kantor"), office_door)
	thing("pintu_peron", Vector3(3.44, 1.1, 10.55), func() -> String: return "" if has("pintu_peron") else "Angkat palang pintu" if player.global_position.x > 3.4 else "", func() -> void: open_door("pintu_peron"))
	thing("palang", Vector3(-1.66, 0.9, 7.0), func() -> String: return "" if has("palang") else "Buka palang jalur", bar)
	thing("pintu_gerbong", Vector3(-6.56, 1.4, -2.15), func() -> String: return "Periksa pintu" if has("terkurung") else door_word("pintu_gerbong"), car_door)
	thing("panel", Vector3(4.80, 1.47, -16.05), func() -> String: return "" if has("terpasang") else "Pasang sekring" if has("sekring") else "Periksa panel", panel)
	thing("engkol", Vector3(1.62, 0.62, -17.9), func() -> String: return "" if has("listrik") or has("padam") else "Engkol genset" if has("terpasang") else "Periksa genset", turn_crank)
	thing("sekring", Vector3(4.045, 1.10, 4.32), func() -> String: return "" if has("sekring") else "Ambil sekring", fuse)
	for i in [1, 2, 3, 4]: thing("baterai_%d" % i, station.prop("baterai_%d" % i).position + Vector3.UP * 0.03, func() -> String: return "" if has("baterai_%d" % i) else "Ambil baterai", func() -> void: battery(i))
	for i in [1, 2, 3]: thing("catatan_%d" % i, station.prop("catatan_%d" % i).position + Vector3.UP * 0.02, func() -> String: return "Baca catatan", func() -> void: read("catatan_%d" % i))
	thing("telepon", Vector3(5.62, 0.93, 9.035), func() -> String: return "Angkat telepon" if has("berdering") and not has("telepon") else "", phone)
	thing("buku", Vector3(6.12, 0.82, 9.22), func() -> String: return "Baca buku dinas" if has("telepon") else "", func() -> void: read("buku"))
	thing("papan", Vector3(3.74, 1.40, 8.9), func() -> String: return "" if has("papan") or not has("buku") else "Ambil papan hijau", disc)
	thing("tuas", Vector3(4.35, 1.25, 11.90), func() -> String: return "" if has("tuas") or not has("telepon") else "Tarik tuas sinyal", pull)
	thing("lentera", Vector3(-6.892, 1.20, -16.1), func() -> String: return "" if has("lentera") else "Nyalakan lentera", lantern)
	thing("peluit", Vector3(-7.18, 1.78, -15.50), func() -> String: return "" if has("peluit") else "Ambil peluit", take_whistle)
	thing("tanda", Vector3(-1.30, 0.0, 2.9), func() -> String: return "Berangkatkan kereta" if ready_to_send() else "", send, 0.75)
	fresh()
func thing(id: String, at: Vector3, words: Callable, act: Callable, r := 1.35) -> void: things.append({"id": id, "at": at, "words": words, "act": act, "r": r})
func find(id: String) -> Dictionary:
	for t in things: if t.id == id: return t
	return {}
func after(t: float, what: Callable) -> void: due.append([clock + t, what]); due.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])

# ---- start, checkpoints
func fresh() -> void: f = {}; kept = {}; due.clear(); aim(""); rebuild()
func begin() -> void:      # a new night
	fresh(); player.draining = false; player.charge = 1.0; aim("Masuk ke stasiun"); keep("Peron")
	after(1.2, func() -> void: hud.card("31 Agustus, 23.07", 4.2)); after(6.4, func() -> void: hud.tell("Stasiun Waringin Tua. Kameranya nanti saja, masih di ransel.", 5.5))
	after(3.0, func() -> void: hud.say("Jempol kiri untuk berjalan, geser di kanan untuk melihat" if Settings.touch else "%s %s %s %s untuk berjalan, mouse untuk melihat" % ["maju", "kiri", "mundur", "kanan"].map(Settings.key_name), 7.0))
static func saved(testing := false) -> bool: return FileAccess.file_exists("user://simpan_uji.cfg" if testing else "user://simpan.cfg")
func keep(where: String) -> void:
	kept = {"f": f.duplicate(true), "at": player.global_position, "yaw": player.yaw, "charge": maxf(player.charge, 0.45), "goal": goal, "where": where, "torch": player.torch_up}
	var c := ConfigFile.new(); for k in kept: c.set_value("bab1", k, kept[k])
	c.save(place()); if where != "Peron": hud.saved()
func resume() -> bool:      # from the title page
	var c := ConfigFile.new(); if c.load(place()) != OK: return false
	for k in ["f", "at", "yaw", "charge", "goal", "where", "torch"]:
		if not c.has_section_key("bab1", k): return false
		kept[k] = c.get_value("bab1", k)
	restore(); return true
func forget() -> void: if FileAccess.file_exists(place()): DirAccess.remove_absolute(ProjectSettings.globalize_path(place()))
func restore() -> void:
	due.clear(); f = (kept.f as Dictionary).duplicate(true); locked = false; look_to = NAN; crank = -1.0; hold = ""; falling = -1.0; master.call_off(); rebuild(); aim(kept.goal, false); player.reach(Vector3.ZERO, false); player.face_to = NAN
	player.global_position = kept.at; player.yaw = kept.yaw; player.rotation.y = kept.yaw; player.charge = kept.charge; player.spare_light = 0.0; player.cell = 1.0; player.cell_curve = []; player.walk = 0.0; player.draining = has("sekring"); player.control = true; player.shake_t = -1.0
	if kept.torch: player.torch_up = true; player.arm = 1.0; player.settle = 1.0; player.raise_t = -1.0; player.lit = true; player.power = 1.0
	cam.snap(player.global_position, kept.yaw); cam.aim_w = 1.0 if player.torch_up else 0.0; follow_up(5.0)
	if has("listrik") and not has("berdering"): ring(3.0)      # closed the game in the quiet before the telephone
func rebuild() -> void:      # the station as the marks say it is
	for d in ["pintu_hall", "pintu_loket", "pintu_kantor", "pintu_peron", "pintu_gerbong"]: station.set_open(d, 1.0 if has(d) and not (d == "pintu_gerbong" and has("terkurung")) else 0.0); master.unlock(d, has(d) and not (d == "pintu_gerbong" and has("terkurung")))
	station.set_open("palang", 1.0 if has("palang") else 0.0); master.unlock("palang", has("palang")); station.set_open("gerbang", 1.0 if has("kirim") else 0.0)
	for i in [1, 2, 3, 4]: station.prop("baterai_%d" % i).visible = not has("baterai_%d" % i)
	for n in ["sekring", "papan", "peluit"]: station.prop(n).visible = not has(n)
	station.prop("sekring_pasang").visible = has("terpasang"); station.prop("papan_tangan").visible = false; station.prop("rantai").visible = not has("kirim"); station.prop("gagang").visible = true
	var on := has("listrik") and not has("padam"); for n in ["lorong", "kantor", "gudang", "hall"]: station.lamp(n, on, true)
	station.lamp("lentera", has("lentera"), true); station.engine_to = 1.0 if on else 0.0; station.engine = station.engine_to; station.darken(has("padam") and not has("kirim")); station.signal_green(has("tuas")); lever = -28.0 if has("tuas") else 16.0; station.prop("tuas").rotation_degrees.x = lever
	if has("lampu") and not has("kirim"): station.door_t = 40.0
	elif not has("lampu"): station.door_t = -1.0; station.door_level = 1.0
	sound.loop("genset", Vector3(2.7, 0.6, -17.9), on, 3.0, -7.0); sound.loop("telepon", Vector3(5.62, 0.9, 9.0), has("berdering") and not has("telepon"), 5.0, -2.0); sound.loop("kereta", Vector3.ZERO, false)
	master.visible = not has("hilang"); if master.visible: master.stand(Vector3(0.98, 0, -9.45), Vector3(0.0, 0, -13.4))
func aim(s: String, show := true) -> void: goal = s; hud.goal(s, show)

# ---- where he comes from
func hunt(from: Array, pace: float, wait := 3.0) -> void:      # the first of these places that is far enough and out of sight
	var best: String = from[0]; var far := -1.0
	for n in from:
		var q: Vector3 = master.spot(n) + Vector3.UP * 1.4; var d: float = q.distance_to(player.global_position); if master.open_line(cam.global_position, q) and cam.is_position_in_frustum(q): continue
		if d > 5.5: best = n; break
		if d > far: far = d; best = n
	master.hunt_from(best, player, pace, wait)
func follow_up(wait := 3.0) -> void:      # the hunt that belongs to this part of the night
	if has("kirim") or not has("sekring") or (has("listrik") and not has("padam")): return
	if has("peluit") and has("lentera"): hunt(["gerbong_a", "rel_a", "rel_n"], 0.80, wait)
	elif has("padam"): hunt(["lorong", "lorong_k", "hall_s", "peron_u"], 0.72, wait)
	else: hunt(["lorong_u", "lorong_s", "hall_t", "hall_m", "ambang"], 0.58, wait)

# ---- once per frame
func tick(dt: float) -> void:
	clock += dt; while not due.is_empty() and due[0][0] <= clock: var d: Array = due.pop_front(); d[1].call()
	if film >= 0.0: replay(dt); return
	if falling >= 0.0: grip(dt); return
	if not is_nan(look_to): cam.yaw = lerp_angle(cam.yaw, look_to, 1.0 - exp(-dt * 2.2)); cam.pitch = lerpf(cam.pitch, 0.02, 1.0 - exp(-dt * 2.0))
	if crank >= 0.0: crank += dt; var a := smoothstep(0.0, 1.15, crank) * TAU; station.prop("engkol").rotation.x = a; station.prop("roda").rotation.x = a; player.reach(station.prop("engkol").to_global(Vector3(-0.15, 0.185, 0.0)))
	match hold:      # something in his left hand
		"gagang": station.prop("gagang").global_transform = Transform3D(Basis(Vector3.UP, player.yaw) * Basis(Vector3.FORWARD, 1.35), player.bone_at("head") + Basis(Vector3.UP, player.yaw) * Vector3(-0.13, 0.03, -0.02)); player.reach(player.bone_at("head") + Basis(Vector3.UP, player.yaw) * Vector3(-0.16, -0.01, -0.04))
		"peluit": player.reach(player.bone_at("head") + Basis(Vector3.UP, player.yaw) * Vector3(-0.02, -0.03, -0.20), true, 3.0)
		"papan": var up: Vector3 = player.bone_at("upperarm01.L") + Basis(Vector3.UP, player.yaw) * Vector3(-0.06, 0.62, -0.16 + 0.03 * sin(clock * 1.3)); player.reach(up, true, 1.6); station.prop("papan_tangan").global_transform = Transform3D(Basis(Vector3.UP, player.yaw), player.bone_at("wrist.L") + Vector3.UP * (0.07 + 0.22 * player.hand_w))
	if live: first_steps(dt)
	seek(); suspense(dt)
	if station.train_on > 0.0: sound.move("kereta", Vector3(-4.35, 1.5, clampf(player.global_position.z, station.train_z, station.train_z + 61.0)))
func seek() -> void:      # what is within reach, straight ahead
	focus = {}; if locked or reading or not player.control or game.state != game.PLAY: hud.offer(""); return
	var p: Vector3 = player.global_position; var best := 9.0; var ahead := Basis(Vector3.UP, cam.yaw) * Vector3.FORWARD
	for t in things:
		var d := Vector3(t.at.x - p.x, 0, t.at.z - p.z); var l := d.length(); if l > t.r + 0.35 * float(t == focus) or absf(t.at.y - p.y - 1.0) > 1.3: continue
		var side := 0.0 if l < 0.45 else ahead.angle_to(d); if side > 1.25: continue
		var w: String = t.words.call(); if w == "": continue
		if t.r > 1.0:
			var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.35, t.at, 1)) as Dictionary; if hit and (hit.position as Vector3).distance_to(t.at) > (0.95 if t.id == "baterai_4" else 0.5): continue      # that one lies on a seat, behind its back rest
		var s := l + side * 0.8; if s < best: best = s; focus = t; focus.word = w
	hud.offer(focus.word if not focus.is_empty() else "")
func use() -> void:
	if reading: close(); return
	if focus.is_empty() or locked: return
	var t := focus; focus = {}; hud.offer(""); t.act.call()
func work(at: Vector3, seconds: float, what: Callable) -> void:      # turn to it, put a hand on it; what happens happens under the hand
	locked = true; player.control = false; var d: Vector3 = at - player.global_position; if Vector2(d.x, d.z).length() > 0.2: player.face_to = clamp_yaw(atan2(-d.x, -d.z))
	player.reach(at, true, 3.6); after(seconds * 0.55, what); after(seconds, free_hands)
func clamp_yaw(y: float) -> float: return cam.yaw + clampf(angle_difference(cam.yaw, y), -1.0, 1.0)
func free_hands() -> void: locked = false; player.control = true; player.reach(Vector3.ZERO, false, 3.0); player.face_to = NAN
func suspense(dt: float) -> void:      # the closer he is, the heavier the air; his heart, then his breath
	var want := 0.0; var near := 99.0
	if master.visible and master.hunting: near = master.global_position.distance_to(player.global_position); want = 0.30 + 0.70 * smoothstep(7.5, 1.6, near)
	elif master.visible and player.global_position.z < -2.6 and player.global_position.x < 6.7 and not has("hilang"): near = player.global_position.distance_to(master.global_position); want = 0.45 + 0.55 * smoothstep(8.0, 4.0, near)
	elif has("padam") and not has("kirim"): want = 0.28
	tension = move_toward(tension, want, dt * (0.30 if want > tension else 0.8)); sound.dread = tension; beat -= dt
	if tension > 0.62 and beat <= 0.0 and master.hunting: beat = lerpf(1.15, 0.62, smoothstep(0.62, 1.0, tension)); sound.flat("detak", lerpf(-20.0, -5.0, smoothstep(0.62, 1.0, tension))); if near < 2.6 and randf() < 0.35: sound.at("dia_napas", master.global_position + Vector3.UP * 1.5, -9.0)
	player.scared = smoothstep(0.7, 1.0, tension)

# ---- 1, 2: platform, waiting room
var lost := -1.0; var told := {}
func once(k: String) -> bool:
	if told.has(k): return false
	told[k] = true; return true
func first_steps(dt: float) -> void:
	var p: Vector3 = player.global_position; var near := p.distance_to(master.global_position)
	if p.z < 0.9 and p.x < 3.3 and p.x > -2.4 and not has("lampu"): f.lampu = true; station.fail_door()
	if has("lampu") and p.z < -0.2 and not player.torch_up and (station.door_t > 6.6 or station.door_level < 0.2) and not has("listrik") and once("senter"): hud.say("Ketuk tombol senter" if Settings.touch else "%s untuk senter" % Settings.key_name("senter"), 6.0, "senter")
	if player.torch_up: hud.unsay("senter")
	if p.z < -3.2 and p.x < 6.6 and has("lampu") and not has("masuk"): f.masuk = true; aim("Lihat ke dalam ruang tunggu")
	if player.draining and player.charge < 0.16 and once("baterai_lemah"): hud.say("Baterai hampir habis. Ketuk tombol kocok, atau goyang HP" if Settings.touch else "Baterai hampir habis. %s untuk mengocok senter" % Settings.key_name("kocok"), 7.0, "kocok")
	if not has("hilang"):
		if master.visible and near < 4.1 and lost < 0.0 and p.z < -2.4: lost = 0.0; player.fail(Curves.CELL)
		if lost >= 0.0:
			lost += dt
			if lost > (Curves.CELL_DEAD - Curves.CELL[0][0]) + 0.75: lost = -1.0; f.hilang = true; master.leave(); sound.flat("breath_4", -10.0); after(3.4, func() -> void: hud.tell("Tadi ada orang di situ. Berseragam.", 4.5)); after(8.5, func() -> void: aim("Cari penerangan di ruang genset")); after(9.0, func() -> void: hud.tell("Papan kuning di belakang. Ruang genset.", 4.5))
	if has("hilang") and has("sekring") and not has("listrik") and once("aturan"): after(9.0, func() -> void: hud.say("Dia hanya bergerak dalam gelap. Sorot untuk menahannya, tapi baterainya terkuras.", 8.0))
	if has("terpasang") and not has("listrik") and p.z > -14.0 and once("engkol_lupa"): hud.tell("Gensetnya belum diengkol.", 3.5)
	if has("kirim") and p.z > 15.35 and film < 0.0 and falling < 0.0 and not locked: ending()
	if has("padam") and not has("kirim") and p.x < -6.6 and not has("di_gerbong"): f.di_gerbong = true; hud.tell("Peluitnya pasti di ruang kondektur. Di ujung sana.", 5.0)

func gate() -> void: work(Vector3(0.55, 1.15, 14.85), 1.0, func() -> void: sound.at("gate_rattle", Vector3(0.55, 1.1, 14.9), -4.0); hud.tell("Terantai. Padahal tadi aku masuk lewat sini.", 4.5))
func office_door() -> void:
	if has("listrik"): open_door("pintu_kantor")
	else: refuse(Vector3(7.5, 1.1, 6.0), "Kantor Kepala Stasiun. Terkunci.")
func car_door() -> void:
	if has("terkurung"): refuse(Vector3(-6.56, 1.4, -2.15), "Macet. Harus lewat pintu ujung.")
	else: open_door("pintu_gerbong")
func door_word(d: String) -> String: return "" if has(d) else "Buka pintu"
func refuse(at: Vector3, s: String) -> void: work(at, 0.9, func() -> void: sound.at("terkunci", at, -5.0); hud.tell(s, 4.0))
func open_door(d: String) -> void:
	var at: Vector3 = find(d).at; work(at, 0.9, func() -> void: f[d] = true; station.open(d, 1.9); master.unlock(d); sound.at("pintu_%d" % (absi(d.hash()) % 3), at, -5.0, randf_range(0.92, 1.05)); if d == "pintu_kantor": hud.tell("Kantor Kepala Stasiun.", 3.0))

# ---- 3: ticket office
func panel() -> void:
	if has("sekring"): work(Vector3(4.83, 1.47, -16.05), 1.5, func() -> void: f.terpasang = true; station.prop("sekring_pasang").visible = true; sound.at("sekring_masuk", Vector3(4.8, 1.47, -16.05), -3.0); aim("Engkol gensetnya, empat kali"); hunt(["hall_n", "hall_u", "hall_m"], 0.62, 2.0)); return
	work(Vector3(4.80, 1.47, -16.05), 1.1, func() -> void: f.panel = true; sound.at("terkunci", Vector3(4.8, 1.47, -16.05), -14.0, 1.6); hud.tell("Satu sekringnya dicabut. Di dudukannya ada cap: LOKET.", 5.5); aim("Cari sekring di loket"); keep("Ruang genset"))
func fuse() -> void: work(Vector3(4.045, 1.10, 4.32), 1.1, func() -> void: f.sekring = true; station.prop("sekring").visible = false; sound.at("ambil", player.global_position + Vector3.UP, -6.0); player.draining = true; aim("Pasang sekring di ruang genset"); hud.tell("Ini sekringnya.", 2.5); keep("Loket"); after(3.2, func() -> void: sound.at("his_step_1", Vector3(7.4, 0.1, -2.4), 4.0, 0.92, 5.0)); after(4.4, func() -> void: sound.at("dia_kunci_1", Vector3(7.4, 1.0, -2.0), -2.0); hud.tell("Ada langkah di lorong.", 3.5)); follow_up(6.0))
func battery(i: int) -> void: var n := "baterai_%d" % i; work(station.prop(n).position + Vector3.UP * 0.03, 0.9, func() -> void: f[n] = true; station.prop(n).visible = false; player.charge = minf(player.charge + 0.55, 1.0); player.spare_light = 0.0; sound.at("baterai", player.global_position + Vector3.UP, -6.0); hud.unsay("kocok"); hud.tell("Baterai. Senter %d persen." % roundi(player.charge * 100.0), 3.0))

# ---- 4: generator
func turn_crank() -> void:
	var at := Vector3(1.69, 0.60, -17.9)
	if not has("terpasang"):
		work(at, 1.0, func() -> void: sound.at("engkol_0", at, -8.0); hud.tell("Tidak mau hidup. Panelnya kosong." if has("panel") else "Mati. Coba lihat panel listriknya.", 4.0))
		if not has("sekring") and not has("panel"): aim("Periksa panel listrik")
		return
	locked = true; player.control = false; player.face_to = clamp_yaw(-PI / 2); player.reach(at, true, 5.0); var n := int(f.get("engkol", 0)) + 1; f.engkol = n
	after(0.22, func() -> void: crank = 0.0; sound.at("engkol_%d" % (n - 1), at, -1.0))
	after(1.45, func() -> void: cranked(n))
func cranked(n: int) -> void:
	crank = -1.0; free_hands()
	if n >= 4: power_on()
	else: hud.goal("Engkol gensetnya: %d dari 4" % n, true)
func power_on() -> void:
	f.listrik = true; aim("", false); sound.at("genset_hidup", Vector3(2.7, 0.6, -17.9), 2.0, 1.0, 4.0); station.engine_to = 1.0; player.draining = true
	after(3.4, func() -> void: sound.loop("genset", Vector3(2.7, 0.6, -17.9), true, 3.0, -7.0))
	after(1.0, func() -> void: station.lamp("gudang", true); sound.at("saklar", Vector3(4.8, 1.5, -16.0), -3.0); master.hunting = false)
	after(1.7, func() -> void: station.lamp("hall", true)); after(2.5, func() -> void: station.lamp("lorong", true)); after(3.1, func() -> void: station.lamp("kantor", true)); after(2.4, func() -> void: master.call_off())
	after(4.2, func() -> void: hud.tell("Hidup.", 2.5); keep("Ruang genset"))
	ring(7.5)
func ring(t: float) -> void:
	after(t, func() -> void: f.berdering = true; sound.loop("telepon", Vector3(5.62, 0.9, 9.0), true, 5.0, -2.0))
	after(t + 3.5, func() -> void: hud.tell("Telepon? Di stasiun yang sudah tutup sejak 1987?", 5.0); aim("Jawab telepon di kantor Kepala Stasiun"); keep("Ruang genset"))

# ---- 5: the office
func phone() -> void:
	locked = true; player.control = false; player.face_to = clamp_yaw(PI); player.reach(Vector3(5.62, 0.93, 9.03), true, 3.6)
	after(0.7, func() -> void: sound.loop("telepon", Vector3.ZERO, false); sound.at("telepon_angkat", Vector3(5.62, 0.9, 9.0), -5.0); hold = "gagang")
	after(1.7, func() -> void: sound.at("telepon_suara", player.global_position + Vector3.UP * 1.6, -5.0, 1.0, 2.0))
	var t := 2.0; for l in Words.PHONE: after(t, func() -> void: hud.tell(l, 2.9, true)); t += 3.1
	after(9.2, func() -> void: sound.at("telepon_suara", player.global_position + Vector3.UP * 1.6, -7.0, 0.93, 2.0))
	after(t + 0.2, func() -> void: sound.at("telepon_putus", player.global_position + Vector3.UP * 1.6, -14.0, 1.0, 1.5))
	after(t + 2.2, func() -> void: hold = ""; var g: Node3D = station.prop("gagang"); g.position = Vector3(5.62, 0.915, 9.035); g.rotation = Vector3(0, deg_to_rad(176.0), 0); sound.at("telepon_angkat", g.position, -8.0, 1.1); f.telepon = true; free_hands(); aim("Baca buku dinas di meja"); keep("Kantor Kepala Stasiun"))
func disc() -> void: work(Vector3(3.74, 1.40, 8.9), 1.1, func() -> void: f.papan = true; station.prop("papan").visible = false; sound.at("ambil", player.global_position + Vector3.UP, -6.0); hud.tell("Papan hijau. Tanda berangkat.", 3.5); aim("Tarik tuas sinyal di pojok kantor"))
func pull() -> void:
	if not (has("buku") and has("papan")): hud.tell("Tuas sinyal. Aku belum tahu urutannya." if not has("buku") else "Papan hijaunya dulu, masih di dinding.", 4.0); return
	keep("Kantor Kepala Stasiun"); locked = true; player.control = false; player.face_to = clamp_yaw(PI); player.reach(Vector3(4.35, 1.36, 12.10), true, 3.6)
	for i in 19: after(0.75 + i * 0.03, func() -> void: lever = lerpf(16.0, -28.0, Curves.smooth(i / 18.0)); station.prop("tuas").rotation_degrees.x = lever; player.reach(station.prop("tuas").to_global(Vector3(0, 0.80, 0)), true, 9.0))
	after(0.72, func() -> void: sound.at("tuas", Vector3(4.35, 0.8, 11.95), 0.0))
	after(1.7, func() -> void: free_hands(); f.tuas = true; station.signal_green(true); hud.tell("Sinyalnya hijau.", 3.0)); after(4.6, blackout)
func blackout() -> void:
	f.padam = true; sound.at("genset_mati", Vector3(2.7, 0.6, -17.9), 5.0, 1.0, 9.0); sound.loop("genset", Vector3.ZERO, false); station.engine_to = 0.0
	for n in [["hall", 0.5], ["gudang", 0.9], ["lorong", 1.7]]: after(n[1], func() -> void: station.lamp(n[0], false); sound.flat("contact_1", -14.0))
	after(3.0, func() -> void: station.lamp("kantor", false); station.darken(true); sound.flat("padam", -4.0))
	after(5.2, func() -> void: hud.tell("Semuanya padam. Peluitnya di gerbong, jalur dua.", 5.0); aim("Ambil peluit di gerbong jalur 2"); if not has("pintu_peron"): hud.say("Ada pintu ke peron di sisi kantor", 6.0)); follow_up(8.5)
	after(6.4, func() -> void: sound.at("dia_kunci_0", Vector3(7.5, 1.0, 4.4), 0.0))

# ---- 6: across the track
func bar() -> void:
	if not has("tuas"): hud.tell("Palang jalur. Belum perlu turun ke rel.", 3.5); return
	work(Vector3(-1.66, 0.95, 6.6), 1.0, func() -> void: f.palang = true; station.open("palang", 1.6); master.unlock("palang"); sound.at("gerbang_buka", Vector3(-1.66, 0.9, 7.0), -14.0, 1.5))
func lantern() -> void: work(Vector3(-6.892, 1.24, -16.1), 1.3, func() -> void: f.lentera = true; station.lamp("lentera", true); sound.at("saklar", Vector3(-6.9, 1.2, -16.1), -16.0, 1.7); keep("Gerbong"); hud.tell("Dia tidak akan masuk ke sini selama lenteranya menyala.", 5.0); if has("peluit"): shut_in())
func take_whistle() -> void: work(Vector3(-7.18, 1.78, -15.50), 1.1, func() -> void: f.peluit = true; station.prop("peluit").visible = false; sound.at("ambil", player.global_position + Vector3.UP, -6.0); hud.tell("Peluit kondektur.", 3.0); aim("Kembali ke peron, berdiri di tanda putih"); if has("lentera"): shut_in())
func shut_in() -> void:
	master.call_off()
	after(3.6, func() -> void: f.terkurung = true; f.pintu_gerbong = true; station.open("pintu_gerbong", 0.22, 0.0); master.unlock("pintu_gerbong", false); sound.at("thud", Vector3(-6.6, 1.2, -2.2), 2.0, 1.2, 6.0); sound.at("terkunci", Vector3(-6.6, 1.2, -2.2), -2.0, 0.8, 5.0); hud.tell("Pintu yang tadi. Tertutup sendiri.", 4.0); keep("Gerbong"))
	after(9.0, func() -> void: sound.flat("klakson", -30.0); hud.tell("Kereta. Dari kejauhan.", 4.0)); follow_up(7.0)

# ---- 7: the last train
func ready_to_send() -> bool: return has("peluit") and has("papan") and has("tuas") and not has("kirim")
func send() -> void:
	f.kirim = true; aim("", false); master.call_off(); due.clear(); locked = true; player.control = false; whistle = true; look_to = PI / 2; player.face_to = PI / 2; sound.dread = 0.0
	if player.torch_up: player.toggle_torch()
	after(1.6, func() -> void: hold = "peluit"); after(2.5, func() -> void: sound.at("peluit", player.global_position + Vector3.UP * 1.6, 0.0, 1.0, 5.0))
	after(4.7, func() -> void: hold = "papan"; station.prop("papan_tangan").visible = true); after(6.5, func() -> void: look_to = PI / 2 + 0.95; sound.at("klakson", Vector3(-4.3, 2.5, 60.0), 8.0, 1.0, 30.0))
	after(8.0, func() -> void: station.rush(96.0, 11.5); sound.loop("kereta", Vector3(-4.35, 1.5, 96.0), true, 9.0, 3.0)); after(9.0, func() -> void: hud.card("23.47", 3.0))
	after(14.8, func() -> void: look_to = PI / 2 + 0.25; sound.at("klakson", Vector3(-4.3, 2.5, 8.0), 6.0, 0.98, 16.0))
	after(17.0, func() -> void: hud.tell("Jendelanya terang. Di dalamnya penuh orang.", 4.0)); after(20.2, func() -> void: look_to = PI / 2 - 0.35)
	after(21.0, func() -> void: master.stand(Vector3(-5.75, 0, 2.2), Vector3(-1.3, 0, 2.9)); master.visible = true; look_to = PI / 2 - 0.10)      # on the other side of the track, when the last carriage has gone by
	after(23.0, func() -> void: hold = ""; station.prop("papan_tangan").visible = false; player.reach(Vector3.ZERO, false, 1.6))
	after(25.0, func() -> void: hud.tell("Dia berdiri tegak. Memberi hormat.", 3.6)); after(28.6, func() -> void: station.darken(false); station.door_t = -1.0; station.door_level = 1.0; station.lamp_dipped.emit("door", 1.0); sound.flat("saklar", -6.0)); after(28.7, func() -> void: master.leave())
	after(31.0, func() -> void: sound.loop("kereta", Vector3.ZERO, false); sound.at("rantai_jatuh", Vector3(0.55, 1.0, 14.8), 4.0, 1.0, 7.0); station.prop("rantai").visible = false); after(32.4, func() -> void: station.open("gerbang", 3.4); sound.at("gerbang_buka", Vector3(0.55, 1.2, 14.9), 1.0, 1.0, 6.0))
	after(33.5, func() -> void: look_to = NAN; free_hands(); aim("Gerbangnya terbuka. Pulang."); hud.tell("Gerbangnya.", 3.0); keep("Peron"))

# ---- caught: a hand on the shoulder, dark, back to the last lamp
func fall() -> void:
	if falling >= 0.0 or not live or film >= 0.0: return
	falling = 0.0; due.clear(); locked = true; player.control = false; hold = ""; crank = -1.0; player.reach(Vector3.ZERO, false); hud.offer(""); player.fail([[0.0, 1.0], [0.05, 0.1], [0.10, 0.7], [0.14, 0.0], [6.0, 0.0]]); sound.flat("dia_tangkap", 0.0); Settings.hum(420, 0.9)
	var b := Basis(Vector3.UP, player.yaw); master.visible = true; master.global_position = player.global_position + b * Vector3(-0.34, 0.0, 0.52); master.face(player.global_position + b * Vector3(0, 0, -3.0)); f.jatuh = int(f.get("jatuh", 0)) + 1
func grip(dt: float) -> void:
	var was := falling; falling += dt; cam.kick = 0.014 * exp(-falling * 3.0)
	if was < 0.75 and falling >= 0.75: hud.veil(1.0, 0.35)
	if was < 1.7 and falling >= 1.7: hud.card(Words.CAUGHT[(int(f.jatuh) - 1) % Words.CAUGHT.size()], 2.8, true)
	if was < 4.8 and falling >= 4.8: var n: int = f.jatuh; kept.f.jatuh = n; restore(); hud.veil(0.0, 1.8); sound.flat("breath_2", -8.0)

# ---- notes
func read(id: String) -> void:
	reading = true; focus = {}; hud.offer(""); sound.flat("kertas", -8.0); hud.note(Words.NOTES[id][0], Words.NOTES[id][1]); player.control = false
	if id == "buku" and not has("buku"): f.buku = true; aim("Ambil papan hijau di dinding, lalu tarik tuas sinyal", false)
func close() -> void:
	reading = false; player.control = true; sound.flat("kertas", -14.0); hud.close_note(); hud.goal(goal, true)

# ---- what the camera saw. It never left the pack.
const FILM := [      # eye, at, lens, player, his yaw, walking, the master, lamps
	{"eye": [1.7, 2.2, 13.9], "at": [0.1, 1.1, 5.0], "fov": 48.0, "p": [0.3, 8.2], "yaw": 0.0, "walk": true, "m": [0.9, 12.3], "s": "23:08:41", "lit": []},
	{"eye": [4.9, 2.5, -3.0], "at": [1.3, 1.0, -8.6], "fov": 50.0, "p": [1.35, -9.0], "yaw": 0.2, "walk": false, "m": [2.1, -5.7], "s": "23:14:02", "lit": ["hall"]},
	{"eye": [-0.9, 2.4, -15.2], "at": [1.4, 0.9, -18.2], "fov": 58.0, "p": [1.12, -17.9], "yaw": -PI / 2, "walk": false, "m": [0.35, -16.3], "s": "23:26:55", "lit": ["gudang"]},
	{"eye": [7.5, 2.5, 6.7], "at": [5.4, 1.0, 9.0], "fov": 52.0, "p": [5.62, 8.25], "yaw": PI, "walk": false, "m": [5.95, 7.35], "s": "23:33:19", "lit": ["kantor"]},
	{"eye": [1.3, 1.9, 2.2], "at": [-1.6, 1.25, 3.0], "fov": 40.0, "p": [-1.3, 2.9], "yaw": PI / 2, "walk": false, "m": [-0.62, 2.62], "s": "23:46:58", "lit": []}]
const CLIP := 4.6
func ending() -> void:
	locked = true; player.control = false; due.clear(); film = -100.0; hud.offer(""); aim("", false); hud.veil(1.0, 2.4); forget(); film = 0.0; after(3.4, func() -> void: hud.card(Words.FILM_IN, 4.0, true)); reel = -1
var reel := -1; var walker := Vector3.ZERO
func replay(dt: float) -> void:
	film += dt; var t := film - 8.6; if t < 0.0: return
	var n := int(t / CLIP)
	if n < FILM.size():
		if n != reel:
			reel = n; var q: Dictionary = FILM[n]; hud.veil(0.0, 0.01); hud.fade = 0.0; hud.rec(true, q.s); sound.flat("rec", -8.0); if n == 0: sound.loop("pita", null, true, 1.0, -12.0)
			for l in ["lorong", "kantor", "gudang", "hall"]: station.lamp(l, l in q.lit, true)
			station.darken(n == 4); station.door_t = -1.0; station.door_level = 1.0 if n == 0 else 0.0; if player.torch_up: player.torch_up = false; player.lit = false; player.arm = 0.0; player.raise_t = -1.0
			player.global_position = Vector3(q.p[0], 0, q.p[1]); player.yaw = q.yaw; player.cam_yaw = q.yaw; cam.yaw = q.yaw; player.walk = 1.0 if q.walk else 0.0; master.hunting = false; master.visible = true; master.stand(Vector3(q.m[0], 0, q.m[1]), player.global_position); cam.post = [Vector3(q.eye[0], q.eye[1] + station.height(player.global_position), q.eye[2]), Vector3(q.at[0], q.at[1], q.at[2]), q.fov]
			hold = ""; station.prop("papan_tangan").visible = false; player.reach(Vector3.ZERO, false, 100.0); if n == 2: player.reach(Vector3(1.69, 0.75, -17.9), true, 100.0)
			elif n == 3: hold = "gagang"
			elif n == 4: hold = "papan"; station.prop("papan_tangan").visible = true
		if hold == "gagang": player.reach(player.bone_at("head") + Basis(Vector3.UP, player.yaw) * Vector3(-0.16, -0.01, -0.04), true, 100.0); station.prop("gagang").global_transform = Transform3D(Basis(Vector3.UP, player.yaw) * Basis(Vector3.FORWARD, 1.35), player.bone_at("head") + Basis(Vector3.UP, player.yaw) * Vector3(-0.13, 0.03, -0.02))
		elif hold == "papan": player.reach(player.bone_at("upperarm01.L") + Basis(Vector3.UP, player.yaw) * Vector3(-0.06, 0.62, -0.16), true, 100.0); station.prop("papan_tangan").global_transform = Transform3D(Basis(Vector3.UP, player.yaw), player.bone_at("wrist.L") + Vector3.UP * 0.29)
		hud.rec_time(FILM[n].s, fmod(t, CLIP)); master.seen = 0.0
		if n == 0: player.stroll = true
		else: player.stroll = false
	elif reel < 99:
		reel = 99; player.stroll = false; hud.rec(false, ""); hud.fade = 1.0; hud.veil(1.0, 0.01); sound.loop("pita", null, false); sound.flat("padam", -10.0); after(1.6, func() -> void: hud.card(Words.FILM_OUT, 6.0, true)); after(8.6, func() -> void: hud.credits(Words.END); finished.emit())
