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
	if OS.get_cmdline_user_args().has("menu"): await menu(); await preload("res://tests/selesai.gd").finish(game, bad); return
	if OS.get_cmdline_user_args().has("sentuh"): await thumbs(p); await preload("res://tests/selesai.gd").finish(game, bad); return
	if OS.get_cmdline_user_args().has("kamera"): await cameras(p); await preload("res://tests/selesai.gd").finish(game, bad); return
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
	p.toggle_torch(); go(1.5, Vector2.ZERO); check(p.brightness() < 0.01 and p.arm < 0.01, "senter mati, lengan turun"); await preload("res://tests/selesai.gd").finish(game, bad)
func foot_height(i: int, ph: float) -> float: var p = game.player; var a: float = p.phase; var w: float = p.walk; p.phase = ph; p.walk = 1.0; p.feet.fresh = true; p.pose(); var y: float = (p.skel.global_transform * p.skel.get_bone_global_pose(p.b_foot[i])).origin.y; p.phase = a; p.walk = w; p.feet.fresh = true; p.pose(); return y

# through the doorway and along the walls: the picture must never jump
func cameras(p) -> void:
	RenderingServer.render_loop_enabled = false
	# Look all the way up at spawn, spin near a jamb and walk clear again.
	var rig = game.cam
	var here: Vector3 = p.global_position
	for lit in [false,true]:
		rig.snap(here,0.0)
		rig.aim_w = float(lit)
		for i in 36:
			rig.turn(Vector2(0,-0.02))
			rig.tick(DT,p,lit,0.0)
		check(rig.global_position.y > here.y+0.84 and rig.gone < 1.6,
			"peron saat melihat ke atas, tinggi %.2f m jarak %.2f m" % [rig.global_position.y-here.y,rig.gone])
		var clipped := 0
		var pinned := 0
		var ray := PhysicsRayQueryParameters3D.create(here,here,1)
		for at in [Vector3(0.30,0,-2.16),Vector3(1.02,0,-2.44),Vector3(7.45,0,2.85),Vector3(5.7,0,8.15)]:
			p.global_position = at
			rig.snap(at,0.0)
			for i in 180:
				rig.turn(Vector2(0.035,sin(i*0.08)*0.044))
				rig.tick(DT,p,lit,0.0)
				ray.from = rig.pivot
				ray.to = rig.global_position
				if rig.inside_wall(ray.to) or not rig.space.intersect_ray(ray).is_empty(): clipped += 1
			p.global_position = here
			rig.yaw = 0.0
			rig.pitch = 0.0
			for i in 60: rig.tick(DT,p,lit,0.0)
			if rig.room < 0.96 or rig.gone < 1.79: pinned += 1
		check(clipped == 0,"putar di kusen dan lorong, %d frame terhalang" % clipped)
		check(pinned == 0,"kamera bebas lagi di peron, %d kali tersangkut" % pinned)
	rig.snap(here,0.0)
	var worst := 0.0; var where := Vector3.ZERO; var walls := 0; var close := 9.0; var frames := 0; var blocked := 0; var big: Array[String] = []
	for torch in [true, false]:
		if p.torch_up != torch: p.toggle_torch(); go(3.0, Vector2.ZERO)
		for x in [0.25, 0.55, 0.95]:
			for back in [false, true]:
				p.global_position = Vector3(x, 0, -7.0 if back else 2.0); p.yaw = PI if back else 0.0; game.cam.snap(p.global_position, p.yaw); game.cam.aim_w = 1.0 if torch else 0.0; go(0.5, Vector2.ZERO); var was: Vector3 = game.cam.global_position; var mine: Vector3 = p.global_position
				for i in 480:
					# Let the engine flush audio and queued transforms during this long sweep.
					if i % 120 == 0: await get_tree().physics_frame
					game.look = Vector2(sin(i * 0.013 + x * 9.0) * 0.004, 0.0); p.wish = Vector2(clampf(((x if absf(p.global_position.z + 2.3) < 1.5 else 0.6) - p.global_position.x) * 2.0 * (-1.0 if back else 1.0), -0.4, 0.4), 1); step(); frames += 1
					var c: Vector3 = game.cam.global_position; var jump: float = ((c - was) - (p.global_position - mine)).length(); was = c; mine = p.global_position
					if jump > worst: worst = jump; where = p.global_position
					if jump > 0.10: big.append("%s z %.2f x %.2f %s side %.2f room %.2f  %.0f mm" % ["senter" if torch else "bebas", p.global_position.z, p.global_position.x, "keluar" if back else "masuk", game.cam.side, game.cam.room, jump * 1000.0])
					if game.cam.inside_wall(c): walls += 1; if walls < 6: print("      dinding: z %.2f x %.2f kamera %s side %.2f room %.2f" % [p.global_position.z, p.global_position.x, c, game.cam.side, game.cam.room])
					var d: float = c.distance_to(p.global_position + Vector3.UP * 1.5); close = minf(close, d); blocked += 1 if d < 0.6 else 0
	for b in big.slice(0, 14): print("      ", b)
	check(worst < 0.10, "kamera tidak meloncat (terbesar %.0f mm per frame, di %s)" % [worst * 1000.0, where]); check(walls == 0, "kamera tidak masuk dinding (%d dari %d frame)" % [walls, frames]); check(blocked < frames * 0.01, "kepala tidak menutupi layar (terdekat %.2f m, %d frame)" % [close, blocked])
	if not p.torch_up: p.toggle_torch(); go(3.0, Vector2.ZERO)

