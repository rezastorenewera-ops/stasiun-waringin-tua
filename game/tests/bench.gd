extends Node
## What each part of the picture costs on this machine.   godot --path game -- bench [place]
var game: Node3D
func _ready() -> void: run.call_deferred()
func ms(k := 2) -> float:
	for i in 1: game.frame(1.0 / 60.0); await RenderingServer.frame_post_draw
	var c := Time.get_ticks_usec(); for i in k: game.frame(1.0 / 60.0); await RenderingServer.frame_post_draw
	return (Time.get_ticks_usec() - c) / 1000.0 / k
func run() -> void:
	await get_tree().physics_frame; await get_tree().physics_frame; game.begin(); game.hud.visible = false; var st: Node3D = game.station; var env: Environment = st.get_node("WorldEnvironment").environment; var root := get_window(); var air: Node3D = st.get_node("Atmosphere"); var L: Array = [st.door, st.tubes[0], st.tubes[1], st.post]
	game.player.global_position = Vector3(0.1, 0, 5.0); game.cam.snap(game.player.global_position, 0.0); game.told = {"lampu": 1, "jalan": 1}
	var base: float = await ms(3); print("semua menyala %.0f ms" % base)
	var parts := {"cermin genangan": [func() -> void: st.pane.render_target_update_mode = SubViewport.UPDATE_DISABLED, func() -> void: st.pane.render_target_update_mode = SubViewport.UPDATE_ALWAYS],
		"hujan dan percikan": [func() -> void: air.visible = false, func() -> void: air.visible = true],
		"kabut volumetrik": [func() -> void: env.volumetric_fog_enabled = false, func() -> void: env.volumetric_fog_enabled = true],
		"SSAO + SSIL": [func() -> void: env.ssao_enabled = false; env.ssil_enabled = false, func() -> void: env.ssao_enabled = true; env.ssil_enabled = true],
		"FSR2": [func() -> void: root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR, func() -> void: root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2],
		"bayangan lampu": [func() -> void: for l in L: l.shadow_enabled = false, func() -> void: for l in L: l.shadow_enabled = true],
		"penjelajah": [func() -> void: game.player.skel.visible = false, func() -> void: game.player.skel.visible = true],
		"tanaman": [func() -> void: st.get_node("Station/Foliage").visible = false, func() -> void: st.get_node("Station/Foliage").visible = true]}
	for k in parts: parts[k][0].call(); var t: float = await ms(); print("%-20s %6.0f ms (%.0f%%)" % [k, base - t, 100.0 * (base - t) / base]); parts[k][1].call()
	print("segitiga %d, objek %d, draw call %d, VRAM %.0f MB (tekstur %.0f)" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0]); get_tree().quit()
