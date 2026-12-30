extends SceneTree
## Cross the real scene boundaries using a disposable user profile. Travel is
## accelerated through the collision sweeps. Buttons, goals and save files are real.
const Book = preload("res://core/warisan.gd")
const Game = preload("res://core/game.gd")
const Model = preload("res://core/sandi.gd")
var bad := 0
var walked := 0.0
var shots := OS.get_environment("WARISAN_SHOTS")

func check(ok: bool, message: String) -> void:
	print("  ","ok   " if ok else "GAGAL ",message)
	if not ok: bad += 1

func _init() -> void: run.call_deferred()

func snap(title: String) -> void:
	if shots == "": return
	for i in 3: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots+"/"+title+".png")

func at(id: int) -> Node:
	for i in 300:
		await process_frame
		var g := current_scene
		if not g or not g.is_node_ready() or g.part != id or g.state != g.PLAY: continue
		g.set_process(false)
		while not g.chapter.leaves.is_empty():
			g.chapter.leaf_t = 1.0
			g.chapter.turn_leaf()
		g.hud.fade = 0.0
		g.hud.veil(0,0)
		g.hud.tick(0.01,0)
		return g
	return null

func travel(g: Node, key: String) -> void:
	var m = g.master
	var p = g.player
	var route = m.way.get_id_path(m.nearest(p.global_position),m.names[key])
	check(not route.is_empty(),"jalur ke "+key)
	for id in route:
		var point: Vector3 = m.way.get_point_position(id)
		for frame in 350:
			var d: Vector3 = point - p.global_position
			d.y = 0.0
			if d.length() < 0.08: break
			var before: Vector3 = p.global_position
			p.slide(d.limit_length(0.055))
			p.global_position.y = g.station.height(p.global_position)
			walked += p.global_position.distance_to(before)
		if point.distance_to(p.global_position) > 0.36:
			check(false,"terhalang %s ke %s lewat %s" % [p.global_position,key,point])
			p.global_position = point

func visit(g: Node, key: String) -> bool:
	var c = g.chapter
	travel(g,key)
	var delta: Vector3 = c.find(key).at - g.player.global_position
	g.cam.snap(g.player.global_position,atan2(-delta.x,-delta.z) if delta.length() > 0.8 else 0.0)
	c.seek()
	check(c.focus.get("id") == key,"aksi "+key)
	if c.focus.is_empty(): return false
	c.use()
	for i in 7: g.frame(0.1)
	check(c.reading,"terbuka "+key)
	return c.reading

func next_move(m: Model) -> int:
	if m.kind == "relai": return m.remaining.keys()[0]
	for i in m.cells.size():
		if m.cells[i] != m.answer[i]: return i
	return -1

func solve(panel: Control) -> void:
	var m: Model = panel.model
	check(not m.solved(),"terkunci "+m.kind)
	match m.kind:
		"kode":
			for i in m.cells.size():
				for j in posmod(int(m.spec[2][i])-m.cells[i],10): panel.tiles[i].pressed.emit()
		"urut":
			for text in m.spec[2]: panel.tiles[m.options.find(text)].pressed.emit()
		"saksi":
			panel.act((m.spec[3]+1)%3)
			panel.submit()
			check(panel.visible,"jawaban keliru ditolak")
			panel.act(m.spec[3])
		"pilih": panel.act(m.options.size()-1 if m.options.size()==3 else 0)
		_:
			for i in 128:
				if m.solved(): break
				panel.act(next_move(m))
	check(m.solved(),"jawaban "+m.kind)
	if m.cells.is_empty(): panel.check.pressed.emit()
	else:
		check(not panel.check.visible and panel.loose,"mekanisme otomatis")
		panel.movement.custom_step(0.32)

