extends Node
## What the three chapters share: marks for everything that has happened (a checkpoint is a copy of them), things within reach, scenes that run by the clock, being caught, notes, and the tape.
const Settings = preload("res://core/settings.gd"); const Curves = preload("res://core/curves.gd")
signal finished
var Words: GDScript = null                # everything that is written or said in this chapter
var part := 1; var game: Node3D; var player; var station; var master; var sound; var hud; var cam
var live := true
var f := {}                               # what has happened
var kept := {}                            # the last checkpoint
var clock := 0.0
var due: Array = []                       # what is about to happen: [when, what]
var things: Array[Dictionary] = []
var focus := {}
var locked := false                       # a scene is running: no hands, no steps
var reading := false
var goal := ""
var look_to := NAN                        # the camera is being turned
var tension := 0.0; var beat := 0.0; var falling := -1.0; var film := -1.0; var hold := ""; var told := {}
var spots := {}                           # where people can walk: name -> [x, z]
var carried := {}                         # what came along from the chapter before
# ---- what a chapter fills in
func links() -> Array: return []
func layout() -> void: pass               # the things in it
func rebuild() -> void: pass              # the world as the marks say it is
func follow_up(_wait := 3.0) -> void: pass      # who hunts him in this part of the night
func opening() -> void: pass
func events(_dt: float) -> void: pass
func replay(_dt: float) -> void: pass     # a film running
func after_restore() -> void: pass
func suspend() -> void: pass
func danger() -> Vector2: return Vector2.ZERO      # how heavy the air is without anybody hunting, and how near he is
func doors() -> Array: return []

func setup(g: Node3D) -> void:
	game = g; player = g.player; station = g.station; master = g.master; sound = g.sound; hud = g.hud; cam = g.cam; name = "Chapter"
	player.ground = station.height; cam.ground = station.height; master.height = station.height; master.safe = station.safe_at
	var p := {}; for n in spots: var q := Vector3(spots[n][0], 0, spots[n][1]); q.y = station.height(q); p[n] = q
	master.chart(p, links()); master.caught.connect(fall); player.shaken.connect(func() -> void: sound.at("kocok", player.beam_from(), -6.0))
	preload("res://core/props.gd").new().fit(station)
	layout(); fresh()
func thing(id: String, at: Vector3, words: Callable, act: Callable, r := 1.35) -> void: things.append({"id": id, "at": at, "words": words, "act": act, "r": r})
func find(id: String) -> Dictionary:
	for t in things: if t.id == id: return t
	return {}
func after(t: float, what: Callable) -> void: due.append([clock + t, what]); due.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
func has(k: String) -> bool: return bool(f.get(k, false))
func once(k: String) -> bool:
	if told.has(k): return false
	told[k] = true; return true

# ---- start, checkpoints. One night, one file: the chapter it was saved in comes with it
func fresh() -> void: f = {}; kept = {}; told = {}; due.clear(); aim(""); rebuild()
func begin() -> void: fresh(); pages(Told.BEFORE.get(part, []), opening)
# ---- a few plain sentences on black: who, where, why. A tap turns the page
const Archive = preload("res://core/warisan.gd")
const Told = preload("res://core/ingatan.gd")
var leaves: Array = []; var leaf_t := 0.0; var leaf_then := Callable()
func pages(list: Array, then: Callable) -> void:
	if list.is_empty() or (game.auto and not game.auto.get("reads")): then.call(); return
	leaves = list.duplicate(); leaf_then = then; locked = true; player.control = false; hud.fade = 1.0; hud.fade_to = 1.0; hud.story(leaves[0]); leaf_t = 0.0
func turn_leaf() -> void:
	if leaf_t < 0.6: return
	leaves.pop_front(); leaf_t = 0.0
	if not leaves.is_empty(): hud.story(leaves[0]); return
	hud.story(""); locked = false; player.control = true; var g := leaf_then; leaf_then = Callable(); g.call()
func journal() -> String:      # "Catatan" in the pause menu
	return "\n\n".join(Told.known(part,f))
