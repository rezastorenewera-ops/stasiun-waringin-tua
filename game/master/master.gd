extends Node3D
## The station master. Lit, he stands still; his head comes round to whoever holds the light. In the dark, or out of sight, he comes closer.
## Nobody ever sees him walk: while he is on the screen he only moves when no light falls on him, and then a stride at a time.
signal noticed
signal gone
signal stepped(where: Vector3)
signal caught
const Curves = preload("res://core/curves.gd")
@onready var head: Node3D = $Head
var seen := 0.0            # seconds he has spent in the beam
var turn_t := -1.0
var from := 0.0
# ---- the hunt
var hunting := false; var pace := 0.7; var held := 0.0; var away := 0.0; var owed := 0.0; var walked := 0.0; var beamed := false; var still := 0.0
var way := AStar3D.new(); var names := {}; var gates := {}; var height: Callable = Callable(); var safe: Callable = Callable(); var path := PackedVector3Array(); var path_in := 0.0
func in_beam(player: Node3D) -> bool:
	if player.brightness() < 0.3 or not visible: return false
	var eye: Vector3 = player.beam_from(); var dir: Vector3 = player.beam_dir()
	for up in [1.55, 1.2, 0.8, 0.4]:      # the cone, plus half his width: close up he fills it even when it points past him
		var to: Vector3 = global_position + Vector3.UP * up - eye; var along := to.dot(dir); if along < 0.05 or along > 14.0 or (to - dir * along).length() > along * 0.25 + 0.34: continue
		if open_line(eye, global_position + Vector3.UP * up): return true
	return false
var sight := PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.ONE,1)
func open_line(a: Vector3, b: Vector3) -> bool:
	sight.from = a
	sight.to = b
	return get_world_3d().direct_space_state.intersect_ray(sight).is_empty()

func in_reach(target: Vector3) -> bool:
	# A thin door can separate two people within arm's reach.
	return open_line(global_position + Vector3.UP,target + Vector3.UP) and open_line(global_position + Vector3.UP*0.45,target + Vector3.UP*0.45)
func on_screen(cam: Camera3D) -> bool:
	if not visible or cam == null: return false
	var wide := cam.global_basis.x * 0.42      # his shoulders count as well
	for up in [0.3, 1.0, 1.7]:
		var q: Vector3 = global_position + Vector3.UP * up; if (cam.is_position_in_frustum(q) or cam.is_position_in_frustum(q + wide) or cam.is_position_in_frustum(q - wide)) and (open_line(cam.global_position, q) or open_line(cam.global_position, q + wide * 0.6) or open_line(cam.global_position, q - wide * 0.6)): return true
	return false
func tick(dt: float, player: Node3D, cam: Camera3D = null) -> void:
	if hunting: hunt(dt, player, cam)
	if not visible: return
	beamed = in_beam(player); if beamed: seen += dt
	var near := global_position.distance_to(player.global_position)
	if turn_t < 0.0 and (seen > 1.3 or near < 5.0): turn_t = 0.0; from = head.rotation.y; noticed.emit()
	if turn_t >= 0.0:
		turn_t += dt; var to := to_local(player.global_position); var want := clampf(atan2(-to.x, -to.z), -1.25, 1.25); var k := Curves.smooth(turn_t / 1.4); head.rotation = Vector3(0.0, lerpf(from, want, k), deg_to_rad(2.0) * k)
	stir(dt)
var life := 0.0; var stirred := Vector2.ZERO
func stir(dt: float) -> void:      # he stands still, but not like a statue: weight that shifts, a head that is never quite at rest
	life += dt; var s := Vector2(0.0050 * sin(life * 0.61) + 0.0022 * sin(life * 1.73), 0.0045 * sin(life * 0.47 + 1.0) + 0.0030 * sin(life * 1.31)); rotation.x += s.x - stirred.x; rotation.z += s.y - stirred.y; stirred = s
	head.rotation.x = 0.020 * sin(life * 0.53) + 0.012 * sin(life * 1.9)
func leave() -> void: if visible: visible = false; gone.emit()
# ---- where he can walk: named places, joined where a person can pass; some joints need an open door
func chart(points: Dictionary, links: Array) -> void:
	way.clear(); names.clear(); gates.clear(); for n in points: names[n] = names.size(); way.add_point(names[n], points[n])
	for l in links:
		if l.size() > 2: gates[l[2]] = gates.get(l[2], []) + [[names[l[0]], names[l[1]]]]
		else: way.connect_points(names[l[0]], names[l[1]])
func unlock(door: String, on := true) -> void:
	for g in gates.get(door, []): if on: way.connect_points(g[0], g[1]) 
	if not on: for g in gates.get(door, []): if way.are_points_connected(g[0], g[1]): way.disconnect_points(g[0], g[1])
func spot(n: String) -> Vector3: return way.get_point_position(names[n])
func stand(at: Vector3, towards: Vector3) -> void: global_position = Vector3(at.x, height.call(at) if height.is_valid() else 0.0, at.z); face(towards); seen = 0.0; turn_t = -1.0; head.rotation = Vector3.ZERO
func face(p: Vector3) -> void: var d := p - global_position; if Vector2(d.x, d.z).length() > 0.05: rotation = Vector3(0, atan2(-d.x, -d.z), 0); stirred = Vector2.ZERO
func hunt_from(n: String, player: Node3D, speed := 0.7, wait := 0.0) -> void: hunting = true; pace = speed; away = wait; held = 0.0; owed = 0.0; path_in = 0.0; stand(spot(n), player.global_position); visible = wait <= 0.0
func call_off() -> void: distracted = 0.0; bait = null; still = 0.0; path.clear(); hunting = false; held = 0.0; leave()
func nearest(p: Vector3) -> int:      # the closest place he can get to in a straight line
	var best := -1; var bd := 1e9
	for i in way.get_point_ids():
		var q := way.get_point_position(i); var d := Vector2(q.x - p.x, q.z - p.z).length() + absf(q.y - p.y) * 2.0; if d < bd and (d < 0.6 or open_line(p + Vector3.UP * 0.9, q + Vector3.UP * 0.9)): bd = d; best = i
	return best if best >= 0 else way.get_closest_point(p)
