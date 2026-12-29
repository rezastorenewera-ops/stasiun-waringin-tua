extends Node
## Careless thumbs: plays a chapter through the real touch screen code with random walking, swiping, tapping, pausing, leaving the app, reading, saving and loading, and watches that nothing breaks.
##   SENTUH=1 godot --headless --rendering-method gl_compatibility --path game res://lite/main.tscn -- acak <seed> [seconds of play]
var game: Node3D; const DT := 1.0 / 60.0; var p; var c; var m; var s; var hud; var touch; var cam; var r := RandomNumberGenerator.new(); var t := 0.0; var bad := {}; var did := {}
const FROM := {
	1: [["lampu masuk hilang panel pintu_hall pintu_loket", "loket_m", "Cari sekring di loket"], ["lampu masuk hilang panel pintu_hall pintu_loket sekring", "lorong", "Pasang sekring"], ["lampu masuk hilang panel pintu_hall pintu_loket sekring terpasang listrik berdering", "gudang", "Jawab telepon"], ["lampu masuk hilang panel pintu_hall pintu_loket sekring terpasang listrik berdering telepon buku papan tuas pintu_kantor pintu_peron palang padam pintu_gerbong", "rel_a", "Cari cahaya di gerbong"]],
	2: [["bangun surat daftar karcis lubang pintu_tiga", "m0", "Cari jalan ke gerbong depan"], ["bangun surat daftar karcis lubang pintu_tiga makan kunci depan_mati dapur pintu_makan satu", "s0", "Cari jalan ke lokomotif"], ["bangun surat daftar karcis lubang pintu_tiga makan kunci depan_mati dapur pintu_makan satu karsa berdering telepon engkol", "s4", "Cari jalan ke lokomotif"]],
	3: [["sorot gardu log", "h2", "Cari kunci wesel"], ["sorot gardu log jembatan kunci", "ujung", "Balik ke darat"], ["sorot gardu log jembatan kunci darat", "r4", "Buka gembok tuas wesel"]], 4: [], 5: []}
func wrong(what: String, more := "") -> void:
	if not bad.has(what): print("  GAGAL %s | detik %.1f di %s %s" % [what, t, p.global_position.snapped(Vector3.ONE * 0.01), more])
	bad[what] = int(bad.get(what, 0)) + 1
