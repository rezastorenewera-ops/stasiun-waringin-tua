extends "res://tests/tamat2.gd"
## Plays chapter three.   SCENE=bab3 BOT=tamat3 PARTS="1 2 3 4 tangkap" tools/tamat.sh
const SO_FAR := {"sorot": true, "gardu": true, "log": true}
func with(more: Array) -> Dictionary:
	var d := SO_FAR.duplicate(); for k in more: d[k] = true
	return d
func dark() -> void: if p.torch_up: p.toggle_torch()
func run() -> void:
	await ready_(); var a := OS.get_cmdline_user_args(); var part: String = a[1] if a.size() > 1 else ""
	if part in ["", "1"]: await one()
	else: await past_pages()
	if part == "2": state(with(["jembatan", "kunci"]), "ujung", "Balik ke darat")
	if part in ["", "2"]: await two()
	if part in ["3", "4"]: state(with(["jembatan", "kunci", "darat"]), "r4", "Buka gembok tuas wesel")
	if part in ["", "3"]: await three()
	if part == "4": await four()
	if part == "tangkap": state(with(["jembatan", "kunci"]), "ujung", "uji"); await grabbed()
	check(lit_moves == 0.0, "tidak pernah terlihat berpindah"); check(worst_face < 100.0, "wajah tidak pernah menghadap kamera (%.0f derajat dari belakang)" % worst_face); check(stuck == 0.0, "tidak ada tempat macet (%d)" % stuck); check(worst_floor < 0.03, "kaki tetap di lantai (%.3f m)" % worst_floor)
	print("  waktu main %.0f detik, tertangkap %d, baterai terendah %.2f" % [t, caught, charge_low]); print("  ", ", ".join(log_)); print("SELESAI, gagal: ", bad); c.forget(); get_tree().quit(1 if bad else 0)
func one() -> void:
	await wait(24.0); check(p.control and c.has("sorot"), "lampu lokomotif hidup sendiri"); check(m.visible and m.deaf, "dia berdiri menatap lampu"); check(c.him.visible, "Kepala Stasiun menunggu di sisi rel"); var first: Vector3 = c.him.global_position
	await walk_to(Vector3(2.4, 0, -6.5)); check(await use("wesel", "wesel"), "tuas wesel dicoba"); check(not c.has("gembok"), "masih digembok"); await go("h0"); await wait(1.0); check(c.him.global_position.distance_to(first) > 1.0, "dia pindah lebih jauh saat tidak dilihat (%s)" % c.him.global_position); await go("h2"); await wait(1.0); check(c.has("gardu"), "masuk gardu"); check(await use("catatan_1", "h2"), "buku jaga"); check(await use("baterai_1", "h2"), "baterai"); check(await use("telepon", "h2"), "telepon diperiksa")
	await go("j0"); check(await use("kunci", "ujung"), "kunci wesel di lentera"); check(c.has("kunci"), "kunci diambil"); await wait(2.0); check(not s.lit("sorot"), "lampu lokomotif mati"); check(caught == 0, "tidak tertangkap (%d)" % caught)
func two() -> void:
	dark(); await wait(2.0); check(m.visible and m.hunting, "dia mulai berjalan (%s)" % m.global_position); await go("b0"); var n := 0.0; var near := 99.0
	while m.global_position.z > -52.6 and n < 80.0 and c.falling < 0.0: p.wish = Vector2.ZERO; turn_to(Vector3(0, 0, m.global_position.z)); step(); n += DT; near = minf(near, m.global_position.distance_to(p.global_position)); if int(n / DT) % 240 == 0: await get_tree().physics_frame
	check(c.falling < 0.0 and caught == 0, "dia lewat setelah %.0f detik, paling dekat %.2f m" % [n, near]); await go("j0"); await walk_to(Vector3(0, 0, -25.6)); await wait(0.5); check(c.has("darat"), "kembali ke darat"); check(caught == 0, "tidak tertangkap (%d)" % caught)
func three() -> void:
	dark(); check(await use("wesel", "wesel"), "gembok dibuka"); check(c.has("gembok"), "terbuka"); await wait(4.0); check(await use("wesel", "wesel"), "tuas ditarik"); await wait(4.0); check(c.has("belok") and s.thrown, "wesel berpindah"); check(absf(s.prop("tuas").rotation_degrees.x - 38.0) < 0.5, "tuas di sisi belok"); await go("wesel")
	for i in 60: turn_to(c.find("tanda").at); step(); if c.focus.get("id", "") == "tanda": break
	check(c.focus.get("id", "") == "tanda", "tanda berangkat"); c.use(); var far := 0.0; var both := false; var back := 0.0
	for i in 60 * 45:
		if not game.arriving.is_empty(): break
		step(); far = maxf(far, s.gone); both = both or (m.visible and c.him.visible); if c.cam.post.size() > 0: back = maxf(back, face_shown())
		if i % 240 == 0: await get_tree().physics_frame
	check(both, "Penelepon dan Kepala Stasiun di belakangnya"); check(far > 25.0, "kereta berbelok (%.0f m)" % far); check(back < 100.0, "wajah tetap tidak terlihat (%.0f)" % back); check(game.arriving.get("to", 0) == 4, "lanjut ke penutup"); game.arriving = {}
func four() -> void:
	dark(); check(await use("wesel", "wesel"), "gembok dibuka"); await wait(3.0); check(await use("telepon", "h2") or c.has("angkat"), "telepon diangkat"); for i in 60 * 14: if game.arriving.is_empty(): step()
	check(c.has("angkat") and game.arriving.get("to", 0) == 5, "menuju akhir buruk"); game.arriving = {}
func grabbed() -> void:
	if not p.torch_up: p.toggle_torch()
	var k := 0
	while c.falling < 0.0 and k < 4200:
		p.wish = Vector2.ZERO; turn_to(m.global_position); step(); k += 1; if k % 240 == 0: await get_tree().physics_frame
	check(c.falling >= 0.0, "menyorot dia di jembatan: tertangkap setelah %.1f detik" % (k * DT)); await wait(8.0); check(c.falling < 0.0 and p.control and game.hud.fade < 0.1, "kembali ke titik simpan"); caught = 0
	state(with([]), "r2", "uji"); await wait(0.5); await walk_to(Vector3(0, 0, -5.7), 0.3, 9.0); check(c.falling >= 0.0 or caught > 0, "menyentuh dia di depan lampu: tertangkap"); await wait(8.0); caught = 0
