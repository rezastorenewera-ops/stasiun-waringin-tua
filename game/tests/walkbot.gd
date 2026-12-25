extends Node
## Walks the chapter's first two places without a player.   godot --headless --path game -- walkbot   (walk, light, scare)   or   -- walkbot kamera   or   -- walkbot menu
var game: Node3D; const DT := 1.0 / 60.0
var bad := 0; var worst_slip := 0.0; var slips: Array[float] = []
func check(ok: bool, what: String) -> void: print(("  ok   " if ok else "  GAGAL ") + what); bad += 0 if ok else 1
func _ready() -> void: run.call_deferred()
func go(seconds: float, wish: Vector2, turn := 0.0, brisk := false) -> void:
	for i in int(seconds / DT): game.player.wish = wish; game.player.brisk = brisk; game.look = Vector2(turn * DT, 0); step()
var foot_was: Array = []; var strikes := 0; var travelled := 0.0
func step() -> void:
	var p = game.player; var a: Vector3 = p.global_position; game.frame(DT); travelled += a.distance_to(p.global_position); var g := []
	for b in p.b_foot: g.append((p.skel.global_transform * p.skel.get_bone_global_pose(b)).origin)
	if foot_was.size() == 4 and p.walk > 0.98 and absf(angle_difference(p.yaw, yaw_was)) < 0.0005:
		for i in 2:      # flat on the ground = ankle and ball of the foot both at their lowest; how far does the sole slide in this frame?
			if g[i].y < flat_y[i] + 0.004 and g[i + 2].y < flat_y[i + 2] + 0.004: var s := Vector2(g[i + 2].x - foot_was[i + 2].x, g[i + 2].z - foot_was[i + 2].z).length(); slips.append(s); worst_slip = maxf(worst_slip, s); flat_frames += 1
	yaw_was = p.yaw; foot_was = g
var yaw_was := 0.0; var flat_y := [0.1, 0.1, 0.1, 0.1]; var flat_frames := 0
func run() -> void:
	await get_tree().physics_frame; await get_tree().physics_frame
	var p = game.player; p.stepped.connect(func(_f: int, _k: float) -> void: strikes += 1); game.begin()
	if OS.get_cmdline_user_args().has("menu"): await menu(); print("SELESAI, gagal: ", bad); get_tree().quit(1 if bad else 0); return
	if OS.get_cmdline_user_args().has("kamera"): cameras(p); print("SELESAI, gagal: ", bad); get_tree().quit(1 if bad else 0); return
	for i in 4:
		var m := 9.0
		for f in 60: m = minf(m, foot_height(i, f / 60.0))
		flat_y[i] = m
	var c0 := Time.get_ticks_usec(); go(1.0, Vector2.ZERO); print("satu frame logika: %.2f ms" % ((Time.get_ticks_usec() - c0) / 60000.0))
	go(3.0, Vector2(0, 1)); var z0: float = p.global_position.z; var t0 := travelled; var s0 := strikes; go(6.0, Vector2(0, 1)); check(absf((travelled - t0) / 6.0 - p.walk_speed) < 0.02, "kecepatan jalan %.3f m/s" % ((travelled - t0) / 6.0)); check(absi(strikes - s0 - 10) <= 1, "langkah dalam 6 dtk: %d" % (strikes - s0)); check(p.global_position.z < z0 - 5.8, "maju ke utara")
	slips.sort(); var sum := 0.0; for s in slips: sum += s
	check(slips.size() > 60 and sum / maxi(slips.size(), 1) * 60.0 * 0.30 < 0.015, "telapak yang menapak bergeser %.1f mm per langkah (terburuk %.1f mm/frame, %d sampel)" % [sum / maxi(slips.size(), 1) * 60.0 * 0.30 * 1000.0, worst_slip * 1000.0, slips.size()])
	while p.global_position.z > -0.3 and travelled < 40.0: go(0.1, Vector2(clampf((0.55 - p.global_position.x) * 2.0, -0.4, 0.4), 1))
	check(p.global_position.z <= -0.3, "sampai di ambang pintu  %s" % p.global_position); check(game.station.door_t > 0.0, "lampu pintu mulai mati"); go(2.0, Vector2.ZERO); p.toggle_torch(); go(3.2, Vector2.ZERO)
	check(p.brightness() > 0.99, "senter menyala"); var err := rad_to_deg(p.beam_dir().angle_to((p.aim_at - p.beam_from()).normalized())); check(err < 1.6, "sorot tepat ke titik pandang (%.2f derajat)" % err)
	var worst := 0.0
	for q in [Vector2(0.5, 0.0), Vector2(-1.0, 0.0), Vector2(0.5, 0.25), Vector2(0.0, -0.5), Vector2(0.0, 0.25)]:
		for i in 60: game.look = q * DT; step()
		for i in 70: step()
		worst = maxf(worst, rad_to_deg(p.beam_dir().angle_to((p.aim_at - p.beam_from()).normalized())))
	check(worst < 3.0, "sorot ikut pandangan ke segala arah (terburuk %.2f derajat)" % worst); game.cam.yaw = 0.0; game.cam.pitch = -0.05
	check(game.master.visible, "dia berdiri di ruang tunggu"); var far0: Vector3 = game.master.global_position; for i in 900: go(DT, Vector2(clampf((0.75 - p.global_position.x) * 2.0, -0.5, 0.5), 1)); if not game.master.visible: break
	check(not game.master.visible, "dia hilang saat senter mati, jarak %.2f m" % p.global_position.distance_to(far0)); check(p.brightness() < 0.05, "gelap saat dia hilang"); go(2.5, Vector2.ZERO); check(p.brightness() > 0.9, "senter hidup lagi")
	for d in [Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1), Vector2(0.7, 0.7), Vector2(-0.7, -0.7)]: go(5.0, d)      # into the walls
	var q: Vector3 = p.global_position; check(q.x > -1.5 and q.x < 6.6 and q.z < 2.6 and q.z > -14.2, "tidak menembus dinding  %s" % q)
	p.toggle_torch(); go(1.5, Vector2.ZERO); check(p.brightness() < 0.01 and p.arm < 0.01, "senter mati, lengan turun"); print("SELESAI, gagal: ", bad); get_tree().quit(1 if bad else 0)