# a mouse on the pause menu and the settings window, at several window shapes: everything must answer where it is drawn
func menu() -> void:
	const Settings = preload("res://core/settings.gd"); var hud = game.hud; var w = hud.settings; var kept := FileAccess.get_file_as_bytes(Settings.FILE); var film := not Settings.lite(); await click(hud.buttons["judul/Mulai"]) if game.state == game.TITLE else null
	for size in [Vector2i(640, 360), Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2560, 1080)]:
		get_window().size = size; game.pause(true); for i in 3: await get_tree().process_frame
		check(hud.backdrop.visible and hud.menu.color.a == 0.0 and hud.pause_view.nav.is_visible_in_tree() and not hud.pause_view.chart.visible, "%s: jeda transparan tanpa peta" % size)
		if game.chapter:
			await click(hud.buttons["jeda/Peta"])
			check(hud.pause_view.expanded and not hud.pause_view.nav.visible, "%s: peta penuh" % size)
			await click(hud.pause_view.back)
			check(not hud.pause_view.expanded and game.state == game.PAUSED, "%s: peta kembali ke jeda" % size)
		await click(hud.buttons["jeda/Pengaturan"]); check(w.visible and hud.backdrop.visible and not hud.pause_view.visible, "%s: Pengaturan terbuka" % size); await get_tree().process_frame; var r := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size); var f: Transform2D = w.frame.get_global_transform_with_canvas(); check(r.encloses(Rect2(f.origin, w.frame.size * f.get_scale())), "%s: jendelanya muat di layar" % size)
		for t in ["suara", "kontrol", "teks", "grafis"]: await click(w.tabs[t]); check(w.at == t and w.pages[t].is_visible_in_tree(), "%s: tab %s" % [size, t])
		var v := Settings.vsync; await click(w.fields.vsync); check(Settings.vsync != v, "%s: VSync berubah" % size); await click(w.fields.vsync); check(Settings.vsync == v, "%s: VSync kembali" % size)
		await click(w.tabs.suara); await click(w.fields.effects, 0.25); check(absf(Settings.effects - 0.25) < 0.06 and absf(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Efek"))) - Settings.effects * Settings.effects) < 0.01, "%s: penggeser Efek ke %.2f" % [size, Settings.effects])
		await click(w.find_child("Bawaan", true, false)); check(Settings.effects == 1.0, "%s: kembali ke bawaan" % size); await click(w.find_child("Kembali", true, false)); check(not w.visible and hud.menu.visible, "%s: Kembali ke menu jeda" % size)
		await click(hud.buttons["jeda/Lanjutkan"]); check(game.state == game.PLAY and not hud.menu.visible and not hud.backdrop.visible, "%s: Lanjutkan" % size)
	game.pause(true); w.open(); w.open_tab("grafis"); var was := Settings.quality
	for i in 5:
		w.picked("mode", i); if film == (i < 4): check(Settings.quality == i and w.asking == null, "mode %s langsung dipakai" % Settings.MODES[i])
		else: check(Settings.quality != i and w.asking != null, "mode %s minta buka ulang" % Settings.MODES[i]); w.drop()
	if film: Settings.quality = was
	Settings.window = false; Settings.height = 0; w.fill(); var names: Array = []; for i in w.fields.height.item_count: names.append(w.fields.height.get_item_text(i))
	check(names.size() > 4, "pilihan resolusi: %s" % ", ".join(names)); w.picked("height", names.size() - 2); check(Settings.height > 0, "resolusi %d baris, skala 3D %.2f" % [Settings.height, get_window().scaling_3d_scale]); Settings.height = 0
	w.open_tab("kontrol"); await key_for(w, "senter", KEY_G); check(Settings.key("senter") == KEY_G and InputMap.event_is_action(press(KEY_G), "senter") and not InputMap.event_is_action(press(KEY_F), "senter"), "senter pindah ke G"); await key_for(w, "maju", KEY_G); check(Settings.key("maju") == KEY_G and Settings.key("senter") == KEY_W, "tombol yang sama bertukar"); Settings.reset("kontrol"); check(Settings.key("maju") == KEY_W and InputMap.event_is_action(press(KEY_F), "senter"), "tombol kembali ke bawaan")
	var esc := press(KEY_ESCAPE); esc.keycode = KEY_ESCAPE; get_viewport().push_input(esc, true); await get_tree().process_frame; check(not w.visible and game.state == game.PAUSED, "Esc menutup Pengaturan, bukan jedanya")
	Settings.quality = was; var out := FileAccess.open(Settings.FILE, FileAccess.WRITE); out.store_buffer(kept); out.close()
func press(k: Key) -> InputEventKey: var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = true; return e
func key_for(w, a: String, k: Key) -> void: w.listen(a); await get_tree().process_frame; get_viewport().push_input(press(k), true); await get_tree().process_frame
func click(c: Control, along := 0.5) -> void:
	var at: Vector2 = c.get_global_transform_with_canvas() * (c.size * Vector2(along, 0.5)); var m := InputEventMouseMotion.new(); m.position = at; m.global_position = at; get_viewport().push_input(m, true); await get_tree().process_frame
	for down in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at; e.global_position = at; get_viewport().push_input(e, true)
	await get_tree().process_frame

# thumbs on the glass (SENTUH=1), at the shapes of real phones and a tablet; two at once, sliding off buttons, letting go
func finger(i: int, at: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = at; e.pressed = down; get_viewport().push_input(e, true)
func slide(i: int, a: Vector2, b: Vector2) -> void: for k in 6: var e := InputEventScreenDrag.new(); e.index = i; e.position = a.lerp(b, (k + 1) / 6.0); e.relative = (b - a) / 6.0; get_viewport().push_input(e, true)
func thumbs(p) -> void:
	const Settings = preload("res://core/settings.gd"); var hud = game.hud; var t = hud.touch; var w = hud.settings; check(Settings.touch, "mode sentuh aktif"); var kept := FileAccess.get_file_as_bytes(Settings.FILE)
	for size in [Vector2i(1600, 720), Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(2048, 1536)]:
		get_window().size = size; if game.state == game.PAUSED: game.pause(false)
		for i in 3: await get_tree().process_frame
		var full := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size); var at := func(q: Vector2) -> Vector2: return t.get_global_transform_with_canvas() * q
		for n in ["senter", "kocok", "aksi", "jeda", "peta", "umpan"]: check(full.encloses(Rect2(at.call(t.spot(n)) - Vector2.ONE * t.radius(n) * hud.scale.x, Vector2.ONE * 2.0 * t.radius(n) * hud.scale.x)), "%s: tombol %s di dalam layar" % [size, n])
		for a in ["senter", "kocok", "aksi", "jeda", "peta", "umpan"]: for b in ["senter", "kocok", "aksi", "jeda", "peta", "umpan"]: if a < b: check(t.spot(a).distance_to(t.spot(b)) > t.radius(a) + t.radius(b) + 6.0, "%s: %s tidak menimpa %s" % [size, a, b])
		var s: Vector2 = at.call(t.home()); finger(0, s, true); slide(0, s, s + Vector2(0, -t.RING * 0.95 * hud.scale.x)); check(t.walk.y > 0.95 and absf(t.walk.x) < 0.05 and not t.brisk, "%s: stik maju %s" % [size, t.walk]); slide(0, s, s + Vector2(0, -t.RING * 1.5 * hud.scale.x)); check(t.brisk, "%s: dorong penuh = jalan cepat" % size)
		var l := Vector2(full.size.x * 0.7, full.size.y * 0.45); finger(1, l, true); slide(1, l, l + Vector2(full.size.y * 0.25, 0)); check(absf(t.take().x - 0.25) < 0.01 and t.walk.y > 0.95, "%s: melihat sambil berjalan" % size); finger(1, l, false)
		var up: bool = p.torch_up; finger(2, at.call(t.spot("senter")), true); finger(2, at.call(t.spot("senter")), false); check(p.torch_up != up or p.raise_t >= 0.0, "%s: tombol senter" % size); finger(0, s, false); check(t.walk == Vector2.ZERO, "%s: lepas = berhenti" % size); go(3.0, Vector2.ZERO)
		if game.chapter:
			finger(0, at.call(t.spot("peta")), true)
			finger(0, at.call(t.spot("peta")), false)
			check(game.state == game.PAUSED and hud.pause_view.expanded, "%s: buka peta dengan sentuhan" % size)
			game.back()
			check(game.state == game.PLAY and t.visible, "%s: kembali langsung ke permainan" % size)
		finger(0, at.call(t.spot("jeda")), true); check(game.state == game.PAUSED and hud.menu.visible and not t.visible, "%s: tombol jeda" % size); await get_tree().process_frame; await click(hud.buttons["jeda/Pengaturan"]); check(w.visible and hud.backdrop.visible and not hud.pause_view.visible, "%s: Pengaturan terbuka" % size); var f: Transform2D = w.frame.get_global_transform_with_canvas(); check(full.encloses(Rect2(f.origin, w.frame.size * f.get_scale())), "%s: jendelanya muat" % size)
		w.picked("mode", 0); check(Settings.phone == 0 and Settings.drawn(get_window()).y == mini(1080, size.y), "%s: Tinggi, 3D %s" % [size, Settings.drawn(get_window())]); w.picked("mode", 2); check(absi(Settings.drawn(get_window()).y - 600) < 3, "%s: Hemat, 3D %s" % [size, Settings.drawn(get_window())]); w.picked("mode", 1)
		check(not w.line("vsync").visible and w.line("swipe").visible, "%s: isi Pengaturan versi HP" % size); game.back(); check(not w.visible and hud.menu.visible, "%s: tombol Kembali Android menutup Pengaturan" % size); game.back(); check(game.state == game.PLAY and t.visible, "%s: lalu melanjutkan game" % size)
	var out := FileAccess.open(Settings.FILE, FileAccess.WRITE); out.store_buffer(kept); out.close()
