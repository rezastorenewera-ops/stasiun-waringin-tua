extends Node
## Does hiding what stands behind walls leave the picture alone, and what does it save?   godot --path game -- hidden
var game: Node3D
func _ready() -> void: run.call_deferred()
func run() -> void:
	await get_tree().physics_frame; await get_tree().physics_frame; game.begin(); game.hud.visible = false; var rs := RenderingServer; game.told = {"lampu": 1, "jalan": 1}
	for x in [["peron", Vector3(0.1, 0, 5.0), 0.0], ["loket", Vector3(1.8, 0, 4.4), -1.45], ["ruang", Vector3(1.6, 0, -5.0), 0.0], ["balik", Vector3(1.6, 0, -9.0), PI], ["samping", Vector3(1.6, 0, -6.0), 1.5]]:
		game.player.global_position = x[1]; game.player.yaw = x[2]; game.cam.snap(x[1], x[2]); for i in 60: game.frame(1.0 / 60.0)
		var o := ""
		for on in [false, true]: get_viewport().use_occlusion_culling = on; await rs.frame_post_draw; await rs.frame_post_draw; o += "  %s %d objek" % ["dengan" if on else "tanpa", rs.viewport_get_render_info(get_viewport().get_viewport_rid(), rs.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, rs.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME)]
		print(x[0], o)
	get_tree().quit()
