extends Node
## Can the player be pushed out of the world?  From every place he can stand he is pushed in eight directions, sliding along what he meets.   -- tembus [part of]     (bab2: the train; other chapters: the box given in KOTAK)
var game: Node3D
func _ready() -> void: go.call_deferred()
func go() -> void:
	var a := OS.get_cmdline_user_args(); await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false
	if game.part == 1: game.begin()
	else: game.arriving = {"carry": {}}; game.warm = 99; game.arrive()
	var p: CharacterBody3D = game.player; var s = game.station; var c = game.chapter; c.live = false; c.due.clear(); c.locked = false; game.set_process(false); game.set_physics_process(false)
	for n in s.doors: s.set_open(n, 1.0)
	await get_tree().physics_frame; await get_tree().physics_frame
	p.collision_mask = 5      # the scene in which he wakes in his seat has it off
	var part := int(a[1]) if a.size() > 2 else 0; var of := int(a[2]) if a.size() > 2 else 1; var out := {}; var n := 0; var i := 0; var z := 0.0
	while z > -57.0:
		z -= 0.25; i += 1
		if i % of != part: continue
		for x in [-1.0, -0.6, -0.2, 0.2, 0.6, 1.0]:
			var at := Vector3(x, 0, z); at.y = s.height(at)
			for k in 8:
				var d := Vector3(sin(k * PI / 4), 0, cos(k * PI / 4)); p.global_position = at + Vector3.UP * 0.01
				if p.test_move(p.global_transform, Vector3.ZERO): continue      # something stands here
				n += 1
				for step in 40:
					var hit := p.move_and_collide(d * 0.04)
					if hit: var q := hit.get_remainder().slide(hit.get_normal()); q.y = 0.0; p.move_and_collide(q)
				var e := p.global_position
				if absf(e.x) > 1.72 or e.z > 0.6 or e.z < -58.0: out["%.1f,%.1f" % [e.x, snappedf(e.z, 0.5)]] = [at, d, e]
	for k in out: print("tembus: dari %.2f,%.2f arah %.1f,%.1f sampai %.2f,%.2f (%s)" % [out[k][0].x, out[k][0].z, out[k][1].x, out[k][1].z, out[k][2].x, out[k][2].z, s.place_of(out[k][0])])
	print("SELESAI %d dorongan, %d tembus" % [n, out.size()]); get_tree().quit()
