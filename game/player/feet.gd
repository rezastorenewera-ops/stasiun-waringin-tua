extends RefCounted
## Feet that stay where they were put down. The clips say where the feet would like to be; this decides when one may leave the ground, and bends the legs so that hip, knee and ankle still belong together.
## Walking: a boot is held from landing to push-off, and what it lags behind by is made up in the air. Standing: when the body has turned too far over its feet, they follow one after the other in small steps.
signal landed(foot: int, strength: float)
const HOLD := [0.555, 0.059]; const HOLD_LEN := 0.52      # share of the stride at which the ball of the left and right foot is down, and for how long
const FAR := 0.115; const WIDE := 0.50                    # standing: how far (m, rad) a foot may be from where it belongs before it is moved
class Foot:
	var hip := 0; var knee := 0; var ankle := 0; var ball := 0
	var at := Vector3.ZERO; var dir := 0.0                # the ball of the foot in the world, and where the toes point
	var held := false; var t := -1.0; var dur := 0.36; var from := Vector3.ZERO; var from_dir := 0.0; var to := NAN; var rise := 0.06; var high := 0.0
	var off := Vector3.ZERO; var twist := 0.0; var floor_y := 0.0
	var a_at := Vector3.ZERO; var a_dir := 0.0; var a_ankle := Vector3.ZERO      # what the clip wants
var L: Array[Foot] = []; var skel: Skeleton3D; var shift := Vector3.ZERO; var drop := 0.0; var fresh := true; var rest := 0.0;      # height of the ball of a standing foot
var settling := false
# turning on the spot: aim is how far round the hips still have to go (NAN: he stays as he stands)
const OPEN := 1.05; const CROSS := 0.45; const NEAR := 0.17; const TWIST := 0.45      # how far the inner foot opens and the outer one passes it, what is close enough, and how far a leg turns in before its heel follows
var aim := NAN; var hurry := 0.0; var gap := 0.0
func _init(s: Skeleton3D) -> void:
	skel = s
	for n in [".L", ".R"]: var f := Foot.new(); f.hip = s.find_bone("upperleg01" + n); f.knee = s.find_bone("lowerleg01" + n); f.ankle = s.find_bone("foot" + n); f.ball = s.find_bone("toe" + n); L.append(f)
func stepping() -> bool: return L[0].t >= 0.0 or L[1].t >= 0.0
static func heading(v: Vector3) -> float: return atan2(-v.x, -v.z)
func place(p: Transform3D) -> void:      # where the clip puts them right now
	for f in L:
		var ank := p * skel.get_bone_global_pose(f.ankle).origin; f.a_at = p * skel.get_bone_global_pose(f.ball).origin; f.a_ankle = ank; f.a_dir = heading(f.a_at - ank)

## body: the skeleton's place in the world. walking: the stride leads. ws: how much of it is in the legs, spin: how fast the body turns, ground: height of the floor under a point
func tick(dt: float, body: Transform3D, centre: Vector3, going: bool, ws: float, phase: float, backwards: bool, spin: float, ground: Callable) -> void:
	place(body); var stand := not going and ws < 0.6
	for f in L: if fresh or f.at.distance_to(f.a_at) > 0.75: f.at = f.a_at; f.dir = f.a_dir; f.held = true; f.t = -1.0; f.off = Vector3.ZERO; f.twist = 0.0; f.floor_y = 0.0
	fresh = false
	if dt <= 0.0: return
	if stand and not is_nan(aim): turning(dt, centre)
	elif stand: standing(dt, centre, spin)
	else:
		settling = true
		for i in 2:
			var f := L[i]; var down := fposmod(phase - HOLD[i], 1.0) < HOLD_LEN
			if f.t >= 0.0: f.t = -1.0; f.off = f.at - f.a_at; f.twist = angle_difference(f.a_dir, f.dir)      # off again before the last step was finished
			if down and not f.held: f.held = true; f.at = f.a_at + f.off; f.dir = f.a_dir + f.twist
			elif not down and f.held: f.held = false; f.off = f.at - f.a_at; f.twist = angle_difference(f.a_dir, f.dir)
			if f.held and (Vector2(f.at.x - f.a_at.x, f.at.z - f.a_at.z).length() > 0.24 or absf(angle_difference(f.a_dir, f.dir)) > 1.0): f.held = false; f.off = f.at - f.a_at; f.twist = angle_difference(f.a_dir, f.dir)      # pulled away: let go
			if not f.held: var k := exp(-dt * 9.0); f.off *= k; f.twist *= k; f.at = f.a_at + f.off; f.dir = f.a_dir + f.twist
			else: f.at.y = f.a_at.y
			f.at.y = maxf(f.at.y, centre.y + rest)
	for f in L:
		var want: float = ground.call(f.at) - centre.y if ground.is_valid() else 0.0; want = want if absf(want) < 0.26 else 0.0; f.floor_y = lerpf(f.floor_y, want, 1.0 - exp(-dt * 16.0))
	# the weight goes over the leg that carries
	var to := Vector3.ZERO
	for i in 2: if L[i].t >= 0.0: to = (body.basis.inverse() * (L[1 - i].at - L[i].at)).normalized() * 0.040 * sin(PI * clampf(L[i].t * 1.15, 0.0, 1.0)); to.y = 0.0
	shift = shift.lerp(to, 1.0 - exp(-dt * 9.0))
