extends "res://tests/ketukan.gd"
## Alternate angles for the studio cut. The nightmare material stays in this shoot.
func run() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	seed(631974)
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
	p.global_position = Vector3(5.7,0,8.15)
	p.yaw = PI
	p.rotation.y = PI
	p.lit = false
	p.torch_up = false
	p.arm = 0.0
	p.power = 0.0
	cam.snap(p.global_position,PI)
	for j in 24: game.frame(DT)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://tests/malam.gdshader")
	for shot in [12,13,14,15]:
		if str(shot) not in args: continue
		p.visible = shot == 14
		m.visible = shot in [14,15]
		if shot == 14:
			c.phone()
			for j in 50: game.frame(DT)
			m.stand(Vector3(4.22,0,8.30),Vector3(6.4,0,8.2))
		if shot == 15:
			m.stand(Vector3(0.62,0,-3.20),Vector3(0.62,0,1))
			m.head.get_node("chr_flat").material_override = mat
		var n: int = [56,52,58,18][shot-12]
		for i in n:
			game.frame(DT)
			var u := float(i)/(n-1)
			match shot:
				12:
					cam.global_position = Vector3(6.05-0.21*u,1.017,8.78-0.06*u)
					cam.look_at(Vector3(5.62,0.907,9.02))
					cam.fov = 39.0
				13:
					cam.global_position = Vector3(-3.75+u*0.7,0.13+0.57*u,4.8-1.84*u)
					cam.look_at(Vector3(0.48,2.32,-1.8))
					cam.fov = 54.0
				14:
					var h: Vector3 = p.bone_at("head")
					cam.global_position = h+Vector3(0.61,0.007,-0.112-0.12*u)
					cam.look_at(h+Vector3(0,-0.016,-0.04-0.15*u))
					cam.fov = 34.0
					m.visible = i > 27
				15:
					var f := 1.0-pow(1.0-u,4)
					var jerk := sin(1.73*i)*0.008
					m.head.rotation = Vector3(0.11*f,0.23*(1-f)+jerk*5,-0.20+0.37*f+jerk*4)
					mat.set_shader_parameter("cry",smoothstep(0.06,0.55,u))
					cam.global_position = Vector3(0.62+jerk,1.54+0.053*f,-2.28-0.473*f)
					cam.look_at(Vector3(0.62-0.012*f,1.62-0.031*f+jerk,-3.03))
					cam.rotate_object_local(Vector3.BACK,0.11-0.24*u)
					cam.fov = 36.0
			s.tick(0,cam,p)
			if "scout" in args and i not in [0,4,n/2,n-1]: continue
			if i == 0: await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var err := get_viewport().get_texture().get_image().save_jpg(dest.path_join("%02d_%03d.jpg" % [shot,i]),0.98)
			if err != OK: get_tree().quit(1); return
	await preload("res://tests/selesai.gd").finish(game,0)
