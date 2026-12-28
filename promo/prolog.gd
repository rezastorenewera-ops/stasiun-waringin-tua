extends Node
## Vertical in-engine plates. Copy to tests/ in an imported working copy.
## Run res://lite/main.tscn -- prolog <folder> [first_shot] [last_shot].
const FPS := 24
const LENGTHS := [78,78,102,108,78,108,42,96]
var game
var reads := false
var out := OS.get_cmdline_user_args()[1]
func _ready() -> void: run.call_deferred()

func run() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var args := OS.get_cmdline_user_args()
	var first := int(args[2]) if args.size() > 2 else 0
	var last := int(args[3]) if args.size() > 3 else LENGTHS.size()-1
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
	c.live = false
	get_window().scaling_3d_scale = 1.0
	s.lamp("kantor",true,true)
	s.lamp("hall",true,true)
	p.control = true
	p.visible = false
	p.global_position = Vector3(0.05,0,11.6)
	m.visible = true
	m.global_position = Vector3(0.98,0,-9.45)
	var number := 0
	for shot in LENGTHS.size():
		if shot < first or shot > last:
			number += LENGTHS[shot]
			continue
		print("shot ",shot," ",Time.get_ticks_msec())
		if shot == 3:
			p.visible = true
			cam.snap(p.global_position,0)
			p.wish = Vector2(0,0.86)
		if shot == 4:
			p.visible = false
			p.wish = Vector2.ZERO
			s.lamp("hall",true,true)
		if shot == 6:
			p.visible = true
			p.global_position = Vector3(5.7,0,8.15)
			p.yaw = PI
			p.rotation.y = PI
			cam.snap(p.global_position,PI)
			cam.pitch = -0.26
			cam.post = []
			for i in 48: game.frame(1.0/FPS)
			c.phone()
		if shot == 7:
			p.visible = false
			m.visible = false
			c.due.clear()
			c.hold = ""
			p.release_phone()
			s.lamp("hall",false,true)
		for i in range(-3 if shot != 6 else 0,LENGTHS[shot]):
			var u := maxf(0,float(i)/(LENGTHS[shot]-1))
			match shot:
				0: cam.post=[Vector3(-4.15+0.72*u,0.19+0.16*u,10.5-1.1*u),Vector3(0.35,2.78,-2.0),57.0]
				1: cam.post=[Vector3(0.38+0.19*u,1.46,-0.82-u*0.74),Vector3(1.12,1.52,-9.46),50.0]
				2: cam.post=[Vector3(-4.25+0.3*u,0.66+u*0.32,-16.3+2.1*u),Vector3(-7.4,1.89,-9.25+1.5*u),54.0]
				3:
					var at: Vector3 = p.global_position
					cam.post=[at+Vector3(0.42,1.39+u*0.1,2.70-u*0.34),at+Vector3(0.18,1.47,-1.35),55.0]
				4:
					cam.post=[Vector3(0.48+0.12*u,1.65,4.20-u*1.55),Vector3(0.65,1.62,-2.5),54.0]
					if i == 44: s.lamp("hall",false,true)
					if i == 47: m.visible = false
				5: cam.post=[Vector3(5.15+0.21*u,1.21+0.03*u,8.55-0.06*u),Vector3(5.62,0.88,9.03),38.0]
				7: cam.post=[Vector3(-3.70-u*0.26,0.05,10.2+0.4*u),Vector3(0.35,2.8,-2.0),56.0]
			game.frame(1.0/FPS)
			await RenderingServer.frame_post_draw
			if i < 0: continue
			var path := out.path_join("%04d.jpg" % number)
			var err := get_viewport().get_texture().get_image().save_jpg(path,0.962)
			if err != OK: get_tree().quit(1); return
			number += 1
	await preload("res://tests/selesai.gd").finish(game,0)
