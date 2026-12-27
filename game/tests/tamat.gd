extends Node
## Plays chapter one from the first step to the last word, the way a careful player would.   godot --headless --path game res://lite/main.tscn -- tamat [bagian]
## Parts can be started on their own (from the state a checkpoint would give), so they can be run at the same time: "" = everything
var game: Node3D; const DT := 1.0 / 60.0; var bad := 0; var c; var p; var m; var s; var t := 0.0; var caught := 0; var moved_in_light := 0.0; var was := Vector3.ZERO; var seen_moving := 0.0; var worst_face := 0.0; var log_ := []; var charge_low := 1.0; var pushed := 0; var stuck := 0.0; var hint_bug := 0.0; var worst_floor := 0.0
func check(ok: bool, what: String) -> void: print(("  ok   " if ok else "  GAGAL ") + what); bad += 0 if ok else 1
var reads := true      # goes through the pages of the story as the player does
func _ready() -> void: run.call_deferred()
func step() -> void:
	if not c.leaves.is_empty() and c.leaf_t > 1.0: c.use()
	var before: Vector3 = m.global_position; var vis: bool = m.visible; var lit: bool = m.in_beam(p); var fell: bool = c.falling >= 0.0; game.frame(DT); game.hud.tick(DT, 0.0); t += DT
	if c.falling >= 0.0 and not fell: print("  tertangkap di %s, dia di %s, senter %.2f, baterai %.2f, hadap %.0f, terkunci %s, detik %.0f" % [p.global_position.snapped(Vector3.ONE * 0.1), before.snapped(Vector3.ONE * 0.1), p.brightness(), p.charge, rad_to_deg(angle_difference(game.cam.yaw, atan2(-(before - p.global_position).x, -(before - p.global_position).z))), c.locked, t])
	if vis and m.visible and lit and m.hunting and before.distance_to(m.global_position) > 0.001 and before.distance_to(m.global_position) < 1.3: moved_in_light = maxf(moved_in_light, before.distance_to(m.global_position))
	if c.film < 0.0: var f: Vector3 = p.skel.global_basis * p.skel.get_bone_global_pose(p.skel.find_bone("head")).basis * Vector3.BACK; worst_face = maxf(worst_face, face_shown())
	charge_low = minf(charge_low, p.charge); worst_floor = maxf(worst_floor, absf(p.global_position.y - s.height(p.global_position))) if p.walk < 0.05 else worst_floor
	if p.lit and game.hud.hint_t > 0.0 and game.hud.hint_key == "senter": hint_bug += DT
func face_shown() -> float:      # degrees between where his nose points and the direction to the camera, taken from 180: 180 would be full face
	if game.hud.black.color.a > 0.97: return 0.0      # nothing is on the screen
	var h: Vector3 = p.bone_at("head")
	if game.cam.is_position_behind(h): return 0.0      # reverse shot looking away from the player
	var nose := Vector3(-sin(p.yaw + p.head_turn.x + p.spine_turn.x), 0, -cos(p.yaw + p.head_turn.x + p.spine_turn.x)); var to: Vector3 = game.cam.global_position - h; to.y = 0.0; return 180.0 - rad_to_deg(nose.angle_to(to))
func wait(sec: float) -> void:
	for i in int(sec / DT): p.wish = Vector2.ZERO; step(); if i % 240 == 0: await get_tree().physics_frame
func turn_to(q: Vector3, k := 6.0) -> float: var d: Vector3 = q - p.global_position; var off := angle_difference(game.cam.yaw, atan2(-d.x, -d.z)); game.look.x = -clampf(off * k * DT, -0.09, 0.09); return off
func defend() -> bool:      # he is close and the light can reach him: hold it on him until it falters
	if not (m.hunting and m.visible): return false
	var d: float = m.global_position.distance_to(p.global_position); if d > 3.4 or s.safe_at(p.global_position): return false
	if not p.torch_up: p.toggle_torch()
	if p.charge <= 0.02 and p.spare_light < 0.5: p.shake()
	turn_to(m.global_position, 9.0); game.look.y = -clampf((-0.02 - game.cam.pitch) * 4.0 * DT, -0.05, 0.05); p.wish = Vector2.ZERO; step(); pushed += 1; return true
