extends Node
## Pictures of chosen moments, and with "ui" of the screens over them (SENTUH=1 shows the touch controls).   -- foto <folder> <list.json> <part> <of>     list: [{n, x, z, yaw (deg), pitch, torch, lamps[], doors[], dia[x,z,yaw], eye[x,y,z], at[x,y,z], train, dark}]
var game: Node3D
func _ready() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); await get_tree().physics_frame; await get_tree().physics_frame
	RenderingServer.render_loop_enabled = false      # only the two frames of each picture are drawn; needs --fixed-fps 60 and no GPU particles in the game
	if game.part == 1: game.begin()
	else: game.arriving = {"carry": {}}; game.warm = 99; game.arrive()
	game.hud.visible = false; var p = game.player; var s = game.station; if game.get("chapter") and game.chapter: game.chapter.live = false; game.chapter.due.clear(); game.chapter.locked = false; game.cam.post = []
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string(a[2])); game.told = {"lampu": 1, "senter": 1, "jalan": 1, "gerbang": 1}; game.master.visible = false
	for i in range(int(a[3]), all.size(), int(a[4])):
		var q: Dictionary = all[i]; var yaw := deg_to_rad(q.get("yaw", 0.0)); var up: bool = q.get("torch", true)
		p.global_position = Vector3(q.get("x", 0.6), 0, q.get("z", 9.0)); p.global_position.y = s.height(p.global_position); p.yaw = yaw; p.wish = Vector2.ZERO; p.torch_up = up; p.lit = up; p.arm = 1.0 if up else 0.0; p.settle = p.arm; p.power = p.arm; p.cell = 1.0; p.cell_curve = []; p.walk = 0.0; p.raise_t = -1.0
		for n in s.house: s.lamp(n, n in q.get("lamps", []), true)
		for n in s.doors: s.set_open(n, 1.0 if Array(q.get("doors", [])).any(func(d: String) -> bool: return n.begins_with(d)) else 0.0)
		if s.get("tube_level") != null: s.yard_level = 0.0 if q.get("dark", false) else 1.0; s.tube_level = [0.0, 0.0] if q.get("dark", false) else [1.0, 1.0]
		if q.has("set"): for k in q.set: s.set(k, q.set[k])
		if s.has_method("turn_heads"): s.turn_heads(p.global_position, q.get("heads", 0.0))
		p.sit = q.get("sit", 0.0)
		game.master.visible = q.has("dia"); if q.has("dia"): game.master.global_position = Vector3(q.dia[0], 0, q.dia[1]); game.master.global_position.y = s.height(game.master.global_position); game.master.rotation.y = deg_to_rad(q.dia[2]); game.master.seen = 0.0; game.master.turn_t = -1.0
		if q.has("train"): s.rush(q.train, 0.0)
		if q.has("park"): s.park(q.park)
		await get_tree().physics_frame; await get_tree().physics_frame; game.cam.snap(p.global_position, yaw); game.cam.pitch = q.get("pitch", 0.0); game.cam.aim_w = p.arm
		for k in 40: game.frame(1.0 / 60.0)
		if q.has("ui"): await screen(q)
		if q.has("eye"): game.cam.global_position = Vector3(q.eye[0], q.eye[1], q.eye[2]); game.cam.look_at(Vector3(q.at[0], q.at[1], q.at[2])); game.cam.fov = q.get("fov", 60.0); s.tick(0.0, game.cam, p)
		RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [a[1], i, q.get("n", "")], 0.92); print("beban %s: %d gambar, %d ribu segitiga" % [q.get("n", ""), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000]); RenderingServer.render_loop_enabled = false
	get_tree().quit()
func screen(q: Dictionary) -> void:      # story screens: "main" (aim, thought, prompt), "catatan", "rekaman", "tamat", "jatuh"
	var h = game.hud; var c = game.chapter; h.visible = true; h.fade = 0.0; h.fade_to = 0.0; c.live = true; c.f = q.get("f", {}); c.kept = {"f": c.f, "at": game.player.global_position, "yaw": game.player.yaw, "charge": q.get("charge", 0.6), "goal": "", "where": "uji", "torch": q.get("torch", true)}; c.restore()
	h.fade = 0.0; h.fade_to = 0.0; h.story(""); h.close_journal(); h.pause(false)
	if c.reading: c.close()
	h.touch.visible = preload("res://core/settings.gd").touch; h.fps.text = ""
	match q.ui:
		"catatan": c.read(q.id)
		"rekaman", "tamat": c.ending()
		"halaman": h.fade = 1.0; h.fade_to = 1.0; h.story(c.Told.AFTER[int(q.hal)] if q.get("akhir", false) else c.Told.BEFORE[int(q.get("bab", c.part))][int(q.hal)])
		"buku": h.pause(true); c.aim(q.get("tuju", "")); h.journal(c.journal())
		"tujuan": c.aim(q.tuju)
		"jatuh": h.fade = 1.0; h.fade_to = 1.0; h.card(q.text, 4.0, true)
	if q.get("goal", "") != "": h.goal(q.goal)
	if q.get("tell", "") != "": h.tell(q.tell, 5.0)
	if q.has("dia"): game.master.visible = true; game.master.global_position = Vector3(q.dia[0], s_height(q), q.dia[1]); game.master.rotation.y = deg_to_rad(q.dia[2]); c.due.clear()
	for k in int(q.get("sec", 1.0) * 60.0): game.frame(1.0 / 60.0); h.tick(1.0 / 60.0, 60.0); h.touch.charge = game.player.charge; h.touch.shown.kocok = game.player.charge < 0.16; h.touch.tick(1.0 / 60.0)
func s_height(q: Dictionary) -> float: return game.station.height(Vector3(q.dia[0], 0, q.dia[1]))
