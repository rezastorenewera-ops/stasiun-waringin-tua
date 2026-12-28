extends "res://tests/tamat.gd"
## Run in an isolated user-data folder with --headless res://lite/main.tscn -- rilis.
func run() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	game.begin()
	c = game.chapter
	p = game.player
	c.leaves.clear()
	c.due.clear()
	c.live = false
	c.locked = false
	p.control = true
	game.hud.story("")
	c.forget()
	c.keep("Peron",true)
	c.keep("Lorong",true)
	c.keep("Loket",true)
	check(c.latest(true).data.where == "Loket", "checkpoint terbaru terpilih")
	var bad_save := ConfigFile.new()
	bad_save.set_value("main","bab",99)
	bad_save.save(c.file(true))
	check(c.saved(true) == 1 and c.resume() and c.kept.where == "Lorong", "simpanan rusak kembali ke cadangan")
	bad_save.set_value("main","bab",3)
	bad_save.save(c.file(true))
	check(c.saved(true) == 1, "bab tanpa data pemain ditolak")
	c.keep("Peron",true)
	check(c.latest(true).data.where == "Peron", "bisa menyimpan kembali sesudah pemulihan")
	c.forget()
	check(c.saved(true) == 0 and not FileAccess.file_exists(c.file(true)+".bak"), "tamat menghapus cadangan")
	c.things.clear()
	var target: Vector3 = p.global_position + Vector3.UP + Vector3.FORWARD
	game.cam.yaw = 0.0
	c.thing("uji",target,func() -> String: return "Ambil",func() -> void: pass,1.0)
	c.seek()
	check(c.focus.get("id","") == "uji", "aksi masuk jangkauan")
	p.global_position.z += 0.05
	c.seek()
	check(c.focus.get("id","") == "uji","aksi tidak berkedip di batas")
	p.global_position.z += 0.2
	c.seek()
	check(c.focus.is_empty(),"aksi hilang di luar jangkauan")
	game.sound.loop("telepon",target,true)
	var ring = game.sound.going.telepon
	game.hud.note("Buku","Teks")
	game.pause(true)
	for i in 3: await get_tree().physics_frame
	check(not ring.playing and not game.hud.sheet.visible,"jeda sebelum dering pertama dan kertas tersembunyi")
	game.back()
	for i in 3: await get_tree().physics_frame
	check(ring.playing and game.hud.sheet.visible,"suara dan kertas kembali")
	game.pause(true)
	check(ring.stream_paused,"dering yang sedang berbunyi berhenti saat jeda")
	game.back()
	check(not ring.stream_paused,"dering dilanjutkan")
	game.hud.close_note()
	game.sound.loop("telepon",target,false)
	await preload("res://tests/selesai.gd").finish(game,bad)