func count(k: String) -> void: did[k] = int(did.get(k, 0)) + 1
func _ready() -> void: run.call_deferred()
# ---- fingers
func at(v: Vector2) -> Vector2: return touch.get_global_transform_with_canvas() * v
func finger(i: int, v: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = at(v); e.pressed = down; get_viewport().push_input(e, true)
func glide(i: int, v: Vector2, by: Vector2) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.position = at(v); e.relative = touch.get_global_transform_with_canvas().basis_xform(by); get_viewport().push_input(e, true)
func tap(v: Vector2) -> void:      # what a phone sends: first a mouse made of the finger, for the menus, then the finger itself
	for down in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = at(v); e.global_position = e.position; e.pressed = down; get_viewport().push_input(e, true); finger(5, v, down); await get_tree().process_frame; step()
func press(n: String) -> void:      # the menu has no layout without a picture, so its buttons are pressed by name
	if hud.buttons[n].is_visible_in_tree(): hud.buttons[n].pressed.emit(); step()
# ---- one picture, and everything that has to be true in it
var behind := 0.0; var faced := 0.0; var longest := 0.0; var inside := 0; var frozen := 0.0; var dark := 0.0; var walk_id := false; var knob := Vector2.ZERO
func covered() -> bool: return c.reading or not c.leaves.is_empty() or c.film >= 0.0 or hud.last.visible or hud.sheet.visible or hud.tapper.visible
func step() -> void:
	game._process(DT); t += DT; var g: Vector3 = p.global_position
	if not (g.is_finite() and cam.global_transform.is_finite() and is_finite(p.yaw) and is_finite(p.walk) and is_finite(p.phase)): wrong("angka rusak"); return
	if game.state != game.PLAY:
		if touch.visible: wrong("tombol sentuh terlihat saat jeda")
		return
	if touch.visible and covered(): wrong("tombol sentuh menutupi catatan, halaman cerita, atau rekaman")
	if not touch.visible and not covered() and game.arriving.is_empty() and hud.fade < 0.5: wrong("tombol sentuh hilang saat bermain")
	if not game.arriving.is_empty() or c.film >= 0.0 or not c.leaves.is_empty(): frozen = 0.0; dark = 0.0; return
	if absf(g.y - s.height(g)) > 0.35 and p.walk < 0.05: wrong("tidak di lantai", "beda %.2f" % (g.y - s.height(g)))
	inside = inside + 1 if p.sit < 0.01 and p.control and p.pinned(g) else 0
	if inside > 20: wrong("badan di dalam benda padat")
	frozen = 0.0 if (p.control and not c.locked) or c.reading or p.sit > 0.0 or c.part >= 4 or c.has("kirim") else frozen + DT
	if frozen > 28.0: wrong("tidak bisa apa-apa lebih dari 28 detik", "f %s due %d" % [c.f.keys(), c.due.size()]); frozen = -999.0
	dark = dark + DT if hud.fade > 0.9 and c.falling < 0.0 else 0.0
	if dark > 14.0: wrong("layar hitam terus"); dark = -999.0
	if hud.fade < 0.9 and p.sit < 0.01 and c.falling < 0.0:
		var h: Vector3 = p.bone_at("head"); var way_: float = p.yaw + p.head_turn.x + p.spine_turn.x; var to: Vector3 = cam.global_position - h; to.y = 0.0; var shown := 180.0 - rad_to_deg(Vector3(-sin(way_), 0, -cos(way_)).angle_to(to))
		faced = faced + DT if shown > 105.0 and to.length() > 0.45 else 0.0
		if faced > 0.15: wrong("wajah terlihat", "menoleh %.0f derajat dari belakang, jarak %.2f, yaw %.2f kepala %.2f dada %.2f kamera %.2f face_to %s terkunci %s" % [shown, to.length(), p.yaw, p.head_turn.x, p.spine_turn.x, cam.yaw, p.face_to, c.locked])
		if game.state == game.PLAY and not c.reading:      # a wall that hides all of him, for longer than a blink
			var sp: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state; var hid := true; var by := ""
			for q in [Vector3(0, 1.62, 0), cam.global_basis.x * 0.2 + Vector3.UP * 1.3, cam.global_basis.x * -0.2 + Vector3.UP * 1.3]:
				var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(g + q, cam.global_position, 1)) as Dictionary
				if hit.is_empty() or cam.global_position.distance_to(hit.position) < 0.06: hid = false
				else: by = "%s %.2f m" % [hit.collider.name, cam.global_position.distance_to(hit.position)]
			behind = behind + DT if hid else 0.0; longest = maxf(longest, behind)
			if behind > 0.3: wrong("kamera di balik dinding", "%s kamera %s yaw %.2f room %.2f" % [by, cam.global_position.snapped(Vector3.ONE * 0.01), cam.yaw, cam.room])
	for k in 2: var f: Vector3 = p.feet.L[k].at if "at" in p.feet.L[k] else g; if p.sit < 0.01 and Vector2(f.x - g.x, f.z - g.z).length() > 1.0 and hud.fade < 0.5: wrong("kaki tertinggal", "%.2f m kaki %s baca %s hal %d film %.1f jatuh %.1f terkunci %s due %d walk %.2f" % [Vector2(f.x - g.x, f.z - g.z).length(), f, c.reading, c.leaves.size(), c.film, c.falling, c.locked, c.due.size(), p.walk])
func some(sec: float) -> void: for i in int(sec / DT): step()
# ---- moods
var aim_for := Vector3.ZERO; var way: Array = []
func stick(v: Vector2) -> void:      # v: x right, y forward, 1 = the ring
	if not touch.visible: walk_id = false; return
	var b: Vector2 = touch.home()
	if v == Vector2.ZERO:
		if walk_id: finger(0, b, false); walk_id = false
		return
	if not walk_id or not "walk" in touch.fingers.values(): finger(0, b, false); finger(0, b, true); walk_id = true; knob = b
	var to: Vector2 = touch.base + Vector2(v.x, -v.y) * touch.RING; glide(0, to, to - knob); knob = to
func swipe(rad: float, sec: float) -> void:
	var from := Vector2(touch.size.x * r.randf_range(0.5, 0.7), touch.size.y * r.randf_range(0.2, 0.5)); if not touch.visible or touch.button_at(from) != "": return
	finger(1, from, true); var n := maxi(int(sec / DT), 1); var by: Vector2 = Vector2(rad, r.randf_range(-0.12, 0.12)) / 3.4 * touch.size.y / n
	for i in n: from += by; glide(1, from, by); head(); step()
	finger(1, from, false); count("geser")
