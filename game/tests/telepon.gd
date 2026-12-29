extends "res://tests/tamat.gd"
## godot --headless --path game --rendering-method gl_compatibility res://lite/main.tscn -- telepon
func run() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	game.begin()
	c = game.chapter
	p = game.player
	var hud = game.hud
	hud.tell("Kok tahu ketukan Mbah?")
	check(hud.line.text == "(Kok tahu ketukan Mbah?)" and not hud.speaker.visible and hud.speaker.text.is_empty(),"pikiran hanya diapit kurung")
	hud.tell("“Nak?”",3.0,"Ibu")
	check(hud.line.text == "Nak?" and hud.speaker.visible and hud.speaker.text == "IBU", "nama kembali saat bicara")
	hud.tell("(Masih di sini.)")
	check(hud.line.text == "(Masih di sini.)" and not hud.speaker.visible,"tanpa kurung ganda")
	hud.tell("Iya, Bu.",2.0,"Aku")
	check(hud.line.text == "Iya, Bu." and hud.speaker.visible and hud.speaker.text == "AKU","ucapan tokoh utama tetap bernama")
	c.leaves.clear()
	c.due.clear()
	c.live = false
	hud.story("")
	hud.fade = 0
	hud.veil(0.0,0.0)
	p.global_position = Vector3(5.7,0,8.15)
	p.yaw = PI
	p.rotation.y = PI
	game.cam.snap(p.global_position,PI)
	c.aim("Angkat telepon di kantor kepala stasiun")
	game.toggle_map()
	var chart = hud.pause_view.chart
	check(chart.points.has("kantor") and not "targets" in chart, "peta hanya menunjukkan denah")
	game.back()
	var prop: Node3D = game.station.prop("gagang")
	var rest := prop.global_transform
	var last := rest.origin
	var jump := 0.0
	var gap := 0.0
	var held := false
	var elbow := true
	game.cam.pitch = -0.26
	p.torch_up = true
	p.lit = true
	p.arm = 1.0
	p.settle = 1.0
	var blocked := 0
	for i in 45:
		game.frame(1.0/30.0)
		var sight := PhysicsRayQueryParameters3D.create(game.cam.pivot,game.cam.global_position,1)
		if not game.cam.space.intersect_ray(sight).is_empty(): blocked += 1
	check(blocked == 0,"kamera di sisi dalam dinding kantor (%d frame terhalang)" % blocked)
	c.phone()
	for i in 540:
		game.frame(1.0/30)
		hud.cinematic = c.locked
		hud.tick(1.0/30,0.0)
		jump = maxf(jump,prop.global_position.distance_to(last))
		last = prop.global_position
		if i == 17: check(not game.cam.post.is_empty(),"kamera menampilkan tangan sebelum gagang diangkat")
		if p.receiver:
			gap = maxf(gap,p.bone_at("finger3-1.L").distance_to(prop.global_position))
		if p.lift == 1.0:
			held = true
			elbow = elbow and p.bone_at("lowerarm01.L").y < p.bone_at("upperarm01.L").y
		if i == 165:
			check(hud.speaker.text == "PENELEPON" and not "aim_box" in hud, "pembicara jelas tanpa tujuan ganda")
			check(not game.cam.post.is_empty(), "gambar dekat dari sisi gagang")
			game.pause(true)
			var left: float = hud.line_t
			hud.tick(3.0,0.0)
			check(hud.line_t == left and not hud.captions.visible, "dialog berhenti saat jeda")
			game.back()
	check(gap < 0.08,"tangan mengikuti gagang sejak di meja (maksimal %.3f m)" % gap)
	check(held and elbow, "siku di bawah bahu selama menelepon")
	check(jump < 0.12, "gagang bergerak tanpa loncatan (%.3f m)" % jump)
	check(prop.global_transform.is_equal_approx(rest) and not p.receiver, "gagang kembali ke dudukan")
	check(p.control and game.cam.post.is_empty() and c.has("telepon"), "kamera dan kontrol pulih")
	c.forget()
	await preload("res://tests/selesai.gd").finish(game,bad)
