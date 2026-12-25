extends Node
## Everything you hear. Loops are mixed by where the ears are; one-shots come from the place that made them.
var loops := {}; var shots := {}; var rng := RandomNumberGenerator.new(); var crackle_at := 0.0; var drop_in := 2.0; var dread := 0.0; var hum: Array[AudioStreamPlayer3D] = []
var player: Node3D; var station: Node3D; var master: Node3D
func stream(n: String) -> AudioStreamWAV: return load("res://audio/%s.wav" % n)
func setup(p: Node3D, s: Node3D, m: Node3D) -> void:
	player = p; station = s; master = m
	if AudioServer.get_bus_index("Hall") < 0:
		AudioServer.add_bus(); var i := AudioServer.bus_count - 1; AudioServer.set_bus_name(i, "Hall"); AudioServer.set_bus_send(i, "Efek"); var rv := AudioEffectReverb.new(); rv.room_size = 0.62; rv.damping = 0.55; rv.wet = 0.26; rv.dry = 1.0; rv.predelay_msec = 26.0; rv.hipass = 0.08; AudioServer.add_bus_effect(i, rv)
	if AudioServer.get_bus_effect_count(0) == 0: var li := AudioEffectHardLimiter.new(); li.ceiling_db = -0.8; AudioServer.add_bus_effect(0, li)
	for n in ["rain_yard", "rain_roof", "rain_inside", "room_air", "dread", "bow"]:
		var st := stream(n); st.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.loop_end = int(st.get_length() * st.mix_rate + 0.5); var a := AudioStreamPlayer.new(); a.stream = st; a.bus = "Suasana"; a.volume_db = -80.0; add_child(a); a.play(); loops[n] = a
	for i in 3:
		var st := stream("hum"); st.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.loop_end = int(st.get_length() * st.mix_rate + 0.5); var a := AudioStreamPlayer3D.new(); a.stream = st; a.bus = "Suasana"; a.unit_size = 1.4; a.max_distance = 14.0; a.volume_db = -20.0; add_child(a); a.global_position = [Vector3(0.55, 2.84, 3.55), Vector3(0.55, 2.88, 10.5), Vector3(0.55, 3.6, -1.63)][i]; a.pitch_scale = [1.0, 1.004, 0.997][i]; a.play(); hum.append(a)
	p.stepped.connect(func(f: int, k: float) -> void: at("step_%s_%d" % ["dry" if inside(p.global_position) > 0.6 else "wet", rng.randi_range(0, 7)], p.global_position + Vector3((f * 2 - 1) * 0.1, 0.05, 0), linear_to_db(clampf(k, 0.15, 1.3)) - 9.0, rng.randf_range(0.95, 1.05), 3.0))
	p.switched.connect(func(on: bool) -> void: at("switch_on" if on else "switch_off", p.beam_from(), -9.0, 1.0, 2.0))
	p.flickered.connect(func(k: float) -> void: at("contact_%d" % rng.randi_range(0, 2), p.beam_from(), -13.0 + linear_to_db(clampf(k, 0.3, 1.0)), 1.0, 2.0))
	s.lamp_dipped.connect(func(_w: String, k: float) -> void:
		if s.time > crackle_at: crackle_at = s.time + 0.05; at("crackle_%d" % rng.randi_range(0, 3), Vector3(0.55, 3.5, -1.63), -7.0 + linear_to_db(clampf(k, 0.2, 1.0)), rng.randf_range(0.9, 1.1), 3.0))
	m.noticed.connect(func() -> void: at("creak_0", m.global_position + Vector3.UP, -5.0, 1.0, 5.0)); m.gone.connect(func() -> void: at("his_step_0", m.global_position, 2.0, 1.0, 5.0))
func inside(q: Vector3) -> float: return smoothstep(-1.6, -3.4, q.z)
func at(n: String, where: Vector3, db := 0.0, pitch := 1.0, size := 3.0) -> void:
	var a := AudioStreamPlayer3D.new(); a.stream = stream(n); a.volume_db = db; a.pitch_scale = pitch; a.unit_size = size; a.max_distance = 40.0; a.bus = "Hall" if inside(where) > 0.3 else "Efek"; add_child(a); a.global_position = where; a.finished.connect(a.queue_free); a.play()
func flat(n: String, db := 0.0) -> void: var a := AudioStreamPlayer.new(); a.stream = stream(n); a.bus = "Efek"; a.volume_db = db; add_child(a); a.finished.connect(a.queue_free); a.play()
func tick(dt: float, cam: Camera3D) -> void:
	var k := inside(cam.global_position); var g := {"rain_yard": lerpf(1.0, 0.10, k), "rain_roof": lerpf(0.85, 0.05, k), "rain_inside": lerpf(0.12, 1.0, k), "room_air": 0.25 + 0.75 * k, "dread": dread * 0.9, "bow": smoothstep(0.55, 1.0, dread) * 0.5}
	for n in g: var a: AudioStreamPlayer = loops[n]; a.volume_db = move_toward(a.volume_db, linear_to_db(maxf(g[n], 0.0004)), dt * 26.0)
	hum[2].volume_db = -20.0 + linear_to_db(maxf(station.door_level, 0.0004)); drop_in -= dt
	if drop_in < 0.0: drop_in = rng.randf_range(0.5, 2.6); at("drop_%d" % rng.randi_range(0, 5), Vector3(rng.randf_range(-1.0, 5.5), 0.1, rng.randf_range(-12.0, 9.0)), rng.randf_range(-26.0, -16.0), rng.randf_range(0.9, 1.12), 5.0)