func head() -> void:      # the thumb keeps him on his way, whichever way the camera looks
	if way.is_empty(): return
	var d: Vector3 = way[0] - p.global_position; d.y = 0.0; if d.length() < 0.35: way.pop_front(); return
	var a: float = angle_difference(cam.yaw, atan2(-d.x, -d.z)); stick(Vector2(-sin(a), cos(a)) * (1.5 if quick else 0.95))
var quick := false
func trip() -> void:      # to something there is to do, or anywhere
	var there: Array = c.things.filter(func(x: Dictionary) -> bool: return x.words.call() != ""); var q: Vector3 = there[r.randi() % there.size()].at if not there.is_empty() and r.randf() < 0.75 else m.spot(m.names.keys()[r.randi() % m.names.size()])
	way.clear(); for id in m.way.get_id_path(m.nearest(p.global_position), m.nearest(q)): way.append(m.way.get_point_position(id))
	q.y = 0.0; way.append(q); aim_for = q; quick = r.randf() < 0.35; count("jalan"); var from: float = t
	while not way.is_empty() and t - from < r.randf_range(4.0, 16.0) and c.falling < 0.0 and game.state == game.PLAY and not covered(): 
		head(); step()
		if r.randf() < 0.010: await swipe(r.randf_range(-3.2, 3.2), r.randf_range(0.06, 0.7))
		if r.randf() < 0.004: await tap(touch.spot("senter")); count("senter")
		if r.randf() < 0.002: await interrupt()
		if touch.shown.aksi and r.randf() < 0.05: await tap(touch.spot("aksi")); count("aksi")
	way.clear(); stick(Vector2.ZERO)
func interrupt() -> void:
	var lens: Transform3D = cam.global_transform; var before: Array = [p.global_position, c.goal, c.reading, c.leaves.size(), p.control, c.locked]
	match r.randi() % 3:
		0: if touch.visible: await tap(touch.spot("jeda"))
		1: game._notification(NOTIFICATION_APPLICATION_PAUSED); if game.state == game.PLAY and game.auto == null: wrong("tidak menjeda saat aplikasi ditinggal")
		2: game._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	count("jeda"); walk_id = false; some(0.2)
	if game.state == game.PAUSED:
		if r.randf() < 0.4:
			await press("jeda/Catatan"); some(0.1)
			if not hud.notebook.visible: wrong("Catatan tidak terbuka")
			# The centre now scrolls the journal. Tap the actual close button.
			var back: Button = hud.notebook.get_node("Kembali")
			await tap(back.get_global_rect().get_center())
			if hud.notebook.visible: wrong("Catatan tidak mau ditutup")
		if r.randf() < 0.3:
			await press("jeda/Pengaturan"); some(0.1); var n := 0
			if not hud.settings.visible: wrong("Pengaturan tidak terbuka")
			while hud.settings.visible and n < 5: game._notification(NOTIFICATION_WM_GO_BACK_REQUEST); some(0.05); n += 1
			if hud.settings.visible: wrong("Pengaturan tidak mau ditutup")
		if cam.global_position.distance_to(lens.origin) > 0.25: wrong("kamera melompat saat dijeda", "%.2f m" % cam.global_position.distance_to(lens.origin))
		if p.global_position.distance_to(before[0]) > 0.05: wrong("bergerak saat dijeda")
		await press("jeda/Lanjutkan"); some(0.05)
		if game.state != game.PLAY: wrong("tidak bisa lanjut dari jeda"); game.pause(false)
		if before[2] != c.reading: wrong("catatan berubah karena jeda")
func finish_reading() -> void:
	var n := 0
	while (c.reading or not c.leaves.is_empty()) and n < 40:
		if r.randf() < 0.25: await interrupt()
		some(0.7)
		if not c.reading and c.leaves.is_empty(): break
		var read: bool = c.reading; var up: bool = p.torch_up; var pages: int = c.leaves.size()
		await tap([touch.size * 0.5, touch.spot("aksi"), touch.spot("senter"), touch.spot("jeda"), touch.size * Vector2(0.2, 0.7)][r.randi() % 5]); n += 1; some(0.1)
		if read and c.reading: wrong("kertas terbuka lagi oleh ketukan yang menutupnya")
		if game.state != game.PLAY: wrong("ketukan penutup ikut menjeda"); game.pause(false)
		if p.torch_up != up and pages <= 1: wrong("ketukan penutup ikut menyalakan senter")
		if touch.fingers.size() > 0: wrong("jari tertinggal setelah kertas ditutup")
	if n >= 40: wrong("catatan atau halaman cerita tidak mau ditutup", "membaca %s halaman %d" % [c.reading, c.leaves.size()])
