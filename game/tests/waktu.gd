extends Node
## Where the game's own time goes, part by part, while he walks and turns.   -- waktu [frames]
var game: Node3D
func _ready() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); var n := int(a[1]) if a.size() > 1 else 600; await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false
	if game.part == 1: game.begin()
	else: game.arriving = {"carry": {}}; game.warm = 99; game.arrive()
	var p = game.player; game.chapter.due.clear(); game.chapter.leaves.clear(); game.chapter.locked = false; game.cam.post = []; p.control = true; p.sit = 0.0; p.global_position = Vector3(0.6, 0, 9) if game.part == 1 else Vector3(0, 0, -5); p.global_position.y = game.station.height(p.global_position)
	p.torch_up = true; p.lit = true; p.arm = 1.0; p.settle = 1.0; p.power = 1.0; p.cell = 1.0; p.raise_t = -1.0; game.cam.snap(p.global_position, 0.0); var dt := 1.0 / 60.0; var T := {}; var M := {}; var at := [0]
	var clock := func(what: String, f: Callable) -> void: var c := Time.get_ticks_usec(); f.call(); c = Time.get_ticks_usec() - c; T[what] = T.get(what, 0) + c; if c > 3000: M["%s@%d" % [what.strip_edges(), at[0]]] = c / 1000
	for i in n:
		at[0] = i; p.wish = Vector2(0, -1 if (i / 90) % 2 == 0 else 0); game.look.x = 0.02 * sin(i * 0.03); game.cam.turn(game.look); game.look = Vector2.ZERO; p.cam_yaw = game.cam.yaw; p.cam_pitch = game.cam.pitch; p.aim_at = game.cam.aim_point
		clock.call("pemain", p.tick.bind(dt)); clock.call("kamera", game.cam.tick.bind(dt, p, p.torch_up, p.walk)); clock.call("bab", game.chapter.tick.bind(dt)); clock.call("dia", game.master.tick.bind(dt, p, game.cam)); clock.call("dunia", game.station.tick.bind(dt, game.cam, p)); clock.call("suara", game.sound.tick.bind(dt, game.cam)); clock.call("layar", game.hud.tick.bind(dt, 0.0))
		clock.call("  pose", p.pose.bind(0.0)); clock.call("  kaki", p.stand.bind(0.0, 0.0)); clock.call("  kain", p.drape.bind(0.5, 1.0, 1.0, 0.1, 0.1)); clock.call("  arah", p.point.bind(0.0, 1.0))
		if i % 60 == 0: await get_tree().physics_frame
	var s := 0.0; for k in T: s += T[k] if not k.begins_with(" ") else 0
	print("waktu %s: %.3f ms   " % [game.part, s / 1000.0 / n], ", ".join(T.keys().map(func(k: String) -> String: return "%s %.3f" % [k, T[k] / 1000.0 / n]))); print("  lonjakan (ms): ", M); get_tree().quit()
