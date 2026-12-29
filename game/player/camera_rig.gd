extends Camera3D
## Over-the-shoulder camera with the film's framing: height, distance and lens are the film's own.
const PIVOT := 1.47
const FREE := Vector3(0.54, 0.0, 2.72)       # right, up, back: the walk along the platform
const AIM := Vector3(0.68, 0.03, 1.94)       # closer once the flashlight is up
var yaw := 0.0
var pitch := -0.05
var aim_w := 0.0
var pivot := Vector3.ZERO
var room := 1.0                              # share of the distance that is free of walls
var side := 1.0
var clock := 0.0
var focus := 3.0
var aim_point := Vector3.ZERO
var ball := SphereShape3D.new(); var line := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ONE, 1)
var ground: Callable = Callable()
var post: Array = []                          # a fixed place to film from: eye, target, lens
var kick := 0.0
var last_player := Vector3.ZERO
var tracking := false
var rock := Vector3.ZERO                      # the floor moves: sideways lean, height, turn

func snap(at: Vector3, y: float) -> void: tracking = false; gone = FREE.z; pivot = at + Vector3.UP * PIVOT; yaw = y; pitch = -0.05; room = 1.0; side = 1.0; owed = 0.0; kick = 0.0; chosen = 1.0; choose_in = 0.0; aim_point = Vector3.ZERO
func turn(d: Vector2) -> void: yaw = wrapf(yaw - d.x, -PI, PI); pitch = clampf(pitch - d.y, -0.62, 0.55)
const LEAD := 1.36                            # always from behind, his face is never seen: this far the camera may be ahead of the hips
var gone := 3.0; var owed := 0.0                               # what a quick swipe asked for beyond that; paid as he comes round
func follow(d: Vector2, hips: float, busy := false) -> void:
	var lead := 1.05 if busy else lerpf(0.80, LEAD, smoothstep(0.6, 2.0, gone))      # the nearer the camera, the more of his cheek it would see
	turn(Vector2(0.0, d.y)); var ask := -d.x; if owed * ask < 0.0: owed = 0.0      # changed his mind
	var now := angle_difference(hips, yaw) + ask + owed; var to := clampf(now, -lead, lead); owed = clampf(now - to, -1.6, 1.6); yaw = wrapf(hips + to, -PI, PI)
func clear(from: Vector3, to: Vector3, r := 0.14) -> float:
	if ball.radius != r: ball.radius = r
	ask.shape = ball; ask.transform.origin = from; ask.motion = to - from; ask.collision_mask = 25; return space.cast_motion(ask)[0]
var ask := PhysicsShapeQueryParameters3D.new(); var space: PhysicsDirectSpaceState3D; var chosen := 0.0; var choose_in := 0.0
func inside_wall(p: Vector3, r := 0.08) -> bool:
	if ball.radius != r: ball.radius = r
	ask.shape = ball; ask.transform.origin = p; ask.motion = Vector3.ZERO; ask.collision_mask = 25; return not space.intersect_shape(ask, 1).is_empty()
func reach(p: Vector3, b: Basis, o: Vector3, f: float, r := 0.14) -> float:
	# how far back the camera can stand at this shoulder: straight back from the shoulder, or anywhere the head can still be seen from (through a doorway)
	var out := b.x * o.x * f + Vector3.UP * o.y
	var sh := p + out * clear(p, p + out, r)
	return reach_from(p, sh, out, b.z * o.z, r)

func reach_from(p: Vector3, sh: Vector3, out: Vector3, back: Vector3, r: float) -> float:
	var got := clear(sh, sh + back, r)
	if got < 0.97:
		for d in [1.0, 0.85, 0.7, 0.55, 0.4]:
			if d <= got: break
			if clear(p, p + out + back * d, r) > 0.999: return d
	return got