func reload() -> void:
	if c.kept.is_empty() or not FileAccess.file_exists(c.place()): return
	var f0: Dictionary = c.kept.f.duplicate(true); var a0: Vector3 = c.kept.at; stick(Vector2.ZERO); c.f = {}; c.kept = {}; c.due.clear(); c.rebuild(); if not c.resume(): wrong("simpanan tidak bisa dibuka"); return
	count("muat"); some(0.1); if p.global_position.distance_to(a0) > 0.3: wrong("dilanjutkan di tempat lain", str(a0))
	for k in f0: if k != "jatuh" and not c.f.has(k): wrong("kejadian hilang setelah dimuat", k)
func place_him() -> void:
	var all: Array = FROM[game.part]; if all.is_empty(): return
	var q: Array = all[r.randi() % all.size()]; var f := {}; for k in q[0].split(" "): f[k] = true
	if f.has("listrik"): f["engkol"] = 4
	if game.part == 2 and f.has("engkol"): f["engkol"] = true
	stick(Vector2.ZERO); c.kept = {"f": f, "at": m.spot(q[1]), "yaw": r.randf_range(-PI, PI), "charge": r.randf_range(0.05, 1.0), "goal": q[2], "where": "uji", "torch": r.randf() < 0.5}; c.restore(); c.keep("uji", true); step(); count("mulai dari titik lain")
func run() -> void:
	game.stay = true; get_window().size = Vector2i(1600, 720); await get_tree().process_frame; await get_tree().process_frame; await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false; var a := OS.get_cmdline_user_args(); r.seed = int(a[1]); seed(int(a[1])); var most := float(a[2]) if a.size() > 2 else 420.0
	c = game.chapter; p = game.player; m = game.master; s = game.station; hud = game.hud; touch = hud.touch; cam = game.cam; game.auto = null; game.set_process(false); var wall := Time.get_ticks_msec()
	if game.part == 1:
		for i in 60: step()
		game.begin()
	else: game.arriving = {"carry": {"charge": 0.7}}; game.warm = 99; hud.arrive(); game.arrive()
	await finish_reading(); var k := 0
	while t < most and Time.get_ticks_msec() - wall < 50000:
		k += 1; if k % 3 == 0: await get_tree().physics_frame
		if not game.arriving.is_empty() or hud.last.visible:
			count("tamat bab"); game.arriving = {}
			if FROM[game.part].is_empty(): break
			c.film = -1.0; hud.rec(false, ""); hud.veil(0.0, 0.1); place_him(); some(0.5); continue
		if c.reading or not c.leaves.is_empty(): await finish_reading(); continue
		if c.falling >= 0.0 or c.film >= 0.0 or c.locked or not p.control:
			if r.randf() < 0.3: await interrupt()
			if touch.visible and r.randf() < 0.3: await tap(touch.spot(["senter", "kocok", "aksi"][r.randi() % 3]))
			some(0.5); continue
		match r.randi() % 12:
			0, 1, 2, 3, 4: await trip()
			5: await swipe(r.randf_range(-3.2, 3.2), r.randf_range(0.05, 1.0)); some(r.randf_range(0.1, 1.5))
			6: stick(Vector2.from_angle(r.randf() * TAU) * r.randf_range(0.2, 1.6)); some(r.randf_range(0.1, 2.5)); stick(Vector2.ZERO)
			7:
				if r.randf() < 0.3: await tap(touch.spot("senter")); some(r.randf_range(0.0, 0.8))      # changes his mind
				var was: bool = p.torch_up; var arm: float = p.arm; var busy: bool = p.raise_t >= 0.0; await tap(touch.spot("senter")); some(1.1); count("senter")
				if p.control and c.falling < 0.0 and not busy and p.torch_up == was: wrong("ketukan senter hilang", "lengan %.2f" % arm)
			8:
				if touch.shown.aksi: await tap(touch.spot("aksi")); count("aksi")
				some(0.4)
			9: await interrupt()
			10:
				if r.randf() < 0.35: reload()
				elif r.randf() < 0.25: place_him()
			11:
				for i in r.randi_range(2, 4):
					await tap(touch.spot(["senter", "kocok", "jeda", "aksi"][r.randi() % 4]))
					if game.state == game.PAUSED: game.pause(false)
				walk_id = false; some(0.3)
	print("  %s kamera tertutup paling lama %.2f dtk" % [did, longest]); print("SELESAI acak bab %d bibit %s: %.0f detik main, %d jenis masalah %s" % [game.part, a[1], t, bad.size(), bad if not bad.is_empty() else ""]); c.forget(); get_tree().quit(1 if not bad.is_empty() else 0)
