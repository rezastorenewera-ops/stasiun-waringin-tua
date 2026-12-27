extends Node
## Plays a scene that runs by itself and photographs it at the given seconds.   -- putar <folder> <scene> <seconds,seconds,...>     scene: "karcis" the ticket punch in bab2, "" the opening, "akhir" the recordings, "kirim" the train leaving in chapter three, "rekam" the last film
var game: Node3D
func _ready() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false      # needs --fixed-fps 60 and no GPU particles
	if game.part == 1: game.begin()
	else: game.arriving = {"carry": {}}; game.warm = 99; game.hud.arrive(); game.arrive()
	var c = game.chapter; var t := 0.0
	match a[2]:
		"karcis":
			start({"bangun": true, "surat": true, "daftar": true, "karcis": true}, Vector3(0, 0, -13.35))
			c.punch()
		"akhir": start({"kirim": true}, Vector3(0.6, 0, 13.6)); c.ending()
		"kirim": start({"sorot": true, "gardu": true, "log": true, "kunci": true, "gembok": true, "belok": true}, Vector3(2.9, 0, -9.0)); c.send()
		"rekam": start({"buku": true, "tulis": true}, Vector3(0.6, 0, 13.4)); c.record()
	for w in a[3].split(","):
		while t < float(w): game.frame(1.0 / 60.0); game.hud.tick(1.0 / 60.0, 0.0); t += 1.0 / 60.0; if int(t * 60.0) % 120 == 0: await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s_%05.1f.jpg" % [a[1], a[2] if a[2] != "-" else "0", float(w)], 0.92); RenderingServer.render_loop_enabled = false
	c.forget(); get_tree().quit()
func start(marks: Dictionary, at: Vector3) -> void: var c = game.chapter; c.kept = {"f": marks, "at": at, "yaw": 0.0, "charge": 0.8, "goal": "", "where": "uji", "torch": false}; c.restore(); c.due.clear(); game.hud.fade = 0.0; game.hud.fade_to = 0.0
