extends "res://tests/tamat.gd"
## Plays chapter two.   SCENE=bab2 BOT=tamat2 PARTS="1 2 3 4 tangkap" tools/tamat.sh
var lit_moves := 0.0; var face_t := -9.0; var in_dark := 0.0
func ready_() -> void: game.stay = true; await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false; c = game.chapter; p = game.player; m = game.master; s = game.station; seed(4); game.arriving = {"carry": {"charge": 0.7}}; game.warm = 99; game.arrive()
func past_pages() -> void:      # the recap comes first, also before a checkpoint
	while not c.leaves.is_empty(): step()
	await wait(0.2)
func defend() -> bool: return false      # light draws him: there is no holding him off here
var saw_caller := false
func step() -> void:
	var before: Vector3 = m.global_position; var vis: bool = m.visible; var seen: bool = sees(before) and s.dim > 0.3; super.step()
	if game.part == 2 and c.reveal_time >= 0.0 and not game.cam.post.is_empty():
		if game.cam.is_position_in_frustum(m.head.global_position):
			saw_caller = true
			if not m.deaf or not c.locked or p.control or not m.visible:
				check(false, "Penelepon dan pemain harus diam saat gambar dekat")
	if c.film < 0.0 and face_shown() > 100.0 and t - face_t > 1.0: face_t = t; print("  wajah %.0f detik %.1f pemain %s yaw %.2f kamera %.2f %s jatuh %.1f terkunci %s face_to %s bab %s" % [face_shown(), t, p.global_position.snapped(Vector3.ONE * 0.1), p.yaw, game.cam.yaw, game.cam.global_position.snapped(Vector3.ONE * 0.1), c.falling, c.locked, p.face_to, c.has("sorot")])
	if c.falling < 0.0 and vis and m.visible and seen and s.dim > 0.3 and before.distance_to(m.global_position) > 0.02 and sees(before): lit_moves = maxf(lit_moves, before.distance_to(m.global_position)); print("  bergerak terlihat ", before.snapped(Vector3.ONE * 0.01), " ke ", m.global_position.snapped(Vector3.ONE * 0.01), " detik %.2f layar %s lit %s kilat %.2f aimed %s cam %s" % [t, m.on_screen(game.cam), c.lit_here(before), s.get("flash"), m.aimed, game.cam.global_position.snapped(Vector3.ONE * 0.1)])
func sees(q: Vector3) -> bool: var d: Vector3 = q + Vector3.UP * 1.3 - game.cam.global_position; return game.cam.is_position_in_frustum(q + Vector3.UP * 1.3) and m.open_line(game.cam.global_position, q + Vector3.UP * 1.3) and (c.lit_here(q) or (p.lit and m.in_beam(p)))
func run() -> void:
	await ready_(); var a := OS.get_cmdline_user_args(); var part: String = a[1] if a.size() > 1 else ""
	if part in ["", "1"]: await one()
	else: await past_pages()
	if part == "2": state({"bangun": true, "surat": true, "daftar": true, "karcis": true, "lubang": true, "pintu_tiga": true}, "m0", "Cari jalan ke gerbong depan")
	if part in ["", "2"]: await two()
	if part == "3": state({"bangun": true, "surat": true, "daftar": true, "karcis": true, "lubang": true, "pintu_tiga": true, "makan": true, "kunci": true, "depan_mati": true, "dapur": true, "pintu_makan": true, "satu": true}, "s0", "Cari jalan ke lokomotif")
	if part in ["", "3"]: await three()
	if part == "4": state({"bangun": true, "surat": true, "daftar": true, "karcis": true, "lubang": true, "pintu_tiga": true, "makan": true, "kunci": true, "depan_mati": true, "dapur": true, "pintu_makan": true, "satu": true, "karsa": true, "berdering": true, "telepon": true, "engkol": true, "kamar4": true, "terkunci": true, "pintu_satu": true}, "g3", "Masuk ke lokomotif")
	if part in ["", "4"]: await four()
	if part == "tangkap": state({"bangun": true, "surat": true, "daftar": true, "karcis": true, "lubang": true, "pintu_tiga": true, "makan": true}, "m1", "uji"); await grabbed()
	check(lit_moves == 0.0, "tidak pernah terlihat berpindah"); check(worst_face < 100.0, "wajah tidak pernah menghadap kamera (%.0f derajat dari belakang)" % worst_face); check(stuck == 0.0, "tidak ada tempat macet (%d)" % stuck); check(worst_floor < 0.03, "kaki tetap di lantai (%.3f m)" % worst_floor)
	print("  waktu main %.0f detik, tertangkap %d, baterai terendah %.2f" % [t, caught, charge_low]); print("  ", ", ".join(log_)); c.forget(); await preload("res://tests/selesai.gd").finish(game, bad)
func one() -> void:
	await wait(3.0); check(p.sit > 0.9, "terbangun di kursi"); await wait(18.0); check(c.has("bangun") and p.sit < 0.1 and p.control, "berdiri"); check(await use("surat"), "kertas di saku dibaca"); check(await use("pintu_tiga", "t5"), "pintu depan dicoba"); check(not c.has("pintu_tiga"), "pintu menolak tanpa karcis"); check(await use("daftar", "t5"), "daftar penumpang"); check(await use("karcis", "t1"), "karcis di kursi 63"); check(await use("tang", "t5"), "karcis dilubangi"); check(c.has("lubang") and m.visible, "dia muncul di belakang"); print("  dia di ", m.global_position)
	check(saw_caller, "Penelepon terlihat tanpa mengejar saat gambar dekat")
	check(game.cam.post.is_empty() and p.control and not m.deaf, "kontrol dan kamera kembali setelah kejutan")
	if p.torch_up: p.toggle_torch()
	check(await use("pintu_tiga", "t5"), "pintu depan dibuka"); await wait(1.2); await go("m0"); check(await walk_to(Vector3(0, 0, -16.0)), "masuk gerbong makan"); await wait(1.0); check(c.has("makan"), "pintu menutup di belakang"); check(caught == 0, "tidak tertangkap (%d)" % caught)