func walk_to(q: Vector3, close := 0.30, limit := 60.0) -> bool:
	var t0 := t; var best := 1e9; var last := t; var n := 0
	while t - t0 < limit:
		n += 1; if n % 240 == 0: await get_tree().physics_frame
		if c.falling >= 0.0: await wait(7.5); caught += 1; return false
		if defend(): continue
		var d := Vector2(q.x - p.global_position.x, q.z - p.global_position.z).length(); if d < close: return true
		var off := turn_to(q); p.wish = Vector2(0, 1) if absf(off) < 0.7 else Vector2.ZERO; step(); if d < best - 0.05: best = d; last = t
		if t - last > 6.0: print("  macet di ", p.global_position, " menuju ", q); stuck += 1.0; return false
	return false
func go(n: String) -> bool:      # along the paths, as he would
	for tries in 6:
		var ids: PackedInt64Array = m.way.get_id_path(m.nearest(p.global_position), m.names[n]); if ids.is_empty(): print("  tidak ada jalan ke ", n, " dari ", p.global_position); return false
		if ids.size() > 1 and m.way.get_point_position(ids[1]).distance_to(p.global_position) < m.way.get_point_position(ids[0]).distance_to(m.way.get_point_position(ids[1])) * 1.05: ids.remove_at(0)
		var good := true
		for i in ids:
			if not await walk_to(m.way.get_point_position(i)): good = false; break
		if good: return true
	return false
func use(id: String, near := "") -> bool:
	for tries in 5:
		if near != "" and not await go(near): return false
		var at: Vector3 = c.find(id).at
		for i in 90:
			if defend(): continue
			turn_to(at, 8.0); p.wish = Vector2.ZERO; step(); if not c.focus.is_empty() and c.focus.id == id and absf(turn_to(at)) < 0.5: break
		if c.focus.is_empty() or c.focus.id != id: await walk_to(at, 0.95, 4.0); turn_to(at); step()
		if not c.focus.is_empty() and c.focus.id == id:
			c.use(); var k := 0
			while (c.locked or c.reading) and k < 2400:
				if c.reading:
					for j in 30: step()
					c.use()
				step(); k += 1
				if c.falling >= 0.0: await wait(7.5); caught += 1; break
				if k % 240 == 0: await get_tree().physics_frame
			log_.append("%s %.0f" % [id, t]); return true
	print("  tidak bisa memakai ", id, " dari ", p.global_position, " fokus ", c.focus); return false
func run() -> void:
	game.stay = true; await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false; c = game.chapter; p = game.player; m = game.master; s = game.station; game.begin(); seed(4); while not c.leaves.is_empty(): step()
	var a := OS.get_cmdline_user_args(); var part: String = a[1] if a.size() > 1 else ""
	if part in ["", "1"]: await one()
	if part == "2": state({"lampu": true, "masuk": true, "hilang": true, "panel": true, "pintu_hall": true, "pintu_loket": true}, "loket_m", "Cari sekring di loket")
	if part in ["", "2"]: await two()
	if part == "3": state({"lampu": true, "masuk": true, "hilang": true, "panel": true, "pintu_hall": true, "pintu_loket": true, "sekring": true, "terpasang": true, "engkol": 4, "listrik": true, "berdering": true}, "gudang", "Jawab telepon")
	if part in ["", "3"]: await three()
	if part == "4": state({"lampu": true, "masuk": true, "hilang": true, "panel": true, "pintu_hall": true, "pintu_loket": true, "sekring": true, "terpasang": true, "engkol": 4, "listrik": true, "berdering": true, "telepon": true, "buku": true, "papan": true, "tuas": true, "pintu_kantor": true, "pintu_peron": true, "palang": true, "padam": true, "pintu_gerbong": true, "lentera": true, "peluit": true, "terkurung": true}, "gerbong_k", "Kembali ke peron")
	if part in ["", "4"]: await four()
	if part == "tangkap": state({"lampu": true, "masuk": true, "hilang": true, "panel": true, "pintu_hall": true, "pintu_loket": true, "sekring": true}, "lorong", "Pasang sekring"); await grabbed()
	check(moved_in_light < 0.001, "dia tidak pernah bergerak saat disorot (%.4f m)" % moved_in_light); check(worst_face < 100.0, "wajah tidak pernah menghadap kamera (paling jauh menoleh %.0f derajat dari belakang)" % worst_face); check(hint_bug < 0.1, "petunjuk senter hilang begitu senter menyala"); check(stuck == 0.0, "tidak ada tempat macet (%d)" % stuck); check(worst_floor < 0.03, "kaki tetap di lantai (%.3f m)" % worst_floor)
	if part in ["", "tangkap"]: await go_on()
	print("  waktu main %.0f detik, tertangkap %d, baterai terendah %.2f, menyorot dia %.0f detik" % [t, caught, charge_low, pushed * DT]); print("  ", ", ".join(log_)); c.forget(); await preload("res://tests/selesai.gd").finish(game, bad)