static func file(testing := false) -> String: return "user://simpan_uji.cfg" if testing else "user://simpan.cfg"
# Validate the complete checkpoint before choosing a scene or changing the player.
# The bad ending uses the last visit to the switch and never writes a new save.
static func checkpoint(path: String) -> Dictionary:
	var c := ConfigFile.new()
	if not FileAccess.file_exists(path) or c.load(path) != OK: return {}
	var n: Variant = c.get_value("main", "bab", 1)
	if typeof(n) != TYPE_INT or n < 1 or n == 5 or n > 12: return {}
	var section := "bab%d" % n
	# A temporary file may have been cut off just after an optional
	# field. Current writers always finish the record with drain.
	if path.ends_with(".tmp") and not c.has_section_key(section,"drain"): return {}
	var data := {}
	for key in ["f", "at", "yaw", "charge", "goal", "where", "torch"]:
		if not c.has_section_key(section,key): return {}
		data[key] = c.get_value(section,key)
	if not data.f is Dictionary or not data.at is Vector3 or not data.at.is_finite(): return {}
	if absf(data.at.x) > 128 or absf(data.at.z) > 256 or absf(data.at.y) > 32: return {}
	if data.f.has("jatuh") and (not data.f.jatuh is int or data.f.jatuh < 0): return {}
	if not data.goal is String or not data.where is String or not data.torch is bool: return {}
	for key in ["yaw","charge"]:
		if typeof(data[key]) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(data[key]): return {}
	if data.f.has("letters"):
		var letters: Variant = data.f.letters
		if not letters is Dictionary: return {}
		for id in letters:
			if not id is String or not id in ["6","7","8","9","10","11","12"] or not is_same(letters[id],true): return {}
			if n != 4 and int(id) > n: return {}
	if n == 4 and data.f.has("ending"):
		if not data.f.ending is int or data.f.ending < 0 or data.f.ending > 3: return {}
	if n >= 6:
		var flags: Dictionary = data.f
		if typeof(flags.get("step")) != TYPE_INT or flags.step < 0 or flags.step >= 5: return {}
		if flags.has("reel") and (flags.step != 3 or typeof(flags.reel) != TYPE_INT or flags.reel < 0 or flags.reel > 2): return {}
		if not flags.get("proof") is Dictionary or not flags.get("found") is Dictionary or not flags.get("history") is Array: return {}
		for id in flags.proof:
			if not id in ["7","9","11"] or not flags.proof[id] is bool or int(id) > n: return {}
		var entry: Array = Archive.FILES[n][flags.step]
		for id in flags.found:
			if not id is String or not is_same(flags.found[id],true): return {}
			if id != entry[3][0][0] and id != entry[3][1][0]: return {}
		if flags.has("departing"):
			if not is_same(flags.departing,true) or flags.step != Archive.FILES[n].size()-1: return {}
			if n in Archive.EVIDENCE and not flags.proof.has(str(n)): return {}
			if n == 12:
				var ending: Variant = flags.get("ending")
				if not ending is int or ending < 1 or ending > Archive.choices(n,flags.proof).size(): return {}
		for line in flags.history:
			if not line is String: return {}
	if data.charge < 0.0 or data.charge > 1.0: return {}
	data.elapsed = c.get_value(section,"elapsed",0.0)
	if typeof(data.elapsed) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(data.elapsed) or data.elapsed < 0.0: return {}
	data.drain = c.get_value(section,"drain",n > 1 or data.f.has("sekring"))
	if not data.drain is bool: return {}
	return {"part":n, "data":data}

static func latest(testing: bool) -> Dictionary:
	var path := file(testing)
	var primary := checkpoint(path)
	if not primary.is_empty(): return primary
	# A crash after rotating the old save may leave the next one fully
	# written but not installed. Rescue it before the next write reuses .tmp.
	var pending := checkpoint(path + ".tmp")
	if not pending.is_empty():
		var dir := DirAccess.open(path.get_base_dir())
		if dir != null: dir.rename(path + ".tmp",path)
		return pending
	return checkpoint(path + ".bak")

static func saved(testing := false) -> int:
	return latest(testing).get("part",0)

func place() -> String: return file(Settings.testing())

func write_checkpoint(path: String) -> bool:
	var c := ConfigFile.new()
	c.set_value("main","bab",part)
	for k in kept: c.set_value("bab%d" % part,k,kept[k])
	var tmp := path + ".tmp"
	if c.save(tmp) != OK or checkpoint(tmp).is_empty(): return false
	# Keep the previous complete save, even if the game is closed between renames.
	var dir := DirAccess.open(path.get_base_dir())
	if dir == null: return false
	if not checkpoint(path).is_empty():
		if dir.rename(path,path + ".bak") != OK: return false
	return dir.rename(tmp,path) == OK

