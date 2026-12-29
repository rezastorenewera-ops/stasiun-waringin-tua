extends Node
## Everything you hear. Loops are mixed by where the ears are; one-shots come from the place that made them.
var loops := {}; var shots := {}; var rng := RandomNumberGenerator.new(); var crackle_at := 0.0; var drop_in := 2.0; var dread := 0.0; var wetness := 1.0; var hum: Array[AudioStreamPlayer3D] = []
var player: Node3D; var station: Node3D; var master: Node3D
# Repeated footsteps and contacts should not reopen their files on each stride.
# Loop playback sets its own loop points, so keep those resources separate.
func stream(n: String) -> AudioStreamWAV:
	if not shots.has(n): shots[n] = load("res://audio/%s.wav" % n)
	return shots[n]

const Settings = preload("res://core/settings.gd")
var score: AudioStreamPlayer
var menu_active := false
var mix_menu := 0.0
var fades: Array[Tween] = []
var frozen := false

func menu_music(on: bool) -> void:
	menu_active = on
	if not on or score: return
	score = AudioStreamPlayer.new()
	score.bus = "Musik"
	score.stream = load("res://audio/peron_malam.ogg")
	score.volume_db = -65.0
	add_child(score)
	score.play()
	# Start the rain behind the piano even during the slow shader warm-up.
	loops.rain_yard.volume_db = -24.0
	loops.rain_roof.volume_db = -25.0
	mix_menu = 1.0

func mix_title(dt: float) -> void:
	if not score: return
	mix_menu = move_toward(mix_menu,1.0 if menu_active else 0.0,dt * 0.85)
	score.volume_db = move_toward(score.volume_db,0.0 if menu_active else -65.0,dt * 50.0)
	if not menu_active and score.volume_db <= -65.0:
		score.stop()
		score.queue_free()
		score = null

var pending: Array[AudioStreamPlayer3D] = []
func freeze(on: bool) -> void:
	if frozen == on: return
	frozen = on
	# Freeze playheads AND silence the final mix, including reverb tails.
	# Reapplying the settings while paused must not unmute the master.
	if on:
		Settings.paused_audio = true
		AudioServer.set_bus_mute(0,true)
	for fade in fades:
		if not fade.is_valid(): continue
		if on: fade.pause()
		else: fade.play()
	for voice in get_children():
		if voice is AudioStreamPlayer or voice is AudioStreamPlayer3D:
			voice.stream_paused = on
			# A positional play request starts at the next physics tick. It
			# cannot be paused yet, so defer its start until play resumes.
			if on and voice is AudioStreamPlayer3D and voice.playing and not voice.stream_paused:
				voice.stop()
				pending.append(voice)
	if not on:
		for voice in pending:
			if is_instance_valid(voice): voice.play()
		pending.clear()
		Settings.paused_audio = false
		Settings.sound()

func stop_all() -> void:
	pending.clear()
	for voice in get_children():
		if voice is AudioStreamPlayer or voice is AudioStreamPlayer3D: voice.stop()

func _exit_tree() -> void:
	stop_all()
	shots.clear()
	if frozen:
		Settings.paused_audio = false
		Settings.sound()