func evade(g: Node) -> void:
	var m = g.master
	var c = g.chapter
	check(m.hunting,"pengejar aktif")
	var cooldown: float = c.ready_at
	c.lure()
	check(c.ready_at == cooldown,"umpan tidak bisa ditumpuk")
	# Exercise the actual throw. Calling lure_time alone misses resets in lure().
	var target: Vector3 = c.decoy.global_position
	var now: float = c.clock
	c.clock = cooldown
	c.lure()
	var time: float = m.distracted if c.area == 1 else m.hear
	check(c.decoy.global_position.is_equal_approx(target) and is_equal_approx(time,2.7),"umpan berulang hanya 2,7 detik")
	c.clock = c.wary_until + 0.1
	c.lure()
	time = m.distracted if c.area == 1 else m.hear
	check(is_equal_approx(time,6.0),"pengejar lengah kembali setelah 42 detik")
	c.clock = now
	c.ready_at = cooldown
	c.wary_until = now + 42.0
	if c.area == 1:
		check(m.distracted > 0.0 and m.bait == c.decoy,"beralih ke umpan")
		return
	m.away = 0.0
	m.visible = true
	m.stand(g.player.global_position+Vector3.FORWARD*1.5,g.player.global_position)
	m.heard_at = c.decoy.global_position
	m.hear = 6.0
	m.path_in = 0
	m.choose(0.01,g.player)
	check(m.aimed == "suara" and m.goal_at == c.decoy.global_position,"mengikuti suara umpan")
	g.player.brisk = true
	g.player.walk = 1.0
	m.hear = 0.0
	c.events(0.05)
	check(m.heard_at == g.player.global_position,"langkah cepat terdengar")
	g.player.brisk = false
	g.player.walk = 0.0
	m.stand(g.player.global_position,g.player.global_position+Vector3.FORWARD)
	c.events(1.0)
	m.hunt(0.01,g.player,g.cam)
	check(m.hiding and c.falling < 0.0,"diam dalam gelap")
	g.player.wish = Vector2.UP
	c.events(0.1)
	m.hunt(0.01,g.player,g.cam)
	check(c.falling >= 0.0,"tertangkap saat bergerak")
	g.player.wish = Vector2.ZERO
	for i in 51: g.frame(0.1)
	check(c.falling < 0.0 and c.f.step == 1 and g.player.control,"pulih sesudah tertangkap")
	g.hud.fade = 0.0
	g.hud.veil(0,0)

