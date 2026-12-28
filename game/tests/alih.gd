extends SceneTree
## Really goes from scene to scene, the way a player does: title, every chapter, the bad ending and back, the end, the title again.
##   XDG_DATA_HOME=$(mktemp -d) xvfb-run -a godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --path game -s res://tests/alih.gd
var bad := 0
func check(ok: bool, what: String) -> void: print("  ", "ok   " if ok else "GAGAL ", what); if not ok: bad += 1
func rest(sec: float) -> void: for i in int(sec * 60.0): await process_frame
func at(part: int) -> Node:      # waits for a chapter to stand there and run
	for i in 3600:
		await process_frame
		if current_scene != null and current_scene.is_node_ready() and int(current_scene.get("part")) == part and current_scene.arriving.is_empty() and current_scene.state == current_scene.PLAY: return current_scene
	return null
func leaf(g: Node) -> Node:      # the recap between two chapters, turned page by page as a player does
	var n := 0
	while not g.chapter.leaves.is_empty(): await rest(0.8); g.chapter.turn_leaf(); n += 1
	print("       ringkasan %d halaman" % n); return g
func _init() -> void: run.call_deferred()
func run() -> void:
	RenderingServer.render_loop_enabled = false      # nothing is looked at; needs --fixed-fps and no GPU particles
	var S = load("res://core/settings.gd"); S.remember("tamat", true); change_scene_to_file("res://lite/main.tscn"); await rest(1.0); var g := current_scene
	check(g != null and g.part == 1 and g.state == g.TITLE, "layar judul"); check(g.hud.buttons.has("judul/Pilih bab"), "Pilih bab ada setelah tamat"); g.hud.choose(true); check(g.hud.chooser.visible and not g.hud.title.visible, "daftar bab"); g.back(); check(g.hud.title.visible, "kembali dari daftar bab"); g.hud.chapter_asked.emit(1); await rest(0.5); check(g.state == g.PLAY, "Bab 1 mulai")
	g.chapter.keep("uji"); g.chapter.next_chapter(2, {"charge": 0.63}); g = await at(2); check(g != null, "Bab 1 ke Bab 2"); await leaf(g); check(absf(g.player.charge - 0.63) < 0.02, "sisa baterai terbawa (%.2f)" % g.player.charge); await rest(1.0); g.chapter.keep("uji"); check(g.chapter.saved(false) == 2, "simpanan menunjuk Bab 2")
	g.chapter.next_chapter(3, {"charge": 0.5}); g = await at(3); check(g != null, "Bab 2 ke Bab 3"); await leaf(g); g.chapter.fresh(); g.chapter.f = {"sorot": true, "gardu": true, "kunci": true, "darat": true, "gembok": true}; g.chapter.keep("Wesel"); g.chapter.next_chapter(5); g = await at(5); check(g != null, "Bab 3 ke akhir buruk"); await rest(2.0); check(g.chapter.saved(false) == 3, "simpanan tetap di wesel")
	g.chapter.next_chapter_again(); g = await at(3); check(g != null and g.chapter.has("gembok") and not g.chapter.has("angkat"), "akhir buruk kembali ke tuas wesel"); await rest(1.0); check(g.player.control and g.hud.fade < 0.9, "bisa memilih lagi")
	g.chapter.next_chapter(4, {"charge": 0.5}); g = await at(4); check(g != null, "Bab 3 ke penutup"); await leaf(g); await rest(12.0); check(g.player.control, "bisa berjalan di pagi hari"); g.home(); await rest(1.5); g = current_scene; check(g.part == 1 and g.state == g.TITLE and g.hud.resumable, "judul, dengan Lanjutkan"); g.hud.resume_asked.emit(); g = await at(4); check(g != null, "Lanjutkan membuka penutup")
	await rest(1.0); g.chapter.f = {"buku": true, "tulis": true}; g.chapter.record()
	for i in 60 * 60:
		await process_frame
		if g.hud.last.visible: break
	check(g.hud.last.visible, "TAMAT"); check(g.chapter.saved(false) == 0, "simpanan selesai"); g.hud.home_asked.emit(); await rest(1.5); g = current_scene; check(g.part == 1 and not g.hud.resumable and g.hud.finished_once, "judul lagi")
	print("SELESAI, gagal: ", bad)
	if bad: quit(1)
	else: g.leave()