func ahead(i: int) -> float: return angle_difference(L[i].a_dir, L[i].dir)      # how far a foot has turned past the hips
func plan(i: int) -> float:      # where it goes next, seen from the hips: the inner foot opens wide, the outer one closes and passes it a little
	var from := ahead(1 - i); var way := aim - from; var most := lerpf(1.0, 1.2, hurry) * (OPEN if (i == 0) == (way > 0.0) else CROSS); return from + clampf(way, -most, most)
func turning(dt: float, centre: Vector3) -> void:
	settling = true
	for i in 2:
		var f := L[i]
		if f.t >= 0.0:
			f.t += dt / f.dur; if f.t < 0.8 or is_nan(f.to): f.to = f.a_dir + plan(i)
			var e := smoothstep(0.0, 1.0, clampf((f.t - 0.05) / 0.90, 0.0, 1.0)); var turn := angle_difference(f.a_dir, f.to); var goal := (f.a_at - centre).rotated(Vector3.UP, turn); var a := f.from - centre; var y := maxf(f.a_at.y, centre.y + rest)
			# round the body, not through the other leg
			var r := lerpf(Vector2(a.x, a.z).length(), Vector2(goal.x, goal.z).length(), e); var h := heading(a) + angle_difference(heading(a), heading(goal)) * e
			f.at = centre + Vector3(-sin(h) * r, 0.0, -cos(h) * r); f.at.y = y + f.high * (1.0 - e) + f.rise * pow(sin(PI * clampf(f.t, 0.0, 1.0)), 1.2); f.dir = f.from_dir + angle_difference(f.from_dir, f.to) * e
			if f.t >= 1.0: f.t = -1.0; f.held = true; f.at.y = y; gap = lerpf(0.07, 0.0, hurry); landed.emit(i, clampf(0.26 + absf(angle_difference(f.from_dir, f.to)) * 0.22, 0.0, 0.6))
		elif f.held:      # the leg he stands on: the heel comes round on the ball of the foot before the knee is twisted
			f.at.y = maxf(f.a_at.y, centre.y + rest); var over := ahead(i); if absf(over) > TWIST: f.dir += clampf(signf(over) * TWIST - over, -dt * 7.0, dt * 7.0)
	if stepping(): return
	gap -= dt; if gap > 0.0: return
	for f in L: if not f.held: lift(f, 0.0); f.dur = lerpf(0.36, 0.18, hurry); f.to = NAN; return
	var need := [absf(aim - ahead(0)), absf(aim - ahead(1))]; if maxf(need[0], need[1]) < NEAR: return
	var i := 0 if need[0] > need[1] else 1; if absf(need[0] - need[1]) < 0.30: i = 0 if aim > 0.0 else 1      # the inner foot opens the turn
	if absf(plan(i) - ahead(i)) < 0.10: i = 1 - i
	var f := L[i]; f.t = 0.0; f.to = NAN; f.held = false; f.from = f.at; f.from_dir = f.dir; f.high = maxf(f.at.y - f.a_at.y, 0.0); f.dur = lerpf(0.36, 0.18, hurry); f.rise = lerpf(0.060, 0.045, hurry) + 0.020 * clampf(absf(plan(i) - ahead(i)), 0.0, 1.2)
func standing(dt: float, centre: Vector3, spin: float) -> void:
	for i in 2:
		var f := L[i]
		if f.t >= 0.0:
			f.t += dt / f.dur; var left := (1.0 - minf(f.t, 1.0)) * f.dur; var ahead := clampf(spin * left * 0.75, -0.6, 0.6); var goal := centre + (f.a_at - centre).rotated(Vector3.UP, ahead); var goal_dir := f.a_dir + ahead      # where it will be needed once it lands
			var e := smoothstep(0.0, 1.0, clampf((f.t - 0.04) / 0.92, 0.0, 1.0)); f.at = f.from.lerp(goal, e); f.dir = f.from_dir + angle_difference(f.from_dir, goal_dir) * e; f.at.y = maxf(f.a_at.y, centre.y + rest) + f.high * (1.0 - e) + f.rise * pow(sin(PI * clampf(f.t, 0.0, 1.0)), 1.2)
			if f.t >= 1.0: f.t = -1.0; f.held = true; f.at = goal; f.at.y = maxf(f.a_at.y, centre.y + rest); f.dir = goal_dir; landed.emit(i, clampf(0.24 + f.from.distance_to(goal) * 0.9, 0.0, 0.6))
		elif not f.held and not stepping(): lift(f, spin)      # it was in the air when he stopped
		else: f.at.y = maxf(f.a_at.y, centre.y + rest)
	if stepping(): return
	var need := [0.0, 0.0]
	for i in 2: var f := L[i]; need[i] = maxf(Vector2(f.at.x - f.a_at.x, f.at.z - f.a_at.z).length() / FAR, absf(angle_difference(f.dir, f.a_dir)) / WIDE)
	var most := maxf(need[0], need[1]); if most < (0.30 if settling else 1.0): settling = false; return
	settling = true; var first := 0 if need[0] > need[1] else 1
	if absf(spin) > 0.6 and absf(need[0] - need[1]) < 0.6: first = 0 if spin > 0.0 else 1      # the foot on the inside of the turn opens it
	lift(L[first], spin)
