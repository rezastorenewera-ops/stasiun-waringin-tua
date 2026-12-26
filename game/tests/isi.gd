extends Node
## What is drawn at a place, heaviest first:   -- isi x z yaw
var game: Node3D
func _ready() -> void: go.call_deferred()
func go() -> void:
	var a := OS.get_cmdline_user_args(); await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false
	if game.part == 1: game.begin()
	else: game.arriving = {"carry": {}}; game.warm = 99; game.arrive()
	for i in 40: await get_tree().process_frame
	if game.chapter: game.chapter.live = false; game.chapter.due.clear(); game.chapter.locked = false; game.cam.post = []
	var p: Node3D = game.player; p.global_position = Vector3(float(a[1]), p.global_position.y, float(a[2])); p.yaw = deg_to_rad(float(a[3])); game.cam.snap(p.global_position, p.yaw)
	for i in 3: await get_tree().process_frame
	RenderingServer.render_loop_enabled = true; for i in 2: await get_tree().process_frame
	var cam := get_viewport().get_camera_3d(); var planes := cam.get_frustum(); var rows := {}; var all := 0
	var list: Array = [game]
	while not list.is_empty():
		var n: Node = list.pop_back(); list.append_array(n.get_children())
		if not (n is MeshInstance3D or n is MultiMeshInstance3D) or not n.is_visible_in_tree(): continue
		if n.layers & cam.cull_mask == 0: continue
		var box: AABB = n.global_transform * n.get_aabb(); var out := false
		for q in planes:
			var far := box.position; if q.normal.x < 0.0: far.x = box.end.x
			if q.normal.y < 0.0: far.y = box.end.y
			if q.normal.z < 0.0: far.z = box.end.z
			if q.is_point_over(far): out = true
		if out: continue
		var m: Mesh = n.mesh if n is MeshInstance3D else n.multimesh.mesh; var k := 1 if n is MeshInstance3D else int(n.multimesh.instance_count if n.multimesh.visible_instance_count < 0 else n.multimesh.visible_instance_count); var t := 0
		if m == null: continue
		for s in m.get_surface_count(): var c: int = m.surface_get_array_index_len(s) if m is ArrayMesh else 6; t += (c if c > 0 else m.surface_get_array_len(s)) / 3
		var key := "%s/%s" % [n.get_parent().name, n.name]; rows[key] = [t * k, 1, m.surface_get_array_len(0) if m is ArrayMesh else 4]; all += t * k
	var ks := rows.keys(); ks.sort_custom(func(x, y): return rows[x][0] > rows[y][0]); print("isi: %d benda, %d ribu segitiga" % [ks.size(), all / 1000])
	for i in mini(ks.size(), int(a[4]) if a.size() > 4 else 40): print("isi  %7d  %6d titik  %s" % [rows[ks[i]][0], rows[ks[i]][2], ks[i]])
	get_tree().quit()
