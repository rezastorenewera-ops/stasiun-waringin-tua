extends "res://tests/tamat2.gd"
## Plays the last scene (SCENE=penutup) or the bad ending (SCENE=buruk).   SCENE=penutup BOT=tamat4 PARTS="1" tools/tamat.sh
func sees(_q: Vector3) -> bool: return false
func run() -> void:
	await ready_()
	if game.part == 4: await home_()
	else: await seat()
	check(worst_face < 100.0, "wajah tidak pernah menghadap kamera (%.0f derajat dari belakang)" % worst_face); check(stuck == 0.0, "tidak ada tempat macet (%d)" % stuck); print("  waktu main %.0f detik" % t); print("  ", ", ".join(log_)); print("SELESAI, gagal: ", bad); c.forget(); get_tree().quit(1 if bad else 0)
func home_() -> void:
	var done := [false]; c.finished.connect(func() -> void: done[0] = true)
	await wait(20.0); check(p.control and game.hud.fade < 0.05, "berdiri di peron pagi"); check(s.guest.size() == 3 and s.guest[0].visible, "KA 63 di jalur satu"); check(c.prints.multimesh.instance_count > 300, "jejak kaki: %d" % c.prints.multimesh.instance_count); check(await use("kereta", "tanda"), "melihat ke dalam kereta"); await go("luar_k"); check(await use("topi", "kantor_p"), "topi merah"); check(await use("buku", "kantor_m"), "buku dinas dibaca"); check(c.has("buku") and not c.has("tulis"), "baris terakhir kosong"); check(await use("buku", "kantor_m"), "baris terakhir ditulis"); check(c.has("tulis"), "dinas selesai"); await wait(6.0); check(not s.lit("kantor"), "lampu kantor padam"); var n: int = c.saved(true); check(n == 4, "tersimpan sebagai bab %d" % n)
	await go("gerbang"); await walk_to(Vector3(0.55, 0, 13.6)); turn_to(Vector3(0.55, 0, 14.4))
	for i in 90: turn_to(c.find("kamera").at); step()
	check(c.focus.get("id", "") == "kamera", "kamera bisa dikeluarkan"); c.use()
	for i in 60 * 45:
		step(); if done[0]: break
		if i % 240 == 0: await get_tree().physics_frame
	check(done[0], "TAMAT"); check(c.saved(true) == 0, "simpanan dihapus setelah tamat")
func seat() -> void:
	var f0 := ConfigFile.new(); f0.set_value("main", "bab", 3); f0.save(c.file(true)); await wait(7.5); check(p.sit > 0.9, "duduk di kursi 63"); check(c.heads.size() > 30, "%d penumpang" % c.heads.size()); check(m.visible, "dia di ujung gerbong"); var had := 0; var low := 0.0
	for i in 60 * 70:
		step(); had = maxi(had, c.bowed); low = maxf(low, p.bow); if not game.arriving.is_empty(): break
		if i % 240 == 0: await get_tree().physics_frame
	check(had == c.heads.size(), "semua kepala menunduk (%d)" % had); check(low > 0.9, "yang terakhir dia sendiri"); check(game.arriving.get("resume", false) and game.arriving.get("to", 0) == 3, "kembali ke tuas wesel"); game.arriving = {}
