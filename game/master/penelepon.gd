extends "res://master/master.gd"
## The Caller. He wears the uniform of whoever ran away, and he comes to the light: to a flashlight he can see, else to the lamp that was lit last. In the dark he stands and listens.
## Nobody sees him walk either: while he is on the screen and lit, he only moves in the moments the current fails.
var beacons: Callable = Callable()      # -> [[name, where he stands under it, seconds since it was lit], ...]: lamps that burn
var aimed := ""                         # what draws him: "senter", "suara", a lamp, or nothing
var goal_at := Vector3.ZERO; var wink_in := 1.0; var hear := 0.0; var heard_at := Vector3.ZERO; var arrived := false; var shy := 0.0; signal blinked(seconds: float); signal reached(what: String)
var hiding := false   # only the later investigations allow holding still in the dark
var deaf := false                       # the story holds him where he is
func tick(dt: float, player: Node3D, cam: Camera3D = null) -> void:
	if hunting: hunt(dt, player, cam)
	if not visible: return
	beamed = in_beam(player); var near := global_position.distance_to(player.global_position); if beamed and near < 9.0: seen += dt
	if turn_t < 0.0 and (seen > 0.9 or near < 3.0): turn_t = 0.0; from = head.rotation.y; noticed.emit()
	if turn_t >= 0.0:      # he has no eyes, but he turns to where the light is
		turn_t += dt; var to := to_local(goal_at if aimed != "" else player.global_position); var want := clampf(atan2(-to.x, -to.z), -1.25, 1.25) if Vector2(to.x, to.z).length() > 0.5 else 0.0; head.rotation = Vector3(0.0, lerp_angle(head.rotation.y, want, 1.0 - exp(-dt * 3.0)), deg_to_rad(5.0) * smoothstep(0.0, 1.4, turn_t))
	stir(dt)
func sees_light(player: Node3D) -> bool:      # the lens itself, or the pool of light it throws near him
	if player.brightness() < 0.25: return false
	var me := global_position + Vector3.UP * 1.5; var lens: Vector3 = player.beam_from(); if me.distance_to(lens) < 26.0 and [Vector3.ZERO, Vector3(0.55, 0.3, 0), Vector3(-0.55, 0.3, 0)].any(func(o: Vector3) -> bool: return open_line(me + o, lens)): return true
	var hit: Vector3 = player.beam_hit; return me.distance_to(hit) < 9.0 and open_line(me, hit) and hit.distance_to(lens) < 12.0
func choose(dt: float, player: Node3D) -> void:
	hear = maxf(hear - dt, 0.0); var near := global_position.distance_to(player.global_position)
	if near < 2.6 and player.walk > (0.55 if near > 1.6 else 0.25) and open_line(global_position + Vector3.UP, player.global_position + Vector3.UP): hear = 1.2; heard_at = player.global_position      # he hears steps close by
	var was := aimed
	if sees_light(player): aimed = "senter"; goal_at = player.global_position
	elif hear > 0.0: aimed = "suara"; goal_at = heard_at
	else:
		aimed = ""; var best := 1e9
		if beacons.is_valid(): for b in beacons.call(): if b[2] < best: best = b[2]; aimed = b[0]; goal_at = b[1]
	if aimed != was: path_in = 0.0; arrived = false
func way_to(at: Vector3) -> void:
	var a := global_position; path = PackedVector3Array()
	if a.distance_to(at) > 5.0 or not open_line(a + Vector3.UP * 0.9, at + Vector3.UP * 0.9) or not open_line(a + Vector3.UP * 0.35, at + Vector3.UP * 0.35):
		var destination := nearest(at)
		path = way.get_point_path(nearest(a), destination, true)
		if path.is_empty() or not path[-1].is_equal_approx(way.get_point_position(destination)): return
		while path.size() > 1 and Vector2(path[0].x - a.x, path[0].z - a.z).length() + Vector2(path[1].x - a.x, path[1].z - a.z).length() < Vector2(path[0].x - path[1].x, path[0].z - path[1].z).length() * 1.10 + 0.1: path.remove_at(0)
	path.append(at)
func go(m: float, stop: float) -> void:
	while m > 0.0 and not path.is_empty():
		var to := Vector3(path[0].x - global_position.x, 0, path[0].z - global_position.z); var d := to.length(); var last := path.size() == 1
		if d < (stop + 0.02 if last else 0.05):
			if last: return
			path.remove_at(0); continue
		var s := minf(m, d - (stop if last else 0.0)); global_position += to / d * s; m -= s; walked += s; global_position.y = height.call(global_position) if height.is_valid() else 0.0
		if walked > 0.58: walked = 0.0; stepped.emit(global_position)
func hunt(dt: float, player: Node3D, cam: Camera3D) -> void:
	if away > 0.0:
		away -= dt; if away <= 0.0: visible = true; seen = 0.0; turn_t = -1.0; head.rotation = Vector3.ZERO; face(player.global_position)
		return
	if deaf: return
	if leap > 0.0:      # the light has just gone: now
		leap -= dt; if leap <= 0.0: go(1.25, 0.42 if aimed in ["senter", "suara"] else 0.05); face(path[0] if not path.is_empty() and path.size() > 1 else goal_at)
		return
	choose(dt, player); var near := global_position.distance_to(player.global_position); var level := absf(global_position.y - player.global_position.y) < 0.7
	if level and ((near < 1.05 and aimed == "senter") or (near < 0.44 and not hiding)) and in_reach(player.global_position):
		hunting = false
		caught.emit()
		return
	if aimed == "": return
	var stop := 0.42 if aimed in ["senter", "suara"] else 0.05; var left := Vector2(goal_at.x - global_position.x, goal_at.z - global_position.z).length()
	path_in -= dt; if path_in <= 0.0: path_in = 0.4; way_to(goal_at)
	if left < stop + 0.12 and (path.size() <= 1):
		if not arrived: arrived = true; reached.emit(aimed)
		return
	var shown := on_screen(cam) and (beamed or bright_here())
	if shown:      # only between two blinks of the light
		wink_in -= dt; if wink_in <= 0.0: wink_in = lerpf(0.60, 1.10, randf()) * lerpf(0.8, 2.2, smoothstep(2.0, 11.0, near)) / pace; blinked.emit(0.17); leap = 0.10
	else: go(pace * dt, stop); wink_in = maxf(wink_in, 0.35); if not path.is_empty(): face(path[0])
var leap := 0.0
var lit_here: Callable = Callable()
func bright_here() -> bool: return lit_here.is_valid() and lit_here.call(global_position)