func foot_height(i: int, ph: float) -> float: var p = game.player; var a: float = p.phase; var w: float = p.walk; p.phase = ph; p.walk = 1.0; p.pose(); var y: float = (p.skel.global_transform * p.skel.get_bone_global_pose(p.b_foot[i])).origin.y; p.phase = a; p.walk = w; p.pose(); return y

# through the doorway and along the walls: the picture must never jump
func cameras(p) -> void:
	var worst := 0.0; var where := Vector3.ZERO; var walls := 0; var close := 9.0; var frames := 0; var blocked := 0; var big: Array[String] = []
	for torch in [true, false]:
		if p.torch_up != torch: p.toggle_torch(); go(3.0, Vector2.ZERO)
		for x in [0.25, 0.55, 0.95]:
			for back in [false, true]:
				p.global_position = Vector3(x, 0, -7.0 if back else 2.0); p.yaw = PI if back else 0.0; game.cam.snap(p.global_position, p.yaw); game.cam.aim_w = 1.0 if torch else 0.0; go(0.5, Vector2.ZERO); var was: Vector3 = game.cam.global_position; var mine: Vector3 = p.global_position
				for i in 480:
					game.look = Vector2(sin(i * 0.013 + x * 9.0) * 0.004, 0.0); p.wish = Vector2(clampf(((x if absf(p.global_position.z + 2.3) < 1.5 else 0.6) - p.global_position.x) * 2.0 * (-1.0 if back else 1.0), -0.4, 0.4), 1); step(); frames += 1
					var c: Vector3 = game.cam.global_position; var jump: float = ((c - was) - (p.global_position - mine)).length(); was = c; mine = p.global_position
					if jump > worst: worst = jump; where = p.global_position
					if jump > 0.10: big.append("%s z %.2f x %.2f %s side %.2f room %.2f  %.0f mm" % ["senter" if torch else "bebas", p.global_position.z, p.global_position.x, "keluar" if back else "masuk", game.cam.side, game.cam.room, jump * 1000.0])
					if game.cam.inside_wall(c): walls += 1; if walls < 6: print("      dinding: z %.2f x %.2f kamera %s side %.2f room %.2f" % [p.global_position.z, p.global_position.x, c, game.cam.side, game.cam.room])
					var d: float = c.distance_to(p.global_position + Vector3.UP * 1.5); close = minf(close, d); blocked += 1 if d < 0.6 else 0
	for b in big.slice(0, 14): print("      ", b)
	check(worst < 0.10, "kamera tidak meloncat (terbesar %.0f mm per frame, di %s)" % [worst * 1000.0, where]); check(walls == 0, "kamera tidak masuk dinding (%d dari %d frame)" % [walls, frames]); check(blocked < frames * 0.01, "kepala tidak menutupi layar (terdekat %.2f m, %d frame)" % [close, blocked])
	if not p.torch_up: p.toggle_torch(); go(3.0, Vector2.ZERO)

# a mouse on the pause menu, at several window shapes: every button must answer where it is drawn
func menu() -> void:
	const Settings = preload("res://core/settings.gd"); var hud = game.hud; var kept := [Settings.quality, Settings.mouse, Settings.volume, Settings.window]
	for size in [Vector2i(640, 360), Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2560, 1080)]:
		get_window().size = size; game.pause(true); for i in 3: await get_tree().process_frame
		for i in [2, 1, 0]: Settings.quality = (i + 1) % 3; await click(hud.picks[i]); check(Settings.quality == i, "%s: klik %s" % [size, Settings.NAMES[i]])
		var v: Control = hud.menu.get_child(0); var low := 0.0
		for c in v.get_children(): low = maxf(low, (c.get_global_transform_with_canvas() * Vector2(0, c.size.y)).y)
		check(low < get_viewport().get_visible_rect().size.y, "%s: menu muat di layar" % size)
		await click(v.get_child(2)); check(game.state == game.PLAY and not hud.menu.visible, "%s: klik Lanjutkan" % size)
	Settings.quality = kept[0]; Settings.mouse = kept[1]; Settings.volume = kept[2]; Settings.window = kept[3]; Settings.write()
func click(c: Control) -> void:
	var at: Vector2 = c.get_global_transform_with_canvas() * (c.size * 0.5); var m := InputEventMouseMotion.new(); m.position = at; m.global_position = at; get_viewport().push_input(m, true); await get_tree().process_frame
	for down in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at; e.global_position = at; get_viewport().push_input(e, true)
	await get_tree().process_frame