func keep(where: String, quiet := false) -> void:
	kept = {"elapsed":game.elapsed, "f": f.duplicate(true), "at": player.global_position, "yaw": player.yaw, "charge": maxf(player.charge, 0.45), "goal": goal, "where": where, "torch": player.torch_up, "drain": player.draining}
	if not write_checkpoint(place()):
		hud.say("Gagal menyimpan. Periksa ruang penyimpanan.", 6.0)
	elif not quiet: hud.saved()

func resume() -> bool:
	var record := latest(Settings.testing())
	if record.get("part",0) != part: return false
	kept = record.data
	game.elapsed = maxf(game.elapsed,kept.elapsed)
	restore()
	return true

func forget() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = place() + suffix
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
func restore() -> void:
	focus = {}
	hud.offer("")
	hud.line_t = 0.0
	hud.hint_t = 0.0
	beat = 0.0
	tension = 0.0
	player.scared = 0.0
	sound.dread = 0.0
	due.clear(); f = (kept.f as Dictionary).duplicate(true); told = {}; locked = false; look_to = NAN; hold = ""; falling = -1.0; master.call_off(); rebuild(); aim(kept.goal, false); player.reach(Vector3.ZERO, false); player.face_to = NAN; player.sit = 0.0; player.head_turn = player.head_turn * 0.0; player.spine_turn = player.spine_turn * 0.0; cam.post = []
	player.global_position = kept.at; player.yaw = kept.yaw; player.rotation.y = kept.yaw; player.charge = kept.charge; player.spare_light = 0.0; player.cell = 1.0; player.cell_curve = []; player.reset_motion(); player.draining = kept.get("drain", part > 1 or kept.f.has("sekring")); player.control = true; player.shake_t = -1.0; player.torch_soon = 0.0; reading = false; leaves.clear()
	if kept.torch: player.torch_up = true; player.arm = 1.0; player.settle = 1.0; player.raise_t = -1.0; player.lit = true; player.power = 1.0
	else: player.torch_up = false; player.arm = 0.0; player.raise_t = -1.0; player.lit = false; player.power = 0.0
	cam.snap(player.global_position, kept.yaw); cam.aim_w = 1.0 if player.torch_up else 0.0; follow_up(5.0); after_restore()
func next_chapter(n: int, carry := {}) -> void: game.go(n, carry)
func aim(s: String, _show := true) -> void: goal = s
func hunt(from: Array, pace: float, wait := 3.0) -> void:      # the first of these places that is far enough and out of sight
	var best: String = from[0]; var far := -1.0
	for n in from:
		var q: Vector3 = master.spot(n) + Vector3.UP * 1.4; var d: float = q.distance_to(player.global_position); if master.open_line(cam.global_position, q) and cam.is_position_in_frustum(q): continue
		if d > 5.5: best = n; break
		if d > far: far = d; best = n
	master.hunt_from(best, player, pace, wait)

# ---- once per frame
func tick(dt: float) -> void:
	if not leaves.is_empty():
		leaf_t += dt; if leaf_t > 2.6 + leaves[0].length() * 0.062: turn_leaf()
		return
	clock += dt; while not due.is_empty() and due[0][0] <= clock: var d: Array = due.pop_front(); d[1].call()
	if film >= 0.0: replay(dt); return
	if falling >= 0.0: grip(dt); return
	if not is_nan(look_to): cam.yaw = lerp_angle(cam.yaw, look_to, 1.0 - exp(-dt * 2.2)); cam.pitch = lerpf(cam.pitch, 0.02, 1.0 - exp(-dt * 2.0))
	holding()
	if live: events(dt)
	seek(); suspense(dt)
func holding() -> void:      # something in his left hand
	match hold:
		"gagang": phone_shot()
		"peluit": player.reach(player.bone_at("head") + Basis(Vector3.UP, player.yaw) * Vector3(-0.02, -0.03, -0.20), true, 3.0)
		"papan": var up: Vector3 = player.bone_at("upperarm01.L") + Basis(Vector3.UP, player.yaw) * Vector3(-0.06, 0.62, -0.16 + 0.03 * sin(clock * 1.3)); player.reach(up, true, 1.6); station.prop("papan_tangan").global_transform = Transform3D(Basis(Vector3.UP, player.yaw), player.bone_at("wrist.L") + Vector3.UP * (0.07 + 0.22 * player.hand_w))