func setup(p: Node3D, s: Node3D, m: Node3D) -> void:
	player = p; station = s; master = m
	if AudioServer.get_bus_index("Hall") < 0:
		AudioServer.add_bus(); var i := AudioServer.bus_count - 1; AudioServer.set_bus_name(i, "Hall"); AudioServer.set_bus_send(i, "Efek"); var rv := AudioEffectReverb.new(); rv.room_size = 0.62; rv.damping = 0.55; rv.wet = 0.26; rv.dry = 1.0; rv.predelay_msec = 26.0; rv.hipass = 0.08; AudioServer.add_bus_effect(i, rv)
	if AudioServer.get_bus_effect_count(0) == 0: var li := AudioEffectHardLimiter.new(); li.ceiling_db = -0.8; AudioServer.add_bus_effect(0, li)
	for n in ["rain_yard", "rain_roof", "rain_inside", "room_air", "dread", "bow"]:
		var st := load("res://audio/%s.wav" % n) as AudioStreamWAV; st.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.loop_end = int(st.get_length() * st.mix_rate + 0.5); var a := AudioStreamPlayer.new(); a.stream = st; a.bus = "Suasana"; a.volume_db = -80.0; add_child(a); a.play(); loops[n] = a
	for i in 0 if s.has_method("inside") else 3:
		var st := stream("hum"); st.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.loop_end = int(st.get_length() * st.mix_rate + 0.5); var a := AudioStreamPlayer3D.new(); a.stream = st; a.bus = "Suasana"; a.unit_size = 1.4; a.max_distance = 14.0; a.volume_db = -20.0; add_child(a); a.global_position = [Vector3(0.55, 2.84, 3.55), Vector3(0.55, 2.88, 10.5), Vector3(0.55, 3.6, -1.63)][i]; a.pitch_scale = [1.0, 1.004, 0.997][i]; a.play(); hum.append(a)
	p.stepped.connect(footstep)
	p.switched.connect(func(on: bool) -> void: at("switch_on" if on else "switch_off", p.beam_from(), -9.0, 1.0, 2.0))
	p.flickered.connect(func(k: float) -> void: at("contact_%d" % rng.randi_range(0, 2), p.beam_from(), -13.0 + linear_to_db(clampf(k, 0.3, 1.0)), 1.0, 2.0))
	s.lamp_dipped.connect(func(_w: String, k: float) -> void:
		if s.time > crackle_at: crackle_at = s.time + 0.05; at("crackle_%d" % rng.randi_range(0, 3), (Vector3(0.55, 3.5, -1.63) if _w == "door" or not s.has_method("lit") else s.bulb_near(_w, p.global_position)), -7.0 + linear_to_db(clampf(k, 0.2, 1.0)), rng.randf_range(0.9, 1.1), 3.0))
	m.noticed.connect(func() -> void: at("creak_0", m.global_position + Vector3.UP, -5.0, 1.0, 5.0)); m.gone.connect(func() -> void: at("his_step_0", m.global_position, 2.0, 1.0, 5.0))
	if m.has_signal("stepped"): m.stepped.connect(pursuer_step)

# Avoid repeating the identical recording on consecutive landings.
var last_step := {}
func variation(group: String, count: int) -> String:
	var previous: int = last_step.get(group,-1)
	var index := rng.randi_range(0,count-2 if previous >= 0 else count-1)
	if previous >= 0 and index >= previous: index += 1
	last_step[group] = index
	return "%s_%d" % [group,index]

func footstep(foot: int, strength: float) -> void:
	var pos: Vector3 = player.global_position + player.global_basis * Vector3((foot*2-1)*0.105,0.05,0)
	var floor_type := under(pos)
	var metal: bool = station.has_method("on_sheet") and station.on_sheet(pos,0.05) > 0.0
	var gain := linear_to_db(clampf(strength,0.15,1.3))
	if metal:
		at(variation("step_seng",5),pos,gain-8.0,rng.randf_range(0.93,1.07),3.2)
	var count := 8 if floor_type in ["dry","wet"] else 6
	at(variation("step_"+floor_type,count),pos,gain-(15.0 if metal else 9.0),rng.randf_range(0.95,1.05),3.0)

func pursuer_step(pos: Vector3) -> void:
	# One line test per step, never per frame. Keep the direction audible
	# behind a shut door, but reserve the sharp key rattle for open paths.
	var clear_path: bool = master.open_line(pos + Vector3.UP,player.global_position + Vector3.UP)
	var wet := master.get("deaf") != null
	var step := variation("dia_basah" if wet else "his_step",3)
	at(step,pos + Vector3.UP*0.05,3.0 if clear_path else -5.0,rng.randf_range(0.92,1.04),4.5)
	if clear_path and not wet and rng.randf() < 0.22:
		at(variation("dia_kunci",3),pos+Vector3.UP,-7.0,rng.randf_range(0.94,1.06),4.0)

