extends Node
## Where the triangles and draw calls go, at several places.   godot --path game -- count
var game: Node3D
func _ready() -> void: run.call_deferred()
func run() -> void:
	await get_tree().physics_frame; await get_tree().physics_frame; game.begin(); game.hud.visible = false; var rs := RenderingServer; var st: Node3D = game.station; var mv: SubViewport = st.pane; var c0 := Time.get_ticks_usec()
	for i in 60: game.frame(1.0 / 60.0)
	print("logika %.2f ms per frame" % ((Time.get_ticks_usec() - c0) / 60000.0)); game.told = {"lampu": 1, "jalan": 1}
	for x in [["peron", Vector3(0.1, 0, 5.0), 0.0, true], ["awal", Vector3(0.05, 0, 11.6), 0.0, false], ["pintu", Vector3(0.45, 0, -0.6), 0.0, true], ["ruang", Vector3(1.6, 0, -5.0), 0.0, true], ["balik", Vector3(1.6, 0, -9.0), PI, true]]:
		game.player.global_position = x[1]; game.player.yaw = x[2]; game.cam.snap(x[1], x[2])
		if x[3] != game.player.torch_up: game.player.toggle_torch()
		for i in 150: game.frame(1.0 / 60.0)
		await rs.frame_post_draw; await rs.frame_post_draw; var o := []
		for v in [get_window().get_viewport_rid(), mv.get_viewport_rid()]:
			for t in [rs.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, rs.VIEWPORT_RENDER_INFO_TYPE_SHADOW]: o.append("%7d/%4d" % [rs.viewport_get_render_info(v, t, rs.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), rs.viewport_get_render_info(v, t, rs.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
		print("%-6s segitiga/draw  layar %s  bayangan %s  cermin %s  bayangan cermin %s  | total %d / %d" % ([x[0]] + o + [rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]))
	print("VRAM %.0f MB, tekstur %.0f MB" % [rs.get_rendering_info(rs.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, rs.get_rendering_info(rs.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0]); get_tree().quit()