func state(marks: Dictionary, at: String, goal: String) -> void: var q: Vector3 = m.spot(at); c.kept = {"f": marks, "at": q, "yaw": 0.0, "charge": 0.8, "goal": goal, "where": "uji", "torch": true}; c.restore()
func one() -> void:
	await wait(3.0); check(await use("gerbang", "gerbang"), "gerbang diperiksa"); check(await go("ambang"), "sampai di pintu"); await wait(1.0); check(c.has("lampu"), "lampu pintu mati"); p.toggle_torch(); await wait(2.5); check(p.brightness() > 0.9, "senter menyala")
	check(m.visible, "dia berdiri di ruang tunggu"); await go("hall_m"); await wait(6.0); check(c.has("hilang") and not m.visible, "senter mati, dia hilang"); await wait(8.0); check(await use("panel", "gudang_s"), "panel listrik diperiksa"); check(await use("engkol", "gudang_e"), "genset belum mau hidup"); check(await use("catatan_2", "gudang_m"), "catatan di meja genset"); check(await use("baterai_2", "gudang_m"), "baterai di gudang")
	check(await use("pintu_hall", "hall_t"), "pintu lorong dibuka"); await wait(2.2); check(await use("pintu_kantor", "lorong_s"), "kantor masih terkunci"); check(not c.has("pintu_kantor"), "kantor belum terbuka"); check(await use("pintu_loket", "lorong"), "pintu loket dibuka"); await wait(2.2)
func two() -> void:
	check(await use("catatan_1", "loket_m"), "catatan loket"); check(await use("baterai_1", "loket_m"), "baterai loket"); check(await use("sekring", "loket_m"), "sekring diambil"); var n := 0
	while not c.has("listrik") and n < 14:
		n += 1
		if not c.has("terpasang"):
			if not await use("panel", "gudang_s"): break
			continue
		await use("engkol", "gudang_e")
	check(c.has("listrik"), "genset hidup setelah %d engkol" % int(c.f.get("engkol", 0))); await wait(6.0); check(s.lit("hall") and s.lit("lorong") and s.lit("kantor") and s.lit("gudang"), "lampu gedung menyala"); check(not m.hunting, "dia pergi dari tempat terang"); await wait(8.0); check(c.has("berdering"), "telepon berdering")
func three() -> void:
	check(await use("pintu_kantor", "lorong_s"), "kantor terbuka"); await wait(2.2); check(await use("telepon", "kantor_m"), "telepon dijawab"); check(await use("buku", "kantor_m"), "buku dinas dibaca"); check(await use("baterai_3", "kantor_m"), "baterai di kantor"); check(await use("papan", "kantor_p"), "papan hijau diambil"); check(await use("tuas", "kantor_b"), "tuas ditarik"); await wait(9.0); check(c.has("padam") and not s.lit("kantor") and s.yard_level == 0.0, "semua lampu padam"); check(c.has("tuas"), "sinyal hijau")
	check(await use("pintu_peron", "kantor_b"), "pintu peron dibuka"); await wait(2.2); check(await use("palang", "tangga"), "palang dibuka"); await wait(1.8); check(await use("pintu_gerbong", "rel_a"), "pintu gerbong dibuka"); await wait(2.2); check(await use("baterai_4", "gerbong_n"), "baterai di gerbong"); check(await use("lentera", "gerbong_k"), "lentera menyala"); check(await use("catatan_3", "gerbong_k"), "buku saku kondektur"); check(await use("peluit", "gerbong_k"), "peluit diambil"); await wait(10.0); check(c.has("terkurung"), "pintu gerbong tertutup sendiri")
