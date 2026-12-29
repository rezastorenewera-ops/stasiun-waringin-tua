extends "res://tests/tamat.gd"
## Fixed joints must stay within 0.05 mm across every animation key.
func run() -> void:
	p = game.player
	var max_error := 0.0
	for i in p.nb:
		if i in p.moving_joints: continue
		var origin: Vector3 = p.skel.get_bone_pose_position(i)
		var track: int = 2*i+1
		for clip in [p.c_idle,p.c_walk,p.c_raise,p.c_aim]:
			for k in clip.track_get_key_count(track):
				max_error = maxf(max_error,origin.distance_to(clip.track_get_key_value(track,k)))
	check(max_error < 0.00005,"selisih posisi sendi tetap %.6f mm" % (max_error*1000.0))
	await preload("res://tests/selesai.gd").finish(game,bad)