func peek(sh: Vector3, back: Vector3, got: float) -> float:      # a door that swings between them starts inside the ball and is not noticed by it: a plain line of sight is
	line.from = pivot; line.to = sh + back * got; var hit := space.intersect_ray(line)
	return got if hit.is_empty() else clampf(((hit.position as Vector3) - sh).dot(back.normalized()) / back.length() - 0.04, 0.08, got)
var aim_ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.ONE,9)

func film_frame() -> void:
	tracking = false
	owed = 0.0
	global_position = post[0]
	look_at(post[1] + Vector3(sin(clock * 0.7),sin(clock * 0.9 + 1.0),0.0) * 0.012)
	rotate_object_local(Vector3.BACK,rock.x)
	global_position.y += rock.y
	fov = post[2]

func tick(dt: float, who: Node3D, raised: bool, moving: float) -> void:
	clock += dt
	# Chapter cues run after the player's pose. Apply the lens once both are ready.
	if not post.is_empty(): return
	var want := who.global_position + Vector3.UP * PIVOT
	if not tracking or dt <= 0.0:
		# Film shots may have moved the actor through a doorway. Start the
		# next collision test at the new shoulder, even on a zero-time cut.
		pivot = want
		aim_w = float(raised)
		choose_in = 0.0
		dt = 0.0
	else:
		aim_w = lerpf(aim_w, float(raised), 1.0 - exp(-dt * 3.2))
		pivot = pivot.lerp(want, 1.0 - exp(-dt * 13.0))
	var drift := Vector2(sin(clock * 0.53) * 0.0022 + sin(clock * 1.31 + 1.0) * 0.0012, sin(clock * 0.61 + 2.0) * 0.0020 + sin(clock * 1.47) * 0.0011) + Vector2(sin(clock * 5.34) * 0.0009, cos(clock * 10.68) * 0.0008) * moving
	if kick > 0.0: drift += Vector2(sin(clock * 61.0), sin(clock * 47.0 + 1.0)) * kick; kick = maxf(kick - dt * 0.05, 0.0)
	# The lens can look up without orbiting down into the platform. Move
	# toward the shoulder as elevation rises, keeping the player in shot.
	var up := smoothstep(0.0,0.55,pitch)
	var facing := yaw + drift.x + rock.z * 0.35
	var lens := Basis.from_euler(Vector3(pitch + drift.y,facing,0.0))
	var b := Basis.from_euler(Vector3(pitch * (1.0 - 0.28*up) + drift.y,facing,0.0))
	var o := FREE.lerp(AIM,aim_w)
	o.z = lerpf(o.z,lerpf(1.46,1.28,aim_w),up)
	o.x += 0.08*up
	o.y += 0.065*up
	# choose the shoulder a moment ahead and with room to spare, so the camera is already lined up when a doorway comes
	var best := -1.0; var pick := chosen; var soon: Vector3 = (who.velocity * 0.35).limit_length(0.46); var going := soon.length_squared() > 0.0016; space = get_world_3d().direct_space_state; choose_in -= dt
	# Ignore impossible future shoulder positions across a wall.
	if going: soon *= clear(want,want + 2.0*soon,0.18)
	if choose_in <= 0.0 or dt <= 0.0: choose_in = 0.10; pick = 0.0
	for i in (5 if choose_in == 0.10 else 0):
		var f := 1.0 - i * 0.25; if best + 0.02 >= 0.60 + 0.40 * f: break      # this one could not win any more
		var out_f := b.x * o.x * f + Vector3.UP * o.y
		if f > 0.0 and (clear(pivot, pivot + out_f, 0.22) < 0.98 or (going and clear(pivot + soon, pivot + soon + out_f, 0.22) < 0.98)): continue      # a door post stands where the shoulder would be
		var got := reach(pivot, b, o, f, 0.24); if going: got = minf(got, reach(pivot + soon, b, o, f, 0.24))
		var score := got * (0.60 + 0.40 * f)
		if score > best + 0.02: best = score; pick = f
	chosen = pick; side = move_toward(side, lerpf(side, pick, 1.0 - exp(-dt * 7.0)), dt * 2.4) if dt > 0.0 else pick
	var out := b.x * o.x * side + Vector3.UP * o.y; var sh := pivot + out * clear(pivot, pivot + out)
	# The shoulder sweep above already found sh, including its wall margin.
	var now := peek(sh,b.z * o.z,reach_from(pivot,sh,out,b.z * o.z,0.14))
	var r := now
	if going:
		r = minf(r,reach(pivot + soon,b,o,side))
		if r > 0.0: r = minf(r,reach(pivot + soon * 2.0,b,o,side))
	var most := dt * (6.0 if room > now and inside_wall(sh + b.z * o.z * room, 0.26) else 4.2) / o.z
	var shut := false; if room > now and dt > 0.0: line.from = pivot; line.to = sh + b.z * o.z * room; shut = not space.intersect_ray(line).is_empty()      # a wall between him and the lens: come in quickly
	if dt <= 0.0: room = now
	elif shut: room = now
	elif r >= room: room += minf((r - room) * (1.0 - exp(-dt * 6.5)), most)
	else: room -= minf((room - r) * (1.0 - exp(-dt * 14.0)), most)
	if room > now and inside_wall(sh + b.z * o.z * room): room = now      # only a wall in the lens is worth a sudden move
	gone = o.z * room; var p := sh + b.z * o.z * room; p.y = maxf(p.y, 0.16 + (ground.call(p) if ground.is_valid() else 0.0))
	# Ease shoulder changes only while the old view still has a clear path.
	if tracking and dt > 0.0 and global_position.distance_squared_to(p) < 1.0:
		var previous := global_position - Vector3.UP * rock.y
		var carried := previous + who.global_position - last_player
		if lens.z.dot(global_basis.z) > 0.9999:
			var limited := carried.move_toward(p,5.4 * dt)
			# A previous shot can be behind a thin wall while neither end
			# overlaps it. Never ease back across a blocked line of sight.
			if not limited.is_equal_approx(p):
				line.from = pivot
				line.to = limited
				if space.intersect_ray(line).is_empty(): p = limited
	# Resolve from this frame's pivot, never from the last lens position.
	# A moving door can enclose the previous safe point. Restoring it here
	# would pin the view even after the player had turned the corner.
	line.from = pivot
	line.to = p
	var obstruction := space.intersect_ray(line)
	if not obstruction.is_empty() or inside_wall(p,0.10):
		var limit := clear(pivot,p,0.11)
		if not obstruction.is_empty():
			var hit_distance := pivot.distance_to(obstruction.position)
			limit = minf(limit, maxf(hit_distance-0.115,0.0)/maxf(0.001,pivot.distance_to(p)))
		p = pivot.lerp(p,limit)
		if inside_wall(p,0.08):
			p = want.lerp(p,clear(want,p,0.105))
			if inside_wall(p,0.08): p = want
		choose_in = 0.0
	gone = maxf(0.0,(p-sh).dot(b.z))
	tracking = true
	last_player = who.global_position
	global_transform = Transform3D(lens * Basis(Vector3.BACK, rock.x), p + Vector3.UP * rock.y); fov = lerpf(42.0, 40.0, aim_w)
	var fwd := -lens.z; var start := p + fwd * maxf(gone + 0.35, 0.6); aim_ray.from = start; aim_ray.to = start + fwd * 30.0; var hit := space.intersect_ray(aim_ray); aim_point = hit.position if hit else start + fwd * 30.0
	focus = lerpf(focus, lerpf(gone + 0.6, clampf(p.distance_to(aim_point), 2.5, 12.0), 0.35 + 0.65 * aim_w), 1.0 - exp(-dt * 4.0)); if attributes: var at: CameraAttributesPractical = attributes; at.dof_blur_far_distance = focus * 1.25 + 1.4; at.dof_blur_far_transition = focus * 3.4 + 2.0