func two() -> void:
	if p.torch_up: p.toggle_torch()
	await walk_to(Vector3(0, 0, -16.2)); await wait(2.0); check(m.visible and m.global_position.distance_to(m.spot("m9")) < 0.6, "dia di bawah lampu depan (%s)" % m.global_position); check(await use("catatan_1", "l1"), "catatan di bar"); check(await use("baterai_1", "m1"), "baterai"); check(await use("kunci", "d2"), "kunci gerbong diambil dari dapur gelap"); check(caught == 0, "aman di dapur")
	check(await use("saklar_dapur", "m2"), "lampu dapur menyala"); check(await use("saklar_depan", "m2"), "lampu depan mati"); await go("l1"); var n := 0.0
	while m.global_position.distance_to(m.spot("d1")) > 0.6 and n < 60.0 and c.falling < 0.0: await wait(0.5); n += 0.5
	check(m.global_position.distance_to(m.spot("d1")) < 0.6, "dia pindah ke dapur setelah %.1f detik" % n); await go("m2"); await go("r3"); check(await use("pintu_makan", "m9"), "pintu kelas satu dibuka"); await wait(1.4); await walk_to(Vector3(0, 0, -32.6)); await wait(1.0); check(c.has("satu"), "sampai di kelas satu"); check(caught == 0, "tidak tertangkap (%d)" % caught)
func three() -> void:
	check(await use("pintu_satu", "s7"), "pintu lokomotif dicoba"); check(not c.has("pintu_satu"), "belum mau dibuka"); check(await use("catatan_2", "k1m"), "surat Karsa"); await wait(6.0); check(c.has("berdering"), "telepon berdering"); check(await use("telepon", "k1"), "telepon dijawab"); check(await use("engkol", "k1"), "engkol diambil"); check(await use("baterai_2", "k2"), "baterai kedua")
	if p.torch_up: p.toggle_torch()
	check(await use("saklar_kamar", "s4"), "lampu kamar empat menyala"); await go("s6"); var n := 0.0
	while not c.caged() and n < 90.0 and c.falling < 0.0: await wait(0.5); n += 0.5
	check(c.caged(), "dia masuk ke kamar setelah %.1f detik (%s)" % [n, m.global_position]); check(await use("pintu_kamar_4", "s5"), "pintunya dikunci"); check(c.has("terkunci"), "terkunci"); check(await use("pintu_satu", "s7"), "pintu lokomotif dibuka"); await wait(1.2); await walk_to(Vector3(0, 0, -49.9)); await wait(1.0); check(c.has("loko"), "sampai di lokomotif"); check(caught == 0, "tidak tertangkap (%d)" % caught)
func four() -> void:
	await walk_to(Vector3(0, 0, -50.0)); await wait(0.6); check(c.has("loko") and s.bridge > 0.0, "jembatan mendekat (%.0f m)" % s.bridge); check(await use("catatan_3", "e2"), "laporan masinis")
	for i in 4: check(await use("rem", "e2"), "rem %d" % i); await wait(1.7)
	check(c.has("rem"), "rem tangan penuh"); var n := 0.0
	while s.speed > 0.01 and n < 40.0: await wait(0.5); n += 0.5
	check(s.bridge > 2.0 and s.bridge < 12.0, "berhenti %.1f m sebelum jembatan" % s.bridge)
	for i in 60 * 20:
		if game.arriving.is_empty(): step()
		else: break
	check(game.arriving.get("to", 0) == 3, "lanjut ke bab tiga"); game.arriving = {}
	# the other way: doing nothing
	state({"bangun": true, "surat": true, "karcis": true, "lubang": true, "pintu_tiga": true, "makan": true, "satu": true, "terkunci": true, "engkol": true, "pintu_satu": true, "loko": true}, "e0", "uji"); await wait(80.0); check(int(c.f.get("jatuh", 0)) == 1 or c.time_left > 60.0, "terlambat: diulang dari lokomotif"); await wait(6.0); check(p.control and game.hud.fade < 0.2, "bisa dicoba lagi")
func grabbed() -> void:
	if not p.torch_up: p.toggle_torch()
	await wait(1.0); var k := 0
	while c.falling < 0.0 and k < 4200: p.wish = Vector2.ZERO; turn_to(m.global_position); step(); k += 1
	check(c.falling >= 0.0, "menyorot dia: tertangkap setelah %.1f detik" % (k * DT)); await wait(8.0); check(c.falling < 0.0 and p.control and game.hud.fade < 0.1, "kembali ke titik simpan"); caught = 0
	if p.torch_up: p.toggle_torch()
	await wait(1.0); await walk_to(Vector3(-0.5, 0, -21.8)); c.switch("depan"); await wait(1.4); c.switch("dapur"); await wait(1.4); await go("l1"); await wait(25.0); check(c.falling < 0.0, "diam di gelap: dia tidak datang"); caught = 0
