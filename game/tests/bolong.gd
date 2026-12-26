extends Node
## Looks for holes in the world: walks everywhere the player can get to, looks all round, and counts what is painted with nothing (the sky is taken away and the background is magenta).
##   -- bolong <folder> <part> <of> [step between places, m]      the worst views are saved; a line for every place that shows a hole
var game: Node3D; const N := 16; var seen := {}; var W := 192; var H := 88
func _ready() -> void: run.call_deferred()
func near(p: Vector2, s: float) -> Vector2i: return Vector2i(roundi(p.x / s), roundi(p.y / s))
func walkable() -> Array[Vector3]:
	var p = game.player; var from := {}; var told := false; var s := 0.25; var out: Array[Vector3] = []; var todo: Array[Vector2i] = []; var start: Array = []
	if game.chapter and "spots" in game.chapter: for k in game.chapter.spots: start.append(Vector2(game.chapter.spots[k][0], game.chapter.spots[k][1]))
	for q in start: var c := near(q, s); if not seen.has(c): seen[c] = true; todo.append(c)
	while not todo.is_empty():
		var c: Vector2i = todo.pop_front(); var at := Vector3(c.x * s, 0, c.y * s); at.y = game.station.height(at); out.append(at)
		if out.size() > 40000: break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or absi(n.x) > 400 or absi(n.y) > 400: continue
			var to := Vector3(n.x * s, 0, n.y * s); to.y = game.station.height(to)
			if absf(to.y - at.y) > 1.2: continue
			var t := Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.02); if p.test_move(t, Vector3(to.x - at.x, 0, to.z - at.z)): continue
			seen[n] = true; todo.append(n); from[n] = c
			if not told and int(OS.get_cmdline_user_args()[2]) == 0 and (absf(at.x) > 3.0 if game.part == 2 else at.length() > 32.0 and game.part != 3):      # the way out, for a world that should be closed
				told = true; var k: Vector2i = n; var way := ""; var j := 0
				while from.has(k):
					k = from[k]; j += 1
					if j % 6 == 0: way = "(%.1f,%.1f) " % [k.x * s, k.y * s] + way
				print("jalan keluar: ", way)
	return out
func run() -> void:
	var a := OS.get_cmdline_user_args(); await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false
	if game.part == 1: game.begin()
	else: game.arriving = {"carry": {}}; game.warm = 99; game.arrive()
	game.hud.visible = false; var p = game.player; var s = game.station; var c = game.chapter; c.live = false; c.due.clear(); c.locked = false; game.cam.post = []; game.master.visible = false; game.told = {"lampu": 1, "senter": 1, "jalan": 1, "gerbang": 1}
	for n in s.doors: s.set_open(n, 0.0 if Array(OS.get_environment("TUTUP").split(",", false)).any(func(d: String) -> bool: return n.begins_with(d)) else 1.0)      # TUTUP=door,door: these stay shut
	await get_tree().physics_frame; await get_tree().physics_frame
	p.collision_mask = 5; var all := walkable(); var step := float(a[4]) if a.size() > 4 else 1.0; var pick := {}; var lo := Vector3.ONE * 1e9; var hi := -lo
	for q in all: lo = lo.min(q); hi = hi.max(q); var k := Vector2i(floori(q.x / step), floori(q.z / step)); if not pick.has(k): pick[k] = q
	if int(a[2]) == 0: print("bisa diinjak: %.0f m2, x %.1f..%.1f, z %.1f..%.1f, %d tempat" % [all.size() * 0.0625, lo.x, hi.x, lo.z, hi.z, pick.size()])
	for m in s.find_children("*", "MeshInstance3D", true, false): if m.mesh and m.mesh.get_surface_count() > 0 and (m.material_override if m.material_override else m.mesh.surface_get_material(0)) is ShaderMaterial and ((m.material_override if m.material_override else m.mesh.surface_get_material(0)) as ShaderMaterial).shader.resource_path.get_file() == "sky.gdshader": m.visible = false; m.set_meta("langit", true); m.layers = 0
	var env: Environment = s.get_node("WorldEnvironment").environment; env.background_mode = Environment.BG_COLOR; env.background_color = Color(1, 0, 1); get_window().size = Vector2i(W, H); get_window().scaling_3d_scale = 1.0; get_window().msaa_3d = Viewport.MSAA_DISABLED
	var keys := pick.keys(); keys.sort(); var worst: Array = []; var holes := {}; var n := 0
	for i in range(int(a[2]), keys.size(), int(a[3])):
		var at: Vector3 = pick[keys[i]]; var bad := 0.0; var note := ""
		for y in N / 2:
			for pitch in [-0.05, -0.45]:
				var yaw := TAU * y / (N / 2); p.global_position = at; p.yaw = yaw; p.rotation.y = yaw; p.wish = Vector2.ZERO; p.velocity = Vector3.ZERO; game.cam.snap(at, yaw); game.cam.pitch = pitch; game.frame(0.0)
				await get_tree().process_frame; RenderingServer.force_draw(false); var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var d := im.get_data(); var w := im.get_width(); var h := im.get_height(); var cam: Camera3D = game.cam; var b := cam.global_basis; var ty := tan(deg_to_rad(cam.fov) / 2.0); var tx := ty * w / h; var cnt := 0; n += 1
				for v in range(0, h, 2):
					for u in range(0, w, 2):
						var o := (v * w + u) * 3
						if d[o] > 150 and d[o + 1] < 90 and d[o + 2] > 150:
							var r := (b * Vector3((2.0 * (u + 0.5) / w - 1.0) * tx, (1.0 - 2.0 * (v + 0.5) / h) * ty, -1.0)).normalized()
							if r.y < -0.035: cnt += 1
				var f := 400.0 * cnt / (w * h)
				if f > 0.15:
					var z := "%s" % s.place_of(at); worst.append([f, at, yaw, pitch, z]); if f > bad: bad = f; note = "yaw %.0f pitch %.2f" % [rad_to_deg(yaw), pitch]
					if f > 1.0: im.save_png("%s/%s_%.1f_%.1f_%d_%d.png" % [a[1], z, at.x, at.z, roundi(rad_to_deg(yaw)), roundi(f)])
		if bad > 0.0: print("bolong %5.1f%% di x %.2f z %.2f (%s) %s" % [bad, at.x, at.z, s.place_of(at), note])
	print("SELESAI %d pandangan, %d bolong" % [n, worst.size()]); get_tree().quit()
