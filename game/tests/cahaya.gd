extends Node
## Godot OpenGL capture, run with -- cahaya <existing output directory> [gerak].
var game: Node3D
var dest := ""
var failures := 0

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not DirAccess.dir_exists_absolute(args[1]):
		push_error("Pilih folder untuk hasil uji cahaya")
		get_tree().quit(1)
		return
	dest = args[1]
	await get_tree().physics_frame
	await get_tree().physics_frame
	seed(6301)
	game.stay = true
	game.begin()
	game.chapter.due.clear()
	game.chapter.leaves.clear()
	game.chapter.live = false
	game.hud.hide()
	game.master.call_off()
	get_window().scaling_3d_scale = 1.0
	game.station.door_t = -1.0
	game.station.door_level = 1.0
	await shot("peron", Vector3(0.05,0,11.6), 0.0, -0.05)
	await shot("pintu", Vector3(0.7,0,5.3), 0.0, 0.02)
	game.station.door_level = 0.0
	game.station.lamp("hall", true, true)
	game.master.visible = true
	game.master.stand(Vector3(0.98,0,-9.45), Vector3(1,0,-5))
	await shot("bangku", Vector3(0.65,0,-4.0), 0.04, -0.11)
	await shot("senter", Vector3(0.5,0,-4.5), 0.96, 0.08, true)
	game.station.lamp("hall", false, true)
	await shot("padam", Vector3(0.65,0,-4.0), 0.04, -0.11)
	game.station.lamp("kantor", true, true)
	await shot("kantor", Vector3(5.7,0,8.15), PI, -0.26, true)
	game.cam.post = [Vector3(4.8,1.45,7.9),Vector3(5.67,0.8,8.9),40.0]
	await shot("telepon", Vector3(6.6,0,7.7), PI, 0.0)
	game.cam.post = []
	game.station.lamp("kantor", false, true)
	game.station.darken(true)
	await shot("mati", Vector3(0.65,0,-4.0), 0.04, -0.11)
	if "gerak" in args:
		await sweep()
	await preload("res://tests/selesai.gd").finish(game, failures)

func shot(id: String, at: Vector3, yaw: float, pitch: float, torch := false) -> void:
	var p = game.player
	p.global_position = at
	p.yaw = yaw
	p.rotation.y = yaw
	p.control = true
	p.wish = Vector2.ZERO
	p.lit = torch
	p.torch_up = torch
	p.settle = 1.0
	p.arm = float(torch)
	p.power = float(torch)
	p.raise_t = -1.0
	p.cell = 1.0
	game.cam.snap(at,yaw)
	game.cam.pitch = pitch
	game.cam.aim_w = float(torch)
	for j in 75:
		game.frame(1.0 / 60.0)
	for j in 3:
		await RenderingServer.frame_post_draw
	save(id)

func sweep() -> void:
	# Cross the doorway, then turn towards the window wall. Advance at 60 Hz,
	# capturing every third frame so the same path can run on a software GPU.
	game.station.darken(false)
	game.station.lamp("hall", true, true)
	game.player.global_position = Vector3(0.6, 0.0, 5.5)
	for i in 72:
		var u := float(i) / 71.0
		var eye := Vector3(0.67, 1.52, lerpf(1.0, -4.7, u))
		var yaw := 1.13 * smoothstep(0.42, 1.0, u)
		game.cam.post = [eye, eye + Vector3(-sin(yaw), -0.07, -cos(yaw)), 57.0]
		for j in 3:
			game.frame(1.0 / 60.0)
		await RenderingServer.frame_post_draw
		save("gerak_%03d" % i)

func save(id: String) -> void:
	var frame := get_viewport().get_texture().get_image()
	var err := frame.save_jpg(dest + "/" + id + ".jpg",0.97)
	if err != OK: failures += 1
	print("CAPTURE ", id, " ", game.cam.global_position, " ", frame.get_size())