func inside(q: Vector3) -> float: return station.inside(q) if station.has_method("inside") else maxf(smoothstep(-1.6, -3.4, q.z) * smoothstep(-2.3, -1.6, q.x), maxf(smoothstep(3.3, 3.9, q.x) * float(q.z < 13.0), 0.85 * smoothstep(-6.3, -6.8, q.x) * float(q.x > -9.3 and q.z < -1.1 and q.z > -18.8)))
func under(q: Vector3) -> String: return station.under(q) if station.has_method("under") else "batu" if q.x < -2.45 and q.y < -0.4 else "kayu" if q.x < -5.7 else "dry" if inside(q) > 0.6 else "wet"
# ---- sounds that go on, each in its place
var going := {}
func loop(n: String, where: Variant, on: bool, size := 3.0, db := 0.0) -> void:
	if not on:
		if going.has(n): var g: Node = going[n]; going.erase(n); var t := create_tween(); fades = fades.filter(func(f: Tween) -> bool: return f.is_valid()); fades.append(t); t.tween_property(g, "volume_db", -60.0, 0.9 if n != "telepon" else 0.02); t.tween_callback(g.queue_free)
		return
	if going.has(n): return
	var st := load("res://audio/%s.wav" % n) as AudioStreamWAV; st.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.loop_end = int(st.get_length() * st.mix_rate + 0.5)
	if where == null: var f := AudioStreamPlayer.new(); f.stream = st; f.bus = "Efek"; f.volume_db = db; add_child(f); f.play(); going[n] = f; return
	var a := AudioStreamPlayer3D.new(); a.stream = st; a.unit_size = size; a.volume_db = db; a.max_distance = 140.0 if n in ["kereta", "sungai"] else 45.0; a.bus = "Hall" if n == "telepon" else "Efek"; add_child(a); a.global_position = where; a.play(); going[n] = a
func move(n: String, where: Vector3) -> void: if going.has(n): going[n].global_position = where
func at(n: String, where: Vector3, db := 0.0, pitch := 1.0, size := 3.0) -> void:
	var a := AudioStreamPlayer3D.new(); a.stream = stream(n); a.volume_db = db; a.pitch_scale = pitch; a.unit_size = size; a.max_distance = 40.0; a.bus = "Hall" if inside(where) > 0.3 else "Efek"; add_child(a); a.global_position = where; a.finished.connect(a.queue_free); a.play()
func flat(n: String, db := 0.0) -> void: var a := AudioStreamPlayer.new(); a.stream = stream(n); a.bus = "Efek"; a.volume_db = db; add_child(a); a.finished.connect(a.queue_free); a.play()
# Pull the room tone down before a reveal. Leave directional cues and user
# volume settings alone. Timing follows the game clock, including pauses.
var hush_left := 0.0
var hush_db := 0.0
func hush(seconds: float) -> void:
	hush_left = maxf(hush_left, seconds)

func tick(dt: float, cam: Camera3D) -> void:
	if frozen: return
	mix_title(dt)
	hush_left = maxf(0.0, hush_left - dt)
	var target := -12.0 if hush_left > 0.0 else (-6.0 if player.receiver else 0.0)
	hush_db = move_toward(hush_db, target, dt * (32.0 if target < hush_db else 8.0))
	var k := inside(cam.global_position); var g := {"rain_yard": lerpf(1.0, 0.10, k) * wetness, "rain_roof": lerpf(0.85, 0.05, k) * wetness, "rain_inside": lerpf(0.12, 1.0, k) * wetness, "room_air": 0.25 + 0.75 * k, "dread": dread * 0.9, "bow": smoothstep(0.55, 1.0, dread) * 0.5}
	if mix_menu > 0.0:
		g.rain_yard = lerpf(g.rain_yard,0.17,mix_menu)
		g.rain_roof = lerpf(g.rain_roof,0.15,mix_menu)
		g.rain_inside = lerpf(g.rain_inside,0.055,mix_menu)
		g.room_air = lerpf(g.room_air,0.15,mix_menu)
	for n in g: var a: AudioStreamPlayer = loops[n]; a.volume_db = move_toward(a.volume_db, linear_to_db(maxf(g[n], 0.0004)) + hush_db, dt * 26.0)
	if hum.is_empty(): return
	hum[2].volume_db = -20.0 + linear_to_db(maxf(station.door_level, 0.0004)); drop_in -= dt
	if drop_in < 0.0: drop_in = rng.randf_range(0.5, 2.6); at("drop_%d" % rng.randi_range(0, 5), Vector3(rng.randf_range(-1.0, 5.5), 0.1, rng.randf_range(-12.0, 9.0)), rng.randf_range(-26.0, -16.0), rng.randf_range(0.9, 1.12), 5.0)