func run() -> void:
	for bits in 8:
		var proof := {"7":bits&1 != 0,"9":bits&2 != 0,"11":bits&4 != 0}
		var choices := Book.choices(12,proof)
		check(choices.size() == (3 if bits == 7 else 2),"pilihan akhir %d" % bits)
	for files in Book.FILES.values():
		for item in files:
			var kind: String = item[4][0]
			if kind in ["kode","urut","jalur","relai"]:
				var original := Model.new(item[4])
				original.press(0)
				original.press(1)
				var copy := Model.new(item[4])
				copy.restore_moves(original.snapshot())
				check(copy.cells == original.cells and copy.snapshot() == original.snapshot() and copy.lit == original.lit,"pulih "+item[1])
			if kind not in ["jalur","relai"]: continue
			var test := Model.new(item[4])
			for j in 47: test.press((j*j+13)%test.cells.size())
			for j in 128:
				if test.solved(): break
				test.press(next_move(test))
			check(test.solved(),"bisa pulih setelah salah "+item[1])
	Game.arriving = {"to":6,"carry":{},"elapsed":98.0}
	change_scene_to_file(Game.SCENES[1])
	for id in range(6,13):
		var g := await at(id)
		check(g != null,"masuk "+Book.NAMES[id])
		if not g: quit(1); return
		var c = g.chapter
		check(c.f.letters.size() == id-6,"surat dibawa ke bab berikutnya")
		var first_lure: Vector3 = g.player.global_position
		check(c.lure_time(first_lure) == 6.0 and c.lure_time(first_lure) < 3.0 and c.lure_time(first_lure+Vector3.LEFT*4.0) == 6.0,"pengejar belajar lokasi umpan")
		travel(g,Book.LETTERS[id][0])
		g.cam.snap(g.player.global_position,0.0)
		c.seek()
		check(c.focus.get("id") == "surat","surat dapat dijangkau")
		c.use()
		for tick in 7: g.frame(0.1)
		check(c.reading and g.hud.sheet_body.text == Book.LETTERS[id][2],"isi surat")
		g.back()
		check(c.resume() and c.f.letters.has(str(id)) and c.journal().contains(Book.LETTERS[id][1]) and c.find("surat").is_empty(),"surat tersimpan satu kali")
		check(g.elapsed >= 98.0,"waktu terbawa")
		g.hud.middle_t = -1.0
		g.hud.middle.modulate.a = 0.0
		for step in 5:
			check(c.f.step == step,"kasus %d" % step)
			if step == 3:
				for beat in 3:
					check(c.in_memory() and c.f.reel == beat,"ingatan %d" % beat)
					var spot: String = c.targets()[0]
					travel(g,spot)
					g.cam.snap(g.player.global_position,0.0)
					g.player.torch_up = false
					g.player.lit = false
					for tick in 16: g.frame(0.1)
					c.seek()
					check(c.focus.get("id") == spot,"gema di "+spot)
					c.use()
					for tick in 10: g.frame(0.1)
					check(c.resume() and (not c.in_memory() or c.f.reel == beat+1),"simpan ingatan")
				check(not c.in_memory(),"kembali dari ingatan")
			if step == 0:
				check(not c.find(c.current()[0]).is_empty(),"kunci tersedia sejak awal")
				if id == 6:
					check(visit(g,c.current()[0]),"akses tanpa catatan")
					g.hud.puzzle.act(0)
					g.pause(true)
					check(c.latest(true).get("data",{}).get("f",{}).get("moves",[]) == [1,0,0,0],"angka tersimpan saat masuk latar")
					g.pause(false)
					g.back()
					check(c.f.found.is_empty() and c.f.step == 0,"kunci belum terbuka")
					check(c.resume(),"tinggalkan kunci")
			var targets: Array = c.targets()
			if step%2: targets.reverse()
			if step == 1:
				if id == 6 and shots != "":
					g.hud.tick(0.1,0)
					g.hud.pause(true)
					await snap("jeda")
					g.hud.pause_view.show_map(true)
					await snap("peta")
					g.hud.pause_view.show_map(false)
					g.hud.pause(false)
				g.pause(true)
				g.hud.pause_view.chart.refresh(c)
				check(not "targets" in g.hud.pause_view.chart and not "aim_box" in g.hud,"peta tanpa bocoran")
				g.pause(false)
				c.lure()
				check(c.ready_at > c.clock,"umpan aktif")
				evade(g)
			for key in targets:
				if not visit(g,key): quit(1); return
				check(g.hud.sheet.visible,"dokumen")
				if id == 6 and step == 0 and c.f.found.size() == 1: await snap("dokumen")
				g.back()
				if c.f.found.size() == 1:
					check(c.resume() and c.f.found.has(key),"lanjut dari berkas")
			if not visit(g,c.current()[0]): quit(1); return
			var panel = g.hud.puzzle
			check(panel.visible and not g.player.control,"panel")
			if id == 6 and step == 0:
				check(panel.model.cells == [1,0,0,0],"angka tetap setelah muat dan membaca dokumen")
			for widget in panel.board.get_children():
				if widget is Label and widget.position.x < 500:
					check(widget.size.x <= 520 and widget.size.y <= 140,"kolom teks")
			if id == 6:
				await snap(panel.model.kind)
				g.back()
				check(not panel.visible and g.player.control,"tinggalkan teka-teki")
				if not visit(g,c.current()[0]): quit(1); return
			if id == 12 and step == 4:
				await snap("pilih")
				check(panel.model.options.size() == 3,"tiga bukti utuh")
			solve(panel)
			if id == 12 and step == 0:
				for j in 150:
					g.frame(0.1)
					if j == 65 and shots != "":
						g.hud.cinematic = true
						g.hud.tick(0.2,0)
						await snap("ibu")
					if j == 65: check(g.player.receiver != null and g.player.lift > 0.9,"bicara dengan Ibu")
				check(not g.player.receiver and g.player.control,"telepon kembali ke meja")
			check(not panel.visible and not c.reading,"panel tertutup")
			if step < 4:
				check(c.resume() and c.f.step == step+1 and not c.f.has("moves"),"checkpoint kasus")
				await process_frame
		if id in [7,9,11,12]:
			check(c.resume() and c.f.get("departing",false) and c.locked,"keputusan tersimpan sebelum pindah")
			for i in 5: g.frame(0.1)
		else:
			for i in 66: g.frame(0.1)
	var end := await at(4)
	check(end != null and end.chapter.ending() == 3,"akhir ketiga")
	for outcome in [3,1,2]:
		if outcome != 3:
			end.go(12)
			var last := await at(12)
			var c = last.chapter
			c.f.step = 4
			c.f.found = {"loket_m":true,"tanda":true}
			c.populate()
			c.examine(c.current()[0])
			last.hud.puzzle.act(outcome-1)
			last.hud.puzzle.submit()
			check(c.resume() and c.f.get("ending",0) == outcome,"pilihan bertahan setelah aplikasi ditutup")
			for j in 5: last.frame(0.1)
			end = await at(4)
		var ep = end.chapter
		check(ep.resume() and ep.ending() == outcome,"akhir tersimpan "+Book.ENDINGS[outcome])
		ep.finish_book()
		check(end.hud.sheet.visible,"buku dinas terakhir")
		ep.close()
		ep.record()
		for j in 320:
			end.frame(0.1)
			end.hud.tick(0.1,0)
			if j == 190:
				check(ep.shot == 2 and end.player.visible == (outcome == 2),"rekaman akhir")
				if shots != "":
					end.hud.tick(0.1,0)
					await snap("akhir%d"%outcome)
			if not ep.leaves.is_empty(): break
		var expected: Array = Book.EPILOG[outcome].duplicate()
		if outcome == 3: expected.append(Book.POSTSCRIPT[outcome])
		check(ep.leaves == expected,"epilog "+Book.ENDINGS[outcome])
		while not ep.leaves.is_empty():
			ep.leaf_t = 1.0
			ep.turn_leaf()
		check(end.hud.last.visible and ep.saved(ep.Settings.testing()) == 0,"tamat "+Book.ENDINGS[outcome])
	print("Jalur uji %.1f meter" % walked)
	print("SELESAI, gagal: ",bad)
	if bad: quit(1)
	else: end.leave()