func lift(f: Foot, spin: float) -> void: f.t = 0.0; f.held = false; f.from = f.at; f.from_dir = f.dir; f.high = maxf(f.at.y - f.a_at.y, 0.0); f.dur = lerpf(0.40, 0.29, clampf(absf(spin) / 4.5, 0.0, 1.0)); f.rise = clampf(0.035 + f.at.distance_to(f.a_at) * 0.14, 0.035, 0.085)

## bends the legs to it
func solve(p: Transform3D, weight: float) -> void:
	var inv := p.affine_inverse(); var up := (inv.basis * Vector3.UP).normalized()
	for f in L:
		var turn := angle_difference(f.a_dir, f.dir) * weight; var move := f.at - f.a_at; move.y += f.floor_y; move *= weight
		if absf(turn) < 0.0008 and move.length() < 0.0002: continue
		var pa := skel.get_bone_global_pose(f.hip).origin; var pb := skel.get_bone_global_pose(f.knee).origin; var ga := skel.get_bone_global_pose(f.ankle); var pc := ga.origin; var ball := skel.get_bone_global_pose(f.ball).origin; var q := Quaternion(up, turn); var tip := 0.0
		if f.t >= 0.0: tip = (-0.42 * sin(PI * clampf(f.t / 0.62, 0.0, 1.0)) + 0.14 * sin(PI * clampf((f.t - 0.55) / 0.45, 0.0, 1.0))) * clampf(f.rise / 0.07, 0.4, 1.0) * weight      # the heel leaves first, and lands first
		var toe := ball + inv.basis * move; var across := (q * (ball - pc)).cross(up).normalized(); var roll := Quaternion(across, tip) if tip != 0.0 else Quaternion.IDENTITY; var goal := toe + roll * (q * (pc - ball)); var foot_rot := roll * q * ga.basis.get_rotation_quaternion()
		var l1 := pa.distance_to(pb); var l2 := pb.distance_to(pc); var d := goal - pa; var len_ := clampf(d.length(), 0.35, l1 + l2 - 0.004); var bend := (pb - pa).cross(pc - pb); bend = bend.normalized() if bend.length() > 0.0004 else (inv.basis * p.basis.x).normalized()
		var now := (pa - pb).angle_to(pc - pb); var want := acos(clampf((l1 * l1 + l2 * l2 - len_ * len_) / (2.0 * l1 * l2), -1.0, 1.0)); bone(f.knee, Quaternion(bend, now - want))
		pc = skel.get_bone_global_pose(f.ankle).origin; bone(f.hip, Quaternion((pc - pa).normalized(), d.normalized())); bone(f.hip, Quaternion(d.normalized(), turn * 0.55 * signf(d.normalized().dot(up))))      # the knee points between hip and toes
		var par := skel.get_bone_global_pose(skel.get_bone_parent(f.ankle)).basis.get_rotation_quaternion(); skel.set_bone_pose_rotation(f.ankle, (par.inverse() * foot_rot).normalized())
func reach_down(p: Transform3D) -> float:      # how much lower the hips must sit for both feet to be reached
	var low := 0.0; var inv := p.affine_inverse()
	for f in L:
		var pa := skel.get_bone_global_pose(f.hip).origin; var pb := skel.get_bone_global_pose(f.knee).origin; var pc := skel.get_bone_global_pose(f.ankle).origin; var full := pa.distance_to(pb) + pb.distance_to(pc) - 0.006; var move := f.at - f.a_at; move.y += f.floor_y; var d := pc + inv.basis * move - pa; var flat := Vector2(d.x, d.z).length()
		if d.length() > full: low = maxf(low, -d.y - sqrt(maxf(full * full - flat * flat, 0.0)))
	return clampf(low, 0.0, 0.16)
func bone(b: int, q: Quaternion) -> void: var par := skel.get_bone_parent(b); var g := skel.get_bone_global_pose(par).basis.get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY; skel.set_bone_pose_rotation(b, (g.inverse() * q * g * skel.get_bone_pose_rotation(b)).normalized())
