extends Node
## Does he ever get stuck?  -- macet jalur            the way over the fallen iron at the start, printed step by step
##                          -- macet sapu [part of]   from every free place he walks in eight directions with the real controls; then he must be able to walk away again
var game: Node3D; const DT := 1.0 / 30.0; var p; var s; var c
func _ready() -> void: go.call_deferred()
func put(at: Vector3, yaw := 0.0) -> void: p.global_position = at; p.yaw = yaw; p.rotation.y = yaw; p.spin = 0.0; p.walk = 0.0; p.wish = Vector2.ZERO; p.feet.fresh = true; game.cam.snap(at, yaw)
func go() -> void:
	var a := OS.get_cmdline_user_args(); await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false
	if game.part == 1: game.begin()
	else: game.arriving = {"carry": {}}; game.warm = 99; game.arrive()
	p = game.player; s = game.station; c = game.chapter; c.live = false; c.due.clear(); c.locked = false; game.cam.post = []; p.control = true; p.collision_mask = 5; p.sit = 0.0
	await get_tree().physics_frame
	if a[1] == "jalur":
		for x in [2.9, 2.6, 2.3, 2.0, 1.7, 1.4]:
			put(Vector3(x, 0, 4.4)); var line := ""; var slow := 0.0
			for i in 210:
				var was: Vector3 = p.global_position; p.wish = Vector2(0, 1); p.tick(DT); var v := was.distance_to(p.global_position) / DT; if i > 20 and v < 0.35: slow += DT
				if i % 15 == 0: line += " %.2f,%.2f(%.1f)" % [p.global_position.x, p.global_position.z, v]
			print("x %.1f  tersendat %.1f dtk %s" % [x, slow, line])
	elif a[1] == "sapu": await sweep(int(a[2]) if a.size() > 3 else 0, int(a[3]) if a.size() > 3 else 1)
	print("SELESAI"); get_tree().quit()
const BOX := {1: [-9.2, 8.4, -20.0, 15.0], 2: [-1.7, 1.7, -58.0, 0.4], 3: [-4.0, 8.4, -57.0, 6.8], 4: [-9.2, 8.4, -20.0, 15.0], 5: [-1.7, 1.7, -58.0, 0.4]}
func walkable(at: Vector3) -> bool: p.global_position = at; return not p.test_move(p.global_transform, Vector3.ZERO, null, 0.001)
func joined(from: Vector3, seen: Dictionary, start: Vector3, step: float) -> bool:      # a nook the coarse grid has missed: small steps lead out of it to a known place
	var keep: Vector3 = p.global_position; var been := {Vector2i.ZERO: true}; var todo := [Vector2i.ZERO]; var good := false; var h := 0.08
	while not todo.is_empty() and not good:
		var q: Vector2i = todo.pop_front(); var at := from + Vector3(q.x * h, 0, q.y * h); at.y = s.height(at)
		var cell := Vector2i(roundi((at.x - start.x) / step), roundi((at.z - start.z) / step)); var c0 := start + Vector3(cell.x * step, 0, cell.y * step); c0.y = at.y
		p.global_position = at; if seen.has(cell) and not p.test_move(p.global_transform, c0 - at, null, 0.001): good = true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m: Vector2i = q + d; if been.has(m) or absi(m.x) > 14 or absi(m.y) > 14: continue
			p.global_position = at; if p.test_move(p.global_transform, Vector3(d.x * h, 0, d.y * h), null, 0.001): continue
			been[m] = true; todo.append(m)
	p.global_position = keep; return good
func sweep(part: int, of: int) -> void:
	for n in s.doors: s.set_open(n, 1.0)
	await get_tree().physics_frame; await get_tree().physics_frame
	# only where he can really get to: spread out from where he starts
	var b: Array = BOX[game.part]; var step := 0.30; var start: Vector3 = {1: Vector3(0.6, 0, 6.0), 2: Vector3(0, 0, -2.6), 3: Vector3(2.35, 0, 1.6), 4: Vector3(0.6, 0, 6.0), 5: Vector3(0, 0, -2.6)}[game.part]; var seen := {}; var todo := [Vector2i.ZERO]; seen[Vector2i.ZERO] = true; var spots := []
	while not todo.is_empty():
		var q: Vector2i = todo.pop_back(); var at := start + Vector3(q.x * step, 0, q.y * step); at.y = s.height(at); spots.append(at)
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m: Vector2i = q + d
			if seen.has(m): continue
			var to := start + Vector3(m.x * step, 0, m.y * step); if to.x < b[0] or to.x > b[1] or to.z < b[2] or to.z > b[3]: continue
			to.y = s.height(to); if not walkable(to): continue
			p.global_position = at; if p.test_move(p.global_transform, to - at, null, 0.001): continue
			seen[m] = true; todo.append(m)
	var held := {}; var lost := {}; var n := 0; var out := 0
	for i in range(part, spots.size(), of):
		for k in 8:
			var at: Vector3 = spots[i]; var yaw := k * PI / 4; var go_ := Vector3(-sin(yaw), 0, -cos(yaw)); p.global_position = at; if not p.test_move(p.global_transform, go_ * 0.6, null, 0.001): continue      # nothing in this direction
			n += 1; p.feet.fresh = true; p.yaw = yaw; p.cam_yaw = yaw; p.path = yaw; p.walk = 1.0; p.pace = 1.0; p.free = 1.0; p.spin = 0.0; p.turning = false
			for j in 24: p.wish = Vector2(0, 1); p.tick(DT)
			var there: Vector3 = p.global_position; var deep: bool = p.test_move(p.global_transform, Vector3.ZERO, null, 0.001)
			if absf(there.y - s.height(there)) > 0.12 or not is_finite(there.x): out += 1
			var cell := Vector2i(roundi((there.x - start.x) / step), roundi((there.z - start.z) / step)); var known := false      # through a wall?
			for u in [-1, 0, 1]: for v in [-1, 0, 1]: known = known or seen.has(cell + Vector2i(u, v))
			if not known and not joined(there, seen, start, step): lost["%.1f,%.1f" % [there.x, there.z]] = [at, there]
			# back the way he came, with the stick alone
			for j in 45: p.wish = Vector2(0, -1); p.tick(DT)
			var best: float = p.global_position.distance_to(there)
			for m in ([] if best > 0.60 else range(1, 8)):      # a narrow place: is there any way at all?
				p.global_position = there; p.walk = 0.0; p.pace = 0.0; p.cam_yaw = yaw + m * PI / 4; for j in 40: p.wish = Vector2(0, 1); p.tick(DT)
				best = maxf(best, p.global_position.distance_to(there)); if best > 0.60: break
			if best < 0.40: held["%.1f,%.1f" % [there.x, there.z]] = [there, rad_to_deg(yaw), best, deep]
	var rim := spots.filter(func(q: Vector3) -> bool: return q.x < b[0] + 0.35 or q.x > b[1] - 0.35 or q.z < b[2] + 0.35 or q.z > b[3] - 0.35).size()
	print("%d tempat, %d kali menabrak, tidak bisa lepas: %d, melayang: %d, tembus dinding: %d, tepi dunia terbuka: %d" % [spots.size(), n, held.size(), out, lost.size(), rim])
	for k in lost.keys().slice(0, 6): print("  tembus dari %.2v ke %.2v" % lost[k])
	for k in held: print("  macet di %.2v arah %.0f, paling jauh cuma %.2f m%s" % [held[k][0], held[k][1], held[k][2], " (terjepit)" if held[k][3] else ""])
