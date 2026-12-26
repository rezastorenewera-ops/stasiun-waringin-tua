extends Node
## What a frame costs: the game's own work and the drawing apart, at a few places, with the flashlight on.   -- ukur [frames]     (compare two versions of the game on the same machine)
var game: Node3D
func _ready() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); var n := int(a[1]) if a.size() > 1 else 12; await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false
	if not "part" in game or game.part == 1: game.begin()
	else: game.arriving = {"carry": {}}; game.warm = 99; game.arrive()
	game.hud.visible = false; game.told = {"lampu": 1, "senter": 1, "jalan": 1, "gerbang": 1}; var p = game.player; get_window().scaling_3d_scale = 1.0; get_window().msaa_3d = Viewport.MSAA_DISABLED; get_window().size = Vector2i(int(a[2]), int(a[3])) if a.size() > 3 else Vector2i(936, 432); await get_tree().process_frame; print("ukuran ", get_viewport().get_texture().get_size(), " 3D x", get_window().scaling_3d_scale, " cermin/hujan sesuai mode ", game.settings.mode if "settings" in game and game.settings else "?")
	if "chapter" in game and game.chapter: game.chapter.live = false; game.chapter.due.clear(); game.chapter.locked = false; game.cam.post = []; p.control = true
	var L: Array = [["peron", 0.1, 9.0, 0.0], ["peron_tengah", 0.1, 5.0, 0.0], ["balik", 0.1, 5.0, PI], ["ruang", 1.6, -5.0, 0.0]] if not "part" in game or game.part == 1 else [["awal", 0.0, -3.0, 0.0], ["tengah", 0.0, -8.0, 0.0]] if game.part == 2 else [["luar", 2.0, -5.0, 0.0], ["jembatan", 0.0, -40.0, 0.0]]
	if a.size() > 6: L = [["%s,%s,%s" % [a[4], a[5], a[6]], float(a[4]), float(a[5]), deg_to_rad(float(a[6]))]]
	for q in L:
		p.global_position = Vector3(q[1], 0, q[2]); if game.station.has_method("height"): p.global_position.y = game.station.height(p.global_position)
		p.yaw = q[3]; p.torch_up = true; p.lit = true; p.arm = 1.0; p.settle = 1.0; p.power = 1.0; p.cell = 1.0; p.raise_t = -1.0; game.cam.snap(p.global_position, q[3]); p.wish = Vector2(0, 0.0)
		for i in 30: game.frame(1.0 / 60.0)
		await get_tree().process_frame; RenderingServer.force_draw(false); await get_tree().process_frame; RenderingServer.force_draw(false); get_viewport().get_texture().get_image()
		var cpu := 0; var draw := 0
		for i in n:
			var c := Time.get_ticks_usec(); game.frame(1.0 / 60.0); cpu += Time.get_ticks_usec() - c; await get_tree().process_frame; c = Time.get_ticks_usec(); RenderingServer.force_draw(false); get_viewport().get_texture().get_image(); draw += Time.get_ticks_usec() - c
		print("ukur %-14s permainan %.2f ms  gambar %.0f ms  %d gambar  %d ribu segitiga" % [q[0], cpu / 1000.0 / n, draw / 1000.0 / n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	get_tree().quit()
