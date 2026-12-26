extends Node
## Who makes the frame heavy: everything the camera has in view at a place, by group, with triangles.   -- beban x z yaw [chapter's scene is the one that is running]
var game: Node3D
func _ready() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false
	if game.part == 1: game.begin()
	else: game.arriving = {"carry": {}}; game.warm = 99; game.arrive()
	var p = game.player; game.chapter.live = false; game.chapter.due.clear(); game.chapter.locked = false; game.cam.post = []; p.control = true; p.collision_mask = 5
	p.global_position = Vector3(float(a[1]), 0, float(a[2])); p.global_position.y = game.station.height(p.global_position); p.yaw = deg_to_rad(float(a[3])); p.torch_up = true; p.lit = true; p.arm = 1.0; p.settle = 1.0; p.power = 1.0; p.cell = 1.0; p.raise_t = -1.0; game.cam.snap(p.global_position, p.yaw)
	for i in 20: game.frame(1.0 / 60.0)
	await get_tree().process_frame; var eye: Camera3D = game.station.eye if "eye" in game.station else null; var fr: Array[Plane] = game.cam.get_frustum(); var rows := {}; var one := []; var eyes := eye.get_frustum() if eye else []; var sh := [0, 0]
	for m in game.find_children("*", "GeometryInstance3D", true, false):
		if not m.is_visible_in_tree(): continue
		var me: Mesh = m.mesh if m is MeshInstance3D else m.multimesh.mesh if m is MultiMeshInstance3D else null; if me == null: continue
		var n := 1; if m is MultiMeshInstance3D: n = m.multimesh.visible_instance_count if m.multimesh.visible_instance_count >= 0 else m.multimesh.instance_count
		var t := 0; for s in me.get_surface_count(): var q := me.surface_get_arrays(s); t += (q[Mesh.ARRAY_INDEX].size() if q[Mesh.ARRAY_INDEX] else q[Mesh.ARRAY_VERTEX].size()) / 3
		var box: AABB = m.global_transform * m.get_aabb(); var inside := func(f: Array) -> bool: return f.all(func(pl: Plane) -> bool: return range(8).any(func(i: int) -> bool: return not pl.is_point_over(box.get_endpoint(i))))
		if m.layers & (1 << 19): if eye and inside.call(eyes): sh[0] += me.get_surface_count(); sh[1] += t * n
		if not (m.layers & game.cam.cull_mask) or not inside.call(fr): continue
		var g := String(game.get_path_to(m)).get_slice("/", 0) + "/" + String(game.get_path_to(m)).get_slice("/", 1) + "/" + String(game.get_path_to(m)).get_slice("/", 2); var r: Array = rows.get(g if m.get_parent().get_child_count() < 40 or true else "", [0, 0]); r[0] += me.get_surface_count(); r[1] += t * n; rows[g] = r; one.append([t * n, String(game.get_path_to(m)), n])
	var tot := [0, 0]; for g in rows: tot[0] += rows[g][0]; tot[1] += rows[g][1]
	print("beban %d gambar %d segitiga, bayangan senter %d gambar %d segitiga" % [tot[0], tot[1], sh[0], sh[1]]); var ks := rows.keys(); ks.sort_custom(func(x: String, y: String) -> bool: return rows[x][1] > rows[y][1]); for g in ks.slice(0, 14): print("  %-40s %3d gambar %7d" % [g, rows[g][0], rows[g][1]])
	one.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0]); for o in one.slice(0, 16): print("     %7d  %s x%d" % [o[0], o[1], o[2]])
	get_tree().quit()
