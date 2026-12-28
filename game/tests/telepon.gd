extends "res://tests/tamat.gd"
## godot --headless --path game --rendering-method gl_compatibility res://lite/main.tscn -- telepon
func run() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	game.begin()
	c = game.chapter
	p = game.player
	var hud = game.hud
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
	check(chart.targets.size() == 1 and chart.points.has("kantor"), "peta menandai telepon kantor")
	game.back()
	var prop: Node3D = game.station.prop("gagang")
	var rest := prop.global_transform
	var last := rest.origin
	var jump := 0.0
	var held := false
	var elbow := true
	c.phone()
	for i in 540:
		game.frame(1.0/30)
		hud.cinematic = c.locked
		hud.tick(1.0/30,0.0)
		jump = maxf(jump,prop.global_position.distance_to(last))
		last = prop.global_position
		if p.lift == 1.0:
			held = true
			elbow = elbow and p.bone_at("lowerarm01.L").y < p.bone_at("upperarm01.L").y
		if i == 165:
			check(hud.speaker.text == "PENELEPON" and hud.aim_box.modulate.a < 0.01, "pembicara jelas tanpa tujuan ganda")
			check(not game.cam.post.is_empty(), "gambar dekat dari sisi gagang")
			game.pause(true)
			var left: float = hud.line_t
			hud.tick(3.0,0.0)
			check(hud.line_t == left and not hud.captions.visible, "dialog berhenti saat jeda")
			game.back()
	check(held and elbow, "siku di bawah bahu selama menelepon")
	check(jump < 0.12, "gagang bergerak tanpa loncatan (%.3f m)" % jump)
	check(prop.global_transform.is_equal_approx(rest) and not p.receiver, "gagang kembali ke dudukan")
	check(p.control and game.cam.post.is_empty() and c.has("telepon"), "kamera dan kontrol pulih")
	c.forget()
	await preload("res://tests/selesai.gd").finish(game,bad)