var phone_start := 0.0
var phone_step := Vector3.ZERO
var phone_travel := 0.0
func answer_phone() -> void:
	phone_start = clock
	hold = "gagang"
	locked = true
	player.control = false
	var at: Vector3 = station.prop("gagang").global_position
	var delta: Vector3 = at - player.global_position
	player.face_to = clamp_yaw(atan2(-delta.x, -delta.z))
	# Align the left shoulder with the cradle. Feet follow the hips and the
	# same collision sweep as walking stops the step at the edge of a table.
	var stance := Basis(Vector3.UP,player.face_to) * Vector3(0.16,0.0,0.50)
	phone_step = (Vector3(delta.x,0.0,delta.z) + stance).limit_length(0.72)
	phone_travel = 0.0
	player.at_phone = true
	player.reach(at, true, 2.2)
	hud.offer("")
	hud.hint_t = 0.0

func lift_phone() -> void:
	player.take_phone(station.prop("gagang"), part in [1,12])

func lower_phone() -> void:
	player.raising = false

func approach_phone(dt: float) -> void:
	# Move before foot planting and arm IK. Moving the root after the pose
	# would also move the gripping hand relative to the stationary cradle.
	var travel := smoothstep(0.0,0.56,clock + dt - phone_start)
	if travel > phone_travel:
		player.slide(phone_step * (travel - phone_travel))
		phone_travel = travel

func phone_shot() -> void:
	# Keep the lens on the same side of the actor throughout the call.
	var low := 1.0 - smoothstep(0.05,0.98,player.lift)
	var basis := Basis(Vector3.UP, player.yaw)
	var pivot: Vector3 = player.bone_at("head") + basis * Vector3(-0.11,-0.04,0.0)
	var offset := basis * Vector3(-0.94 - 0.17 * low,0.06 + 0.14 * low,0.71 + 0.13 * low)
	var available: float = cam.clear(pivot, pivot + offset, 0.12)
	if available < 0.49:
		offset = basis * Vector3(-0.48,0.07 + 0.14 * low,0.83)
		available = cam.clear(pivot,pivot + offset,0.12)
	if available < 0.49:
		cam.post = []
		return
	# Keep the push-in within the free distance on this side of the desk.
	var push := smoothstep(0.65,5.3,clock - phone_start)
	var eye := pivot + offset * minf(available, 0.94 - 0.035 * push)
	var target := pivot + basis * Vector3(0.0,-0.06,-0.16)
	var desk: Vector3 = player.cradle.origin if player.receiver else station.prop("gagang").global_position
	target = target.lerp(desk,0.65 * low)
	cam.post = [eye,target,45.0 + 5.0 * low]

func hang_up() -> void:
	cam.post = []
	hold = ""
	player.release_phone()
	sound.at("dudukan", station.prop("gagang").global_position, -6.0)
	f.telepon = true
	free_hands()

func seek() -> void:      # what is within reach, straight ahead
	var previous: String = focus.get("id","")
	focus = {}; if locked or reading or not player.control or game.state != game.PLAY: hud.offer(""); return
	var p: Vector3 = player.global_position; var best := 9.0; var ahead := Basis(Vector3.UP, cam.yaw) * Vector3.FORWARD
	for t in things:
		var margin := 0.10 if t.id == previous else 0.0
		var d := Vector3(t.at.x - p.x, 0, t.at.z - p.z)
		if d.length_squared() > (t.r + margin) * (t.r + margin) or absf(t.at.y - p.y - 1.0) > 1.3: continue
		var l := d.length()
		var side := 0.0 if l < 0.45 else ahead.angle_to(d); if side > 1.25 + margin: continue
		var w: String = t.words.call(); if w == "": continue
		if t.r > 1.0:
			var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.35, t.at, 1)) as Dictionary; if hit and (hit.position as Vector3).distance_to(t.at) > (0.95 if t.id == "baterai_4" else 0.5): continue      # that one lies on a seat, behind its back rest
		var s := l + side * 0.8 + (3.0 if l > t.r or side > 1.25 else 0.0); if s < best: best = s; focus = t; focus.word = w
	hud.offer(focus.word if not focus.is_empty() else "")
func use() -> void:
	if not leaves.is_empty(): turn_leaf(); return
	if reading: close(); return
	if focus.is_empty() or locked: return
	var t := focus; focus = {}; hud.offer(""); t.act.call()
func work(at: Vector3, seconds: float, what: Callable) -> void:      # turn to it, put a hand on it; what happens happens under the hand
	locked = true; player.control = false; var d: Vector3 = at - player.global_position; if Vector2(d.x, d.z).length() > 0.2: player.face_to = clamp_yaw(atan2(-d.x, -d.z))
	player.reach(at, true, 3.6); after(seconds * 0.55, what); after(seconds, free_hands)
