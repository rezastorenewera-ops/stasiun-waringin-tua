extends Node
## What costs the most to draw at a place: every group of things is hidden in turn, and the picture is timed without it.   -- mahal x z yaw [frames]
var game: Node3D
func _ready() -> void: run.call_deferred()
func draw(n: int) -> float:
	await get_tree().process_frame; RenderingServer.force_draw(false); get_viewport().get_texture().get_image(); var best := 1e9
	for i in n: var c := Time.get_ticks_usec(); RenderingServer.force_draw(false); get_viewport().get_texture().get_image(); best = minf(best, (Time.get_ticks_usec() - c) / 1000.0)
	return best
func run() -> void:
	var a := OS.get_cmdline_user_args(); var n := int(a[4]) if a.size() > 4 else 2; await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false
	if game.part == 1: game.begin()
	else: game.arriving = {"carry": {}}; game.warm = 99; game.arrive()
	var p = game.player; game.chapter.live = false; game.chapter.due.clear(); game.chapter.leaves.clear(); game.chapter.locked = false; game.cam.post = []; p.control = true; p.sit = 0.0
	get_window().scaling_3d_scale = 1.0; get_window().msaa_3d = Viewport.MSAA_DISABLED; get_window().size = Vector2i(936, 432)
	p.global_position = Vector3(float(a[1]), 0, float(a[2])); p.global_position.y = game.station.height(p.global_position); p.yaw = deg_to_rad(float(a[3])); p.torch_up = true; p.lit = true; p.arm = 1.0; p.settle = 1.0; p.power = 1.0; p.cell = 1.0; p.raise_t = -1.0; game.cam.snap(p.global_position, p.yaw)
	for i in 30: game.frame(1.0 / 60.0)
	game.hud.visible = false; var by := {}
	for m in game.find_children("*", "GeometryInstance3D", true, false):
		if not m.is_visible_in_tree() or m.layers & (1 << 19): continue
		var me: Mesh = m.mesh if m is MeshInstance3D else m.multimesh.mesh if m is MultiMeshInstance3D else null; var mt: Material = m.material_override if m.material_override else me.surface_get_material(0) if me and me.get_surface_count() > 0 else null
		var k: String = (mt as ShaderMaterial).shader.resource_path.get_file().trim_suffix(".gdshader") if mt is ShaderMaterial else "lain"; by[k] = by.get(k, []) + [m]
	var all := await draw(n + 1); var rows := []
	for k in by:
		for m in by[k]: m.visible = false
		rows.append([all - await draw(n), k, by[k].size()])
		for m in by[k]: m.visible = true
	var eye: Node = null
	for v in game.find_children("*", "SubViewport", true, false): v.render_target_update_mode = SubViewport.UPDATE_DISABLED; eye = v
	if eye: rows.append([all - await draw(n), "bayangan senter dan pantulan", 1])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0]); print("mahal %s %s: %.0f ms   " % [game.part, a.slice(1, 4), all], ", ".join(rows.slice(0, 12).map(func(r: Array) -> String: return "%s %.0f (%d)" % [r[1], r[0], r[2]]))); get_tree().quit()
