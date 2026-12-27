extends Node
## How he comes round when the camera turns.   -- belok angka            the course of a turn: camera, hips, feet
##                                             -- belok <folder> [torch]  pictures through the player's own camera (needs a display)
var game: Node3D; const DT := 1.0 / 60.0; var p
func _ready() -> void: run.call_deferred()
func still(z := 6.0) -> void: p.wish = Vector2.ZERO; p.global_position = Vector3(0.6, 0, z); p.yaw = 0.0; p.spin = 0.0; p.turning = false; p.itch = 0.0; p.walk = 0.0; p.pace = 0.0; game.cam.snap(p.global_position, 0.0); p.feet.fresh = true; for i in 40: game.frame(DT)
func run() -> void:
	var a := OS.get_cmdline_user_args(); await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false; game.begin(); p = game.player; game.chapter.live = false; game.chapter.due.clear(); game.chapter.locked = false; game.cam.post = []; p.control = true; game.hud.visible = false
	if a[1] == "angka":
		for c in [[20, 0.3], [45, 0.25], [90, 0.35], [-90, 0.35], [180, 0.45], [180, 1.2], [-360, 2.0]]:
			still(); var line := ""; var steps := 0; var was := [true, true]; var done := -1.0; var began := -1.0; var worst := 0.0; var face := 0.0
			for i in 240:
				var t := i * DT; game.look = Vector2(deg_to_rad(c[0]) / c[1] * DT if t < c[1] - 0.001 else 0.0, 0); game.frame(DT)
				for k in 2: if p.feet.L[k].held and not was[k]: steps += 1
				if began < 0.0 and (not p.feet.L[0].held or not p.feet.L[1].held): began = t
				was = [p.feet.L[0].held, p.feet.L[1].held]; worst = maxf(worst, maxf(absf(p.feet.ahead(0)), absf(p.feet.ahead(1))) if was[0] and was[1] else 0.0)
				var off: float = angle_difference(p.yaw, game.cam.yaw); face = maxf(face, absf(off)); if absf(off) > 0.08: done = t
				if i % 9 == 0 and i < 150: line += " %d/%d[%d%s,%d%s]" % [rad_to_deg(game.cam.yaw), rad_to_deg(p.yaw), rad_to_deg(p.feet.L[0].dir), "" if was[0] else "^", rad_to_deg(p.feet.L[1].dir), "" if was[1] else "^"]
			print("geser %d dalam %.2f dtk: kaki mulai %.2f, badan sampai %.2f dtk, %d langkah, kamera sampai %d, telapak terpuntir maks %d, badan tertinggal maks %d\n   %s" % [c[0], c[1], began, done, steps, rad_to_deg(game.cam.yaw), rad_to_deg(worst), rad_to_deg(face), line])
		get_tree().quit(); return
	var k := 0; if a.size() > 2: p.toggle_torch(); for i in 200: game.frame(DT)
	still(3.6); RenderingServer.global_shader_parameter_set("exposure", 5.5)
	for i in 100:
		var t := i * DT; game.look = Vector2(deg_to_rad(90) / 0.35 * DT if t < 0.349 else 0.0, 0); game.frame(DT)
		if i % 8 == 0:
			var c: Camera3D = game.cam; var keep := c.global_transform; var fov := c.fov
			for view in 2:
				if view == 1: c.look_at_from_position(p.global_position + Vector3(-1.5, 0.7, 2.0), p.global_position + Vector3.UP * 0.62); c.fov = 40.0
				await get_tree().process_frame; RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_jpg("%s/%d_%02d.jpg" % [a[1], view, k], 0.9)
			c.global_transform = keep; c.fov = fov; k += 1
	get_tree().quit()
