extends Node
## What he touches while walking at something.   -- sentuh x z yaw_degrees seconds
var game: Node3D
func _ready() -> void: go.call_deferred()
func go() -> void:
	var a := OS.get_cmdline_user_args(); await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false; game.begin(); var p = game.player; game.chapter.live = false; game.chapter.due.clear(); game.chapter.locked = false; p.control = true
	var at := Vector3(float(a[1]), 0, float(a[2])); p.global_position = at; p.yaw = deg_to_rad(float(a[3])); p.cam_yaw = p.yaw; await get_tree().physics_frame
	if a.size() > 5:      # where he is held: what every direction says
		for k in 8:
			var d := Vector3(-sin(k * PI / 4), 0, -cos(k * PI / 4)); var hit: KinematicCollision3D = p.move_and_collide(d * 0.03, true, 0.001, true); print("arah %d %s" % [k * 45, "bebas" if hit == null else ", ".join(range(hit.get_collision_count()).map(func(j: int) -> String: return "%s n %.2v" % [hit.get_collider_shape(j).name, hit.get_normal(j)])) + " dalam %.3f jalan %.3v" % [hit.get_depth(), hit.get_travel()]])
	for i in int(float(a[4]) * 30.0):
		p.wish = Vector2(0, 1); p.tick(1.0 / 30.0)
		if i % 6 == 0:
			var l := ""
			for d in [Vector3(0, 0, -0.05), Vector3(0.05, 0, 0), Vector3(-0.05, 0, 0), Vector3(0, 0, 0.05)]:
				var hit: KinematicCollision3D = p.move_and_collide(d, true, 0.001, true); l += " | " + ("bebas" if hit == null else "%s n %.2v dalam %.3f jalan %.3f" % [hit.get_collider_shape().name, hit.get_normal(), hit.get_depth(), hit.get_travel().length()])
			print("%.2f  %.3v walk %.2f %s" % [i / 30.0, p.global_position, p.walk, l])
	get_tree().quit()
