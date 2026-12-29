extends "res://tests/tamat.gd"
## --headless res://lite/main.tscn -- langkah
func run() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	game.begin()
	c = game.chapter
	p = game.player
	c.leaves.clear()
	c.due.clear()
	c.live = false
	c.locked = false
	p.control = true
	var rig = game.cam
	for hz in [15,30,60]:
		var dt: float = 1.0 / hz
		p.reset_motion()
		p.global_position = Vector3(0.6,0,9.0)
		p.yaw = 0.0
		rig.snap(p.global_position,0.0)
		p.wish = Vector2(0,1)
		for i in hz: game.frame(dt)
		var start: Vector3 = p.global_position
		var across := 0.0
		var twist := 0.0
		p.wish = Vector2(0,-1)
		for i in hz:
			game.frame(dt)
			across = maxf(across,absf(p.global_position.x-start.x))
			twist = maxf(twist,absf(p.yaw))
		check(across < 0.015 and twist < 0.06 and p.global_position.z > start.z+0.28,
			"%d Hz balik lurus, simpangan %.1f cm, putaran %.1f°, mundur %.2f m" % [hz,100*across,rad_to_deg(twist),p.global_position.z-start.z])
	p.reset_motion()
	p.yaw = 0.0
	rig.snap(p.global_position,0.0)
	rig.follow(Vector2(-2.7,0.0),0.0)
	check(rig.owed > 0.5,"geser cepat menyisakan putaran")
	game.pause(true)
	game.pause(false)
	check(is_zero_approx(rig.owed),"jeda membatalkan putaran yang belum terjadi")
	rig.snap(p.global_position,0.0)
	rig.follow(Vector2(-2.7,0.0),0.0)
	rig.post = [Vector3(2,2,5),Vector3(0,1,1),48.0]
	for i in 4: game.frame(1.0/30.0)
	check(is_zero_approx(rig.owed),"potongan adegan tidak menyimpan geseran")
	p.global_position = Vector3(0.6,0,2.1)
	rig.post = []
	rig.tick(0.0,p,false,0.0)
	var lag: float = rig.pivot.distance_to(p.global_position + Vector3.UP*rig.PIVOT)
	check(lag < 0.01, "kamera mengikuti bahu setelah potongan, selisih %.3f m" % lag)
	var previous := ""
	var distinct := true
	for i in 64:
		var take: String = game.sound.variation("step_seng",5)
		if take == previous or not ResourceLoader.exists("res://audio/" + take + ".wav"): distinct = false
		previous = take
	check(distinct,"rekaman langkah tersedia dan berganti")
	await preload("res://tests/selesai.gd").finish(game,bad)