func route(player: Node3D) -> void:
	var a := global_position; var b: Vector3 = player.global_position; path = PackedVector3Array()
	if a.distance_to(b) > 6.0 or absf(a.y - b.y) > 0.25 or not open_line(a + Vector3.UP * 0.9, b + Vector3.UP * 0.9) or not open_line(a + Vector3.UP * 0.35, b + Vector3.UP * 0.35):
		var i := nearest(a); var j := nearest(b); path = way.get_point_path(i, j, true)
		if path.is_empty() or not path[-1].is_equal_approx(way.get_point_position(j)): return
		if path.size() > 1 and Vector2(path[0].x - a.x, path[0].z - a.z).length() + Vector2(path[1].x - a.x, path[1].z - a.z).length() < Vector2(path[0].x - path[1].x, path[0].z - path[1].z).length() * 1.15: path.remove_at(0)      # already past the first one
	path.append(b)
func advance(m: float, player: Node3D, backwards := false) -> float:      # walk m metres along the way; what is left when something stops him
	while m > 0.0 and not path.is_empty():
		var to := Vector3(path[0].x - global_position.x, 0, path[0].z - global_position.z); var d := to.length(); var last := path.size() == 1
		if d < (0.75 if last else 0.05): 
			if last: return m
			path.remove_at(0); continue
		var s := minf(m, d - (0.70 if last else 0.0)); var next := global_position + to / d * s
		if not backwards and safe.is_valid() and safe.call(next) and not safe.call(global_position): return m      # he does not walk into the light of a lamp
		global_position = Vector3(next.x, height.call(next) if height.is_valid() else 0.0, next.z); m -= s; walked += s
		if walked > 0.62: walked = 0.0; stepped.emit(global_position)
	return m
var bait: Node3D
var distracted := 0.0
func hunt(dt: float, player: Node3D, cam: Camera3D) -> void:
	if away > 0.0:      # gone for a while; then he is somewhere behind
		away -= dt; if away <= 0.0: visible = true; seen = 0.0; turn_t = -1.0; head.rotation = Vector3.ZERO; face(player.global_position)
		return
	var near := global_position.distance_to(player.global_position); var hit := in_beam(player); var lamp: bool = safe.is_valid() and safe.call(player.global_position)
	if hit:
		held += dt; still = 0.35; owed = 0.0
		if held > 2.6: retreat(player)
		return
	held = maxf(held - dt * 0.5, 0.0); still = maxf(still - dt, 0.0); if still > 0.0: return
	if distracted > 0.0 and is_instance_valid(bait) and near > 1.05:
		distracted -= dt
		path_in -= dt
		if path_in <= 0.0:
			path_in = 0.4
			route(bait)
		advance(pace*dt,bait)
		face(bait.global_position)
		if distracted <= 0.0: path_in = 0.0
		return
	path_in -= dt; if path_in <= 0.0: path_in = 0.5; route(player)
	if lamp and near < 4.6: face(player.global_position); return      # he waits where the light ends
	owed = minf(owed + pace * dt, 1.2)
	if on_screen(cam):
		if owed >= 0.62: advance(owed, player); owed = 0.0; face(player.global_position)
	else: advance(owed, player); owed = 0.0; face(player.global_position)
	if near < 1.05 and not lamp and absf(global_position.y - player.global_position.y) < 0.6 and in_reach(player.global_position): hunting = false; caught.emit()
func retreat(player: Node3D) -> void:      # the light has held him long enough: it falters, and he is further off
	held = 0.0; player.fail([[0.0, 1.0], [0.04, 0.15], [0.09, 0.7], [0.12, 0.0], [0.34, 0.0], [0.37, 0.8], [0.42, 0.2], [0.50, 1.0]]); player.charge = maxf(player.charge - 0.035, 0.0)
	var far := global_position.distance_to(player.global_position); var best := -1; var score := 1e9; var ahead := Vector3(-sin(player.cam_yaw), 0, -cos(player.cam_yaw)); var here := nearest(player.global_position)
	for i in way.get_point_ids():      # the next steps come from behind, so the way ahead is free
		var q := way.get_point_position(i); var to := q - player.global_position; var d := to.length(); if d < maxf(far, 3.5) + 0.8 or d > 13.0 or (safe.is_valid() and safe.call(q)): continue
		var p := way.get_point_path(here, i); if p.is_empty(): continue
		var walk_ := 0.0; for k in p.size() - 1: walk_ += p[k].distance_to(p[k + 1])
		var s := absf(walk_ - 7.0) + (0.0 if to.normalized().dot(ahead) < -0.2 else 6.0) + (4.0 if to.normalized().dot(ahead) > 0.5 and open_line(player.global_position + Vector3.UP * 1.4, q + Vector3.UP * 1.4) else 0.0); if s < score: score = s; best = i
	visible = false; gone.emit(); if best >= 0: global_position = way.get_point_position(best); global_position.y = height.call(global_position) if height.is_valid() else 0.0
	away = 2.6; path_in = 0.0
