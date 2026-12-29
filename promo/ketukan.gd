extends Node
## Shoot portraits with the real rigs, lights and weather, without the HUD.
var game: Node3D
var args := OS.get_cmdline_user_args()
var dest := args[1]
const FRAMES := [44, 66, 56, 52, 48, 32, 60, 42, 21, 68, 48, 54]
const DT := 1.0 / 24.0

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	seed(6308)
	game.stay = true
	game.begin()
	game.hud.hide()
	var p = game.player
	var c = game.chapter
	var cam = game.cam
	var s = game.station
	var m = game.master
	c.due.clear()
	c.leaves.clear()
	c.locked = false
	c.live = false
	get_window().scaling_3d_scale = 1.0
	s.door_t = -1.0
	s.door_level = 1.0
	s.lamp("kantor",true,true)
	s.lamp("hall",true,true)
	m.call_off()
	var scout := "scout" in args
	for shot in FRAMES.size():
		if not scout and str(shot) not in args: continue
		print("SHOT ",shot," ",Time.get_ticks_msec())
		p.visible = shot in [0,1,2,4,10,11]
		p.global_position = Vector3(0.26,0,10.8)
		p.control = true
		p.wish = Vector2.ZERO
		p.yaw = 0.0
		p.rotation.y = 0.0
		p.torch_up = false
		p.lit = false
		p.arm = 0.0
		p.power = 0.0
		p.settle = 1.0
		m.visible = shot in [6,7,8]
		m.stand(Vector3(1.0,0,-9.4),Vector3(1,0,1))
		s.door_level = 1.0
		s.lamp("hall",true,true)
		cam.snap(p.global_position,0)
		cam.post = []
		if shot == 2: p.global_position = Vector3(0.07,0,3.95)
		if shot == 4: p.global_position = Vector3(0.6,0,1.3)
		if shot == 7: m.stand(Vector3(0.92,0,-5.4),Vector3(-1.5,0,-5.1))
		if shot == 8: m.stand(Vector3(0.62,0,-3.20),Vector3(0.7,0,1))
		if shot == 10 or shot == 11:
			p.global_position = Vector3(5.7,0,8.15)
			p.yaw = PI
			p.rotation.y = PI
			cam.snap(p.global_position,PI)
		for j in 24: game.frame(DT)
		if shot in [0,1]: p.wish = Vector2(0,0.86)
		if shot in [10,11]: c.phone()
		if shot == 11 and p.lift < 0.95:
			for j in 50: game.frame(DT)
		var count: int = FRAMES[shot]
		for i in count:
			var u := float(i)/(count-1)
			var a: Vector3 = p.global_position
			var h: Vector3 = p.bone_at("head")
			match shot:
				0: cam.post=[a+Vector3(-0.38,0.08,1.23),a+Vector3(-0.05,0.25,0.03),38.0]
				1: cam.post=[a+Vector3(-1.3+0.8*u,1.24,2.05),a+Vector3(0.24,1.54,-0.88),48.0]
				2: cam.post=[h+Vector3(-0.42+u*0.15,0.02,-0.58),h+Vector3(-0.02,0.017,-0.05),29.0]
				3: cam.post=[Vector3(-4.8+0.8*u,0.65,1.6),Vector3(0.68,2.5,-1.6),51.0]
				4: cam.post=[a+Vector3(0.34,1.52,1.34-0.58*u),Vector3(0.84,1.55,-9.5),45.0]
				5: cam.post=[Vector3(5.96-0.12*u,1.07,8.67-u*0.04),Vector3(5.62,0.895,9.015),45.0]
				6:
					cam.post=[Vector3(0.54+0.21*u,1.41,-1.55-u*1.3),Vector3(1.05,1.39,-9.4),38.0]
					if i == 29: s.lamp("hall",false,true)
					if i == 33: m.visible = false
					if i == 39: s.lamp("hall",true,true)
				7:
					cam.post=[Vector3(1.19-0.12*u,1.47,-3.7-u*0.4),Vector3(0.89,1.51,-5.4),37.0]
				8: cam.post=[Vector3(0.59,1.51,-2.23-u*0.34),Vector3(0.62,1.67,-3.2),31.0]
				9: cam.post=[Vector3(-2.95-u*0.75,0.46,6.8-u*1.4),Vector3(-5.9,1.47,-8),44.0]
			game.frame(DT)
			if shot == 7: m.head.rotation.y = 1.23*smoothstep(0.15,0.93,u)
			if shot in [10,11]:
				h = p.bone_at("head")
				var at := Vector3(5.62,0.935,9.02)
				if shot == 10:
					var f := smoothstep(0.28,0.84,u)
					cam.global_position = Vector3(6.23,1.18,9.36).lerp(h+Vector3(0.62,0.02,0.21),f)
					cam.look_at(at.lerp(h+Vector3(0.08,0.01,0.06),f))
					cam.fov = 42.0
				else:
					cam.global_position = h+Vector3(0.73-0.18*u,0.035,0.12+0.049*u)
					cam.look_at(h+Vector3(0.09,-0.024,0.078))
					cam.fov = 35.0
				s.tick(0,cam,p)
				if shot == 11: s.brightness(0.52 - 0.22*u)
			if scout and i not in [4,count/2,count-1]: continue
			if scout or i == 0: await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var err := get_viewport().get_texture().get_image().save_jpg(dest.path_join("%02d_%03d.jpg" % [shot,i]),0.975)
			if err != OK: get_tree().quit(1); return
	await preload("res://tests/selesai.gd").finish(game,0)