func four() -> void:
	check(await go("tanda"), "kembali ke tanda putih"); check(await use("tanda", "tanda"), "tanda berangkat diberikan"); await wait(1.0); check(c.has("kirim") and s.train_gone() or s.train_on > 0.0, "kereta lewat"); check(not s.prop("rantai").visible, "rantai gerbang jatuh"); await wait(4.0)
	for i in 40:
		if c.film < 0.0: await walk_to(Vector3(0.6, 0, 16.4), 0.3, 3.0)
	check(c.film >= 0.0, "keluar lewat gerbang"); var clips := {}
	for i in 60 * 70:
		step(); if c.reel >= 0 and c.reel < 9: clips[c.reel] = true
		if not game.arriving.is_empty(): break
	check(clips.size() == 7, "enam rekaman diputar, yang terakhir dua bagian (%d)" % clips.size()); check(game.arriving.get("to", 0) == 2 and game.arriving.carry.has("charge"), "lanjut ke Bab 2 dengan sisa baterai"); check(c.saved(true) == 1, "simpanan Bab 1 tetap ada sampai Bab 2 dimulai"); game.arriving = {}
func go_on() -> void:      # closed at the worst moment, opened again from the title page: nothing may be lost for good
	state({"lampu": true, "masuk": true, "hilang": true, "panel": true, "pintu_hall": true, "pintu_loket": true, "sekring": true, "terpasang": true, "engkol": 4}, "gudang", "Engkol gensetnya, empat kali"); c.power_on(); await wait(5.0); check(c.has("listrik") and not c.has("berdering"), "tersimpan sebelum telepon berdering"); var at: Vector3 = p.global_position
	c.f = {}; c.kept = {}; c.due.clear(); c.rebuild(); p.global_position = Vector3(0.6, 0, 9); check(c.resume(), "simpanan terbaca"); check(p.global_position.distance_to(at) < 0.1 and c.has("terpasang"), "lanjut di tempat yang sama"); await wait(8.0); check(c.has("berdering"), "telepon tetap berdering setelah dilanjutkan"); check(s.lit("hall"), "lampu gedung tetap menyala")
	c.forget(); check(not c.saved(true), "simpanan hilang setelah tamat")
func grabbed() -> void:
	var q: Vector3 = p.global_position; p.toggle_torch(); await wait(0.5); m.hunt_from("lorong_u", p, 1.4, 0.0); var k := 0
	while c.falling < 0.0 and k < 3000: p.wish = Vector2.ZERO; step(); k += 1
	check(c.falling >= 0.0, "diam di gelap: tertangkap setelah %.1f detik" % (k * DT)); await wait(8.0); check(c.falling < 0.0 and p.control and p.global_position.distance_to(q) < 0.6, "kembali ke titik simpan terakhir"); check(game.hud.fade < 0.1, "layar terang lagi"); check(int(c.f.get("jatuh", 0)) == 1, "dihitung satu kali")
	# an empty battery always gives a little when it is shaken
	m.call_off(); c.due.clear()
	if not p.torch_up: p.toggle_torch()
	await wait(2.5)
	p.charge = 0.0; await wait(0.5); check(p.brightness() < 0.05, "baterai habis: gelap"); p.shake(); await wait(2.0); check(p.brightness() > 0.2, "dikocok: menyala lagi sebentar (%.2f)" % p.brightness()); await wait(8.0); check(p.brightness() < 0.05, "cahaya darurat habis"); caught = 0
