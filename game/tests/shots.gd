extends Node
## Stills from set places.   godot --path game -- shots <folder> <name> [<name> ...]
var game: Node3D
# where, facing, camera pitch, torch, walking phase (-1 = standing), door lamp level
const AT := {"tembok": [Vector3(0.56, 0, -4.1), 0.88, 0.13, true, -1.0, 0.0], "tembok2": [Vector3(0.50, 0, -4.5), 0.96, 0.08, true, -1.0, 0.0], "peron": [Vector3(0.05, 0, 11.6), 0.0, -0.05, false, -1.0, 1.0], "jalan": [Vector3(0.1, 0, 6.0), 0.0, -0.05, false, 0.2, 1.0], "gerbang": [Vector3(0.6, 0, 11.6), PI, -0.03, false, -1.0, 1.0], "rel": [Vector3(-1.4, 0, 6.0), 1.25, -0.05, false, -1.0, 1.0], "pintu": [Vector3(0.45, 0, -0.35), 0.0, -0.02, true, -1.0, 0.0], "ruang": [Vector3(0.6, 0, -3.6), -0.04, -0.03, true, 0.7, 0.0], "balik": [Vector3(0.9, 0, -8.6), PI, -0.03, true, -1.0, 0.0], "samping": [Vector3(0.6, 0, 7.5), 0.0, -0.08, false, 0.05, 1.0], "sorot_kanan": [Vector3(0.8, 0, -4.5), -0.9, -0.06, true, -1.0, 0.0], "loket": [Vector3(1.8, 0, 4.4), -1.45, -0.03, true, -1.0, 1.0], "gelap_selatan": [Vector3(-0.9, 0, 11.0), 2.35, -0.06, true, -1.0, 1.0], "langit": [Vector3(-1.2, 0, 3.0), 0.5, 0.30, true, -1.0, 1.0], "dekat": [Vector3(0.62, 0, -5.0), -0.02, -0.02, true, -1.0, 0.0]}
func _ready() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); var warm := 14; await get_tree().physics_frame; await get_tree().physics_frame; game.begin(); game.hud.visible = false
	for n in a.slice(2):
		if n.begins_with("warm="): warm = int(n.substr(5)); continue
		if n == "kaca":      # what a thumb sees while playing
			game.hud.visible = true; game.hud.title.visible = false; game.hud.fade = 0.0; game.hud.fade_to = 0.0; game.hud.touch.visible = true; game.hud.touch.alpha = 1.0; game.hud.touch.shown.aksi = true; game.hud.touch.label = "Buka pintu"; game.hud.touch.charge = 0.62; game.hud.touch.shown.kocok = true; game.hud.touch.queue_redraw(); game.hud.say("Jempol kiri untuk berjalan, geser di kanan untuk melihat"); game.hud.tick(1.0, 0.0); game.hud.count(0.03); game.frame(0.01)
			for i in 3: await RenderingServer.frame_post_draw
			shot(a[1], n); game.hud.visible = false; continue
		if n == "judul": game.hud.visible = true; game.hud.title.visible = true; game.hud.fade = 1.0; game.hud.fade_to = 1.0; game.hud.tick(0.0, 0.0); await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; shot(a[1], n); game.hud.visible = false; continue
		if n in ["menu", "atur_grafis", "atur_suara", "atur_kontrol", "atur_tanya", "atur_daftar"]:
			game.hud.visible = true; game.hud.title.visible = false; game.hud.fade = 0.0; game.hud.fade_to = 0.0; game.hud.pause(true)
			if n != "menu": game.hud.settings.open(); game.hud.settings.open_tab("grafis" if n in ["atur_tanya", "atur_daftar"] else n.substr(5))
			if n == "atur_tanya": game.hud.settings.ask(1)
			if n == "atur_daftar": game.hud.settings.fields.height.show_popup()
			game.hud.tick(0.0, 0.0); await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; shot(a[1], n)
			if n == "atur_tanya": game.hud.settings.drop()
			if n == "atur_daftar": game.hud.settings.fields.height.get_popup().hide()
			game.hud.pause(false); game.hud.visible = false; continue
		var close: bool = n in ["muka", "muka_dekat", "muka_jauh"]; var lens := {"muka": [1.15, 38.0], "muka_dekat": [0.62, 34.0], "muka_jauh": [2.6, 38.0]}
		var s: Array = [Vector3(0.25, 0, -0.35), PI - 0.35, -0.02, false, -1.0, 1.0] if close else AT[n]; var p = game.player; p.global_position = s[0]; p.yaw = s[1]; p.wish = Vector2.ZERO; p.torch_up = s[3]; p.lit = s[3]; p.arm = 1.0 if s[3] else 0.0; p.settle = 1.0; p.raise_t = -1.0; p.power = 1.0 if s[3] else 0.0; p.phase = p.START_PHASE; p.cell = 1.0; p.walk = 0.0; game.station.door_level = s[5]; game.station.door_t = -1.0; game.told = {"lampu": 1, "senter": 1, "jalan": 1, "gerbang": 1}; game.lost = -1.0; game.master.visible = n != "balik"; game.master.seen = 0.0; game.master.turn_t = -1.0; game.cam.snap(s[0], s[1]); game.cam.pitch = s[2]; game.cam.aim_w = 1.0 if s[3] else 0.0
		if s[4] >= 0.0: p.walk = 1.0; p.phase = s[4]; p.wish = Vector2(0, 1)
		for i in 90: game.frame(1.0 / 240.0) if s[4] < 0.0 else hold(p, s)
		for i in warm: (game.frame(1.0 / 400.0) if s[4] < 0.0 else hold(p, s)); await RenderingServer.frame_post_draw
		if close:      # his face, seen from in front of him and a little to one side
			var c := Camera3D.new(); add_child(c); var h: Vector3 = (p.skel.global_transform * p.skel.get_bone_global_pose(p.skel.find_bone("head"))).origin + Vector3(0, 0.055, 0); var f := Vector3(-sin(s[1]), 0, -cos(s[1])).rotated(Vector3.UP, 0.42); c.fov = lens[n][1]; c.near = 0.03; c.cull_mask = game.cam.cull_mask; c.environment = game.cam.environment; c.attributes = game.cam.attributes; c.global_position = h + f * lens[n][0]; c.look_at(h + Vector3(0, -0.01, 0)); c.make_current()
			for i in warm: await RenderingServer.frame_post_draw
			shot(a[1], n); c.queue_free(); game.cam.make_current(); print("gambar ", n); continue
		shot(a[1], n); print("gambar ", n, "  ", Time.get_ticks_msec() / 1000.0, " dtk")
	get_tree().quit()
func hold(p, s: Array) -> void: p.wish = Vector2.ZERO; game.frame(1.0 / 400.0); p.global_position = s[0]; p.walk = 1.0; p.phase = s[4]; p.pose(); game.cam.tick(1.0 / 400.0, p, p.torch_up, 0.0)
func shot(d: String, n: String) -> void: get_viewport().get_texture().get_image().save_png("%s/%s.png" % [d, n])