func clamp_yaw(y: float) -> float: return cam.yaw + clampf(angle_difference(cam.yaw, y), -1.0, 1.0)
func free_hands() -> void: locked = false; player.control = true; player.reach(Vector3.ZERO, false, 3.0); player.face_to = NAN
func suspense(dt: float) -> void:      # the closer he is, the heavier the air; his heart, then his breath
	var want := 0.0; var near := 99.0
	if master.visible and master.hunting: near = master.global_position.distance_to(player.global_position); want = 0.30 + 0.70 * smoothstep(7.5, 1.6, near)
	else: var d := danger(); want = d.x; near = d.y if d.y > 0.0 else 99.0
	tension = move_toward(tension, want, dt * (0.30 if want > tension else 0.8)); sound.dread = tension; beat -= dt
	if tension > 0.62 and beat <= 0.0 and master.hunting: beat = lerpf(1.15, 0.62, smoothstep(0.62, 1.0, tension)); sound.flat("detak", lerpf(-20.0, -5.0, smoothstep(0.62, 1.0, tension))); if near < 2.6 and randf() < 0.35: sound.at("dia_napas", master.global_position + Vector3.UP * 1.5, -9.0)
	player.scared = smoothstep(0.7, 1.0, tension)

# ---- hands
func door_word(d: String) -> String: return "" if has(d) else "Buka pintu"
func refuse(at: Vector3, s: String) -> void: work(at, 0.9, func() -> void: sound.at("terkunci", at, -5.0); hud.tell(s, 4.0))
func open_door(d: String) -> void:
	var at: Vector3 = find(d).at; work(at, 0.9, func() -> void: f[d] = true; station.open(d, 1.9); master.unlock(d); sound.at("pintu_%d" % (absi(d.hash()) % 3), at, -5.0, randf_range(0.92, 1.05)); opened(d))
func opened(_d: String) -> void: pass
func battery(i: int) -> void: var n := "baterai_%d" % i; work(station.prop(n).position + Vector3.UP * 0.03, 0.9, func() -> void: f[n] = true; station.prop(n).visible = false; player.charge = minf(player.charge + 0.55, 1.0); player.spare_light = 0.0; sound.at("baterai", player.global_position + Vector3.UP, -6.0); hud.unsay("kocok"); hud.tell("Dapat baterai. Senternya jadi %d persen." % roundi(player.charge * 100.0), 3.0))

# ---- caught: a hand on the shoulder, dark, back to the last lamp
func fall() -> void:
	if falling >= 0.0 or not live or film >= 0.0: return
	if player.at_phone: cam.post = []
	player.flinch()
	sound.hush(0.95)
	player.release_phone(); falling = 0.0; due.clear(); locked = true; player.control = false; hold = ""; player.reach(Vector3.ZERO, false); hud.offer(""); player.sit = 0.0; player.fail([[0.0, 1.0], [0.05, 0.1], [0.10, 0.7], [0.14, 0.0], [6.0, 0.0]]); sound.flat("dia_tangkap", 0.0); Settings.hum(420, 0.9)
	var b := Basis(Vector3.UP, player.yaw); master.visible = true; master.global_position = player.global_position + b * Vector3(-0.34, 0.0, 0.52); master.face(player.global_position + b * Vector3(0, 0, -3.0)); f.jatuh = int(f.get("jatuh", 0)) + 1
func grip(dt: float) -> void:
	var was := falling; falling += dt; cam.kick = 0.006 * exp(-falling * 3.0)
	if was < 0.75 and falling >= 0.75: hud.veil(1.0, 0.35)
	if was < 1.7 and falling >= 1.7: hud.card(Words.CAUGHT[(int(f.jatuh) - 1) % Words.CAUGHT.size()], 2.8, true)
	if was < 4.8 and falling >= 4.8: var n: int = f.jatuh; kept.f.jatuh = n; restore(); hud.veil(0.0, 1.8); sound.flat("breath_2", -8.0); if n == 1: after(2.6, func() -> void: hud.tell(Words.FIRST, 5.0))

# ---- notes
func read(id: String) -> void:
	reading = true; focus = {}; hud.offer(""); sound.flat("kertas", -8.0); hud.note(Words.NOTES[id][0], Words.NOTES[id][1]); player.control = false
	read_now(id)
func read_now(_id: String) -> void: pass
func close() -> void:
	reading = false; player.control = true; sound.flat("kertas", -14.0); hud.close_note()
