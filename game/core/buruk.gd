extends "res://core/bab2.gd"
## The bad ending, "Kursi ke-63": what the camera kept of it. Then back to the switch: the choice can be made again.
var at_lens := -1.0
var heads: Array = []; var bowed := 0; var next := 0.0
func _init() -> void: super._init(); part = 5
func keep(_where: String, _quiet := false) -> void: pass      # the night was saved at the switch
func opening() -> void:
	player.torch_up = false; player.lit = false; player.arm = 0.0; player.power = 0.0; player.draining = false; seat(true); hud.fade = 1.0; hud.fade_to = 1.0; aim("", false); station.prop("karcis").visible = false; heads = station.heads.filter(func(h: Array) -> bool: return h[7] == "tiga"); heads.sort_custom(func(a: Array, b: Array) -> bool: return (a[2] as Transform3D).origin.z < (b[2] as Transform3D).origin.z)
	for h in heads: station.set_head(h, Vector2(0.0, 0.05))
	bowed = 0; film = 0.0; next = 7.0; cam.post = [Vector3(-0.283, 1.82, -1.16), Vector3(0.667, 1.08, -3.3), 56.0]; after(1.2, func() -> void: hud.card("Ada satu rekaman lagi di kameramu.", 3.4, true)); after(5.4, func() -> void: hud.veil(0.0, 0.01); hud.fade = 0.0; hud.rec(true, "23:47:00"); sound.flat("rec", -8.0); sound.loop("pita", null, true, 1.0, -14.0); master.visible = true; master.deaf = true; master.hunting = false; master.stand(Vector3(0, 0, -13.2), Vector3(0, 0, 0)))
func after_restore() -> void: pass
func replay(dt: float) -> void:
	film += dt; cam.rock = station.sway; player.cam_pitch = 0.0; if film > 5.4: hud.rec_time("23:47:00", film - 5.4)
	if at_lens >= 0.0:
		at_lens += dt
		var head: Vector3 = master.head.global_position + Vector3.UP * 0.08
		var snap := smoothstep(0.0,0.23,at_lens)
		var recoil := smoothstep(0.22,1.35,at_lens)
		var distance := 1.28 - snap * 0.49 + recoil * 0.26
		var eye := head + Vector3(0.29,0.015,0.41) * distance
		cam.post = [eye,head,48.0 + recoil * 4.0]
	if film > next and bowed < heads.size():      # from the front of the carriage to the back, one after the other
		station.set_head(heads[bowed], Vector2(0.0, heads[bowed][4])); bowed += 1; next = film + lerpf(0.55, 0.10, float(bowed) / heads.size()); if bowed == heads.size(): last()
	player.bow = move_toward(player.bow, 1.0 if bowed == heads.size() and film > next + 2.2 else 0.0, dt * 0.8)
func last() -> void:
	after(1.4, func() -> void: station.blink(0.2); sound.at("dia_basah_0", Vector3(0, 0.1, -3.4), 0.0); after(0.10, func() -> void: master.stand(Vector3(0.0, 0, -3.3), Vector3(0.88, 0, -2.4))))
	# One last cut from the security tape to the caller at the lens.
	after(6.9, func() -> void: sound.hush(1.45))
	after(7.84, func() -> void:
		at_lens = 0.0
		sound.at("kaca",master.head.global_position,-5.5,0.86)
		Settings.hum(110,0.5))
	after(5.0, func() -> void: hud.tell("\"Enam puluh tiga.\"", 2.6, "Penelepon")); after(8.2, func() -> void: hud.tell("\"Lengkap.\"", 2.6, "Penelepon")); after(10.6, func() -> void: hud.rec(false, ""); hud.fade = 1.0; hud.veil(1.0, 0.01); sound.loop("pita", null, false); sound.loop("kereta_dalam", null, false); sound.flat("padam", 0.0); finished.emit())
	after(12.4, func() -> void: hud.card("Di daftar penumpang, nama Mbah sudah dicoret.\nDi baris ke-63 sekarang ada namamu.", 5.0, true)); after(18.6, func() -> void: hud.card("Akhir buruk: Kursi ke-63", 3.2, true)); after(23.0, func() -> void: hud.card("Teleponnya bunyi lagi.\nKali ini kamu bisa milih yang lain.", 4.0, true)); after(28.2, func() -> void: player.bow = 0.0; next_chapter_again())
func next_chapter_again() -> void: var kept_there := saved(Settings.testing()) == 3; game.go(3, {} if kept_there else {"charge": 0.7}, kept_there)
