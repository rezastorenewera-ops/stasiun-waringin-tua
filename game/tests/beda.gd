extends Node
## The same instant drawn with the full shapes and with the lighter ones for a distance:   -- beda <folder> x z yaw [x z yaw ...]
var game: Node3D
func _ready() -> void: go.call_deferred()
func go() -> void:
	var a := OS.get_cmdline_user_args(); await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false; var tag := get_tree().current_scene.scene_file_path.get_file().get_basename()
	if game.part == 1: game.begin()
	else: game.arriving = {"carry": {}}; game.warm = 99; game.arrive()
	for i in 40: await get_tree().process_frame
	if game.chapter: game.chapter.live = false; game.chapter.due.clear(); game.chapter.locked = false; game.cam.post = []
	game.hud.visible = false; var w := get_window(); w.scaling_3d_scale = 1.0; w.msaa_3d = Viewport.MSAA_DISABLED; var p: Node3D = game.player; p.control = true; p.lit = true
	for k in range(2, a.size() - 2, 3):
		p.global_position = Vector3(float(a[k]), 0, float(a[k + 1])); if game.station.has_method("height"): p.global_position.y = game.station.height(p.global_position)
		p.yaw = deg_to_rad(float(a[k + 2])); p.wish = Vector2.ZERO; p.torch_up = true; p.arm = 1.0; p.settle = 1.0; p.power = 1.0; p.cell = 1.0; p.raise_t = -1.0; game.cam.snap(p.global_position, p.yaw)
		for i in 30: game.frame(1.0 / 60.0)
		await get_tree().process_frame
		var tris := []
		for t in [0.0, 0.9]:
			w.mesh_lod_threshold = t; for i in 3: RenderingServer.force_draw(false, 0.0)
			tris.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000); w.get_texture().get_image().save_png("%s/%s_%d_%s.png" % [a[1], tag, k / 3, "jauh" if t > 0.0 else "penuh"])
		print("beda %s %s,%s,%s  ribu segitiga: %d -> %d" % [tag, a[k], a[k + 1], a[k + 2], tris[0], tris[1]])
	get_tree().quit()
