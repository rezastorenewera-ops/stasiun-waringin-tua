extends "res://tests/tamat.gd"
## Run in an isolated user-data folder with --headless res://lite/main.tscn -- rilis.
func run() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var mix = game.sound
	var settings = preload("res://core/settings.gd")
	check(mix.score and mix.score.playing and mix.score.stream.loop,"musik berulang di judul")
	settings.music = 0.0
	settings.sound()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Musik")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Suasana")),"hujan terpisah dari musik")
	settings.reset("suara")
	settings.sound()
	game.begin()
	for i in 18: mix.tick(0.1,game.cam)
	check(not mix.score and mix.loops.rain_yard.playing, "musik judul selesai, hujan berlanjut")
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
	mix.flat("kertas")
	var room = mix.loops.rain_roof
	var paper = mix.get_child(mix.get_child_count()-1)
	var tap := AudioEffectCapture.new()
	tap.buffer_length = 1.0
	var bus := AudioServer.get_bus_index("Suasana")
	AudioServer.add_bus_effect(bus,tap)
	await get_tree().create_timer(0.22).timeout
	check(peak(tap) > 0.00001, "mixer menerima suara hujan")
	game.toggle_map()
	check(game.hud.pause_view.expanded and room.stream_paused and paper.stream_paused, "peta menjeda hujan dan efek")
	settings.master = 0.6
	game.retune("master")
	check(AudioServer.is_bus_mute(0), "volume berubah saat jeda tetap senyap")
	await get_tree().create_timer(0.15).timeout
	var cursor: float = room.get_playback_position()
	tap.clear_buffer()
	await get_tree().create_timer(0.24).timeout
	check(absf(room.get_playback_position()-cursor) < 0.01 and peak(tap) == 0.0,"hujan senyap dan posisi tetap")
	game.back()
	await get_tree().create_timer(0.24).timeout
	check(not AudioServer.is_bus_mute(0) and room.get_playback_position() > cursor and peak(tap) > 0.00001,"hujan berlanjut dari posisi semula")
	AudioServer.remove_bus_effect(bus,0)
	settings.master = 0.0
	game.pause(true)
	game.pause(false)
	check(AudioServer.is_bus_mute(0),"volume nol tetap senyap setelah lanjut")
	settings.reset("suara")
	settings.sound()
	game.sound.loop("telepon",target,false)
	await preload("res://tests/selesai.gd").finish(game,bad)

func peak(tap: AudioEffectCapture) -> float:
	var frames := tap.get_frames_available()
	if not frames: return -1.0
	var value := 0.0
	for f in tap.get_buffer(frames): value = maxf(value,f.length())
	print("       ",frames," sampel, puncak ",value)
	return value
