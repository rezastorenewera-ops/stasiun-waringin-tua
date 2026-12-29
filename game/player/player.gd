extends CharacterBody3D
## The explorer. Walks with the strides cut from the film, and keeps the flashlight on whatever the camera looks at.
## game.gd calls look() and tick() once per drawn frame, so body, light and camera never disagree.
signal stepped(foot: int, strength: float)      # 0 left, 1 right
signal switched(on: bool)
signal flickered(amount: float)
signal shaken
@export var folds := {}                 # clip -> (first row, rows) in the cloth fold tables
@export var walk_speed := 0.9963        # metres per second the walk clip was performed at
const Curves = preload("res://core/curves.gd")
const STRIKE := [[0.497, 0], [0.001, 1]]      # share of the stride at which each boot lands
const START_PHASE := 0.56               # left boot in front, right about to lift: the way the explorer stands
const PRESS := 1.43                     # seconds into the raise clip at which the thumb closes the switch
const RAISE_RATE := 1.2
@onready var skel: Skeleton3D = $Explorer/Skeleton3D
@onready var torch: SpotLight3D = $Explorer/Skeleton3D/TorchMount/TorchLight
@onready var spill: OmniLight3D = $Explorer/Skeleton3D/TorchMount/LensSpill
@onready var haze: MeshInstance3D = $Explorer/Skeleton3D/TorchMount/BeamHaze
@onready var clips: AnimationPlayer = $AnimationPlayer
var control := true
var wish := Vector2.ZERO                # x right, y forward, as the camera sees it
var brisk := false
var cam_yaw := 0.0
var cam_pitch := 0.0
var aim_at := Vector3(0, 1.4, -8)       # what the camera rests on
var yaw := 0.0
var walk := 0.0                         # how much of the walk is in the legs
var phase := START_PHASE
var backwards := false
var turning := false                    # the feet are stepping round
var arm := 0.0                          # how far the flashlight arm is up
var torch_up := false                   # wanted
var raise_t := -1.0                     # running through the raise clip, else -1
var settle := 0.0                       # raise clip -> aiming pose
var lit := false                        # switch closed
var cell := 1.0                         # what the battery gives
var cell_curve: Array = []; var cell_t := 0.0
var power := 0.0                        # light actually leaving the lens
var beam_hit := Vector3.ZERO
var iris := 1.0                          # eyes narrowing when the beam falls on something close
var clock := 0.0
# ---- the battery: 1 is a full one
const LASTS := 240.0                    # seconds of light in a full battery
var charge := 1.0; var draining := false; var spare_light := 0.0      # what shaking still gets out of an empty one, in seconds
var shake_t := -1.0; const SHAKE := 1.15
# ---- the free hand: where it reaches, and how far along it is
var ground: Callable = Callable()       # height of the floor under a point
var hand_at := Vector3.ZERO; var hand_w := 0.0; var hand_to := 0.0; var hand_rate := 4.0; var hand_up := Vector3.ZERO
var scared := 0.0                       # 0..1: the light trembles
var stroll := false                     # walks by itself, for a filmed moment
var bow := 0.0                           # his head sinks
var sit := 0.0                           # 1: seated, the bench under him
var face_to := NAN                      # turned towards something he is working at
var spine_turn := Vector2.ZERO; var arm_fix := Quaternion.IDENTITY; var head_turn := Vector2.ZERO
var aim_soft := Vector3(0, 1.4, -8)
var c_idle: Animation; var c_walk: Animation; var c_aim: Animation; var c_raise: Animation
var nb := 0; var kind := PackedInt32Array(); var b_torch := 0; var b_arm: Array[int] = []; var b_spine: Array[int] = []; var b_neck: Array[int] = []; var b_foot: Array[int] = []
var cloth: Array[MeshInstance3D] = []; var energy := 105.0; var cookie: Texture2D

# The exported rig bakes a translation key on every bone, including
# fixed joints. tests/rig.gd checks all four clips against this list.
const TRANSLATED := ["foot.L","foot.R","head","lowerarm02.L","lowerarm02.R",
	"lowerleg01.L","lowerleg01.R","lowerleg02.L","lowerleg02.R","root",
	"wrist.L","wrist.R","toe.L","toe.R","pack","flashlight","switch"]
var moving_joints := PackedInt32Array()
func _ready() -> void:
	c_idle = clips.get_animation("idle"); c_walk = clips.get_animation("walk"); c_aim = clips.get_animation("aim"); c_raise = clips.get_animation("raise"); clips.active = false
	nb = skel.get_bone_count(); kind.resize(nb); b_torch = skel.find_bone("flashlight"); energy = torch.light_energy
	for i in nb:      # 0 legs, 1 spine, 2 neck and head, 3 flashlight arm, 4 free arm
		var n := skel.get_bone_name(i); var arm_bone := n.begins_with("clavicle") or n.begins_with("shoulder") or n.begins_with("upperarm") or n.begins_with("lowerarm") or n.begins_with("wrist") or n.begins_with("finger") or n.begins_with("metacarpal")
		if n in TRANSLATED: moving_joints.append(i)
		else: skel.set_bone_pose_position(i,c_idle.position_track_interpolate(2*i+1,0.0))
		kind[i] = 3 if n in ["flashlight", "switch"] or (arm_bone and n.ends_with(".R")) else 4 if arm_bone else 1 if n.begins_with("spine") or n == "pack" else 2 if n.begins_with("neck") or n == "head" else 0
	for n in ["spine05", "spine04", "spine03", "spine02", "spine01"]: b_spine.append(skel.find_bone(n))
	for n in ["neck01", "neck02", "neck03", "head"]: b_neck.append(skel.find_bone(n))
	for n in ["clavicle.R", "shoulder01.R", "upperarm01.R"]: b_arm.append(skel.find_bone(n))
	for n in ["foot.L", "foot.R", "toe.L", "toe.R"]: b_foot.append(skel.find_bone(n))
	for m in skel.get_children():
		if m is MeshInstance3D and m.mesh.surface_get_material(0) is ShaderMaterial and (m.mesh.surface_get_material(0) as ShaderMaterial).shader.resource_path.get_file() in ["chr_cloth.gdshader", "chr_strap.gdshader", "chr_shadow.gdshader"]: cloth.append(m)
	axis_lock_linear_y = true; stand_y = skel.position.y; yaw = rotation.y; cam_yaw = yaw; light_up(0.0); feet = Feet.new(skel); feet.landed.connect(func(i: int, k: float) -> void: stepped.emit(i, k)); pose(); feet.rest = minf(feet.L[0].a_at.y, feet.L[1].a_at.y) - global_position.y
const Feet = preload("res://player/feet.gd"); var feet: Feet = null; var spin := 0.0; var lean := 0.0      # boots that stay put; how fast the body turns, and how far it leans into it

# ---- the flashlight
var torch_soon := 0.0                    # asked for while the arm was still on its way down: it comes up as soon as it can
func toggle_torch() -> void:
	if raise_t >= 0.0: return
	torch_soon = 0.0
	if torch_up:
		torch_up = false
		if lit: lit = false; switched.emit(false)
	elif arm < 0.25: torch_up = true; raise_t = 0.0; settle = 0.0
	else: torch_soon = 1.0
func fail(curve: Array) -> void: cell_curve = curve; cell_t = curve[0][0]
func battery(dt: float) -> void:
	if shake_t >= 0.0:
		shake_t += dt
		if shake_t >= SHAKE: shake_t = -1.0; spare_light = maxf(spare_light, 7.0) if charge < 0.02 else 0.0; charge = minf(charge + (0.03 if charge < 0.15 else 0.0), 1.0) if charge >= 0.02 else charge
	if not draining or not cell_curve.is_empty(): return
	if lit: charge = maxf(charge - dt / LASTS * (0.0 if spare_light > 0.0 else 1.0), 0.0); spare_light = maxf(spare_light - dt, 0.0)
	var was := cell
	if charge > 0.0: cell = 1.0 if charge > 0.15 or sin(clock * 23.0) * sin(clock * 6.1 + 2.0) * sin(clock * 1.7) < 0.36 + charge * 2.6 else 0.25; cell *= 0.72 + 0.28 * smoothstep(0.0, 0.18, charge)
	elif spare_light > 0.0: cell = 0.62 * smoothstep(0.0, 1.6, spare_light) * (0.82 + 0.18 * sin(clock * 31.0)) * (0.3 if sin(clock * 11.0) * sin(clock * 3.7) > 0.72 else 1.0)
	else: cell = 0.0
	if absf(cell - was) > 0.3 and lit: flickered.emit(absf(cell - was))
func shake() -> void: if shake_t < 0.0 and raise_t < 0.0: shake_t = 0.0; shaken.emit()
func light_up(dt: float) -> void:
	if not cell_curve.is_empty():
		cell_t += dt; var c := Curves.at(cell_curve, cell_t)
		if absf(c - cell) > 0.3: flickered.emit(absf(c - cell))
		cell = c
		if cell_t > cell_curve[-1][0]: cell_curve = []
	power = move_toward(power, 1.0 if lit else 0.0, dt / 0.03) if dt > 0.0 else 0.0; var on := power * cell
	torch.light_color = Color(1.0, 0.70, 0.42).lerp(Color(1.0, 0.95, 0.86), smoothstep(0.0, 0.8, on)); iris = lerpf(iris, lerpf(0.30, 1.0, smoothstep(0.9, 4.6, beam_from().distance_to(beam_hit))), 1.0 - exp(-dt * 3.0) if dt > 0.0 else 1.0); torch.light_energy = energy * on * iris; torch.light_volumetric_fog_energy = lerpf(torch.light_volumetric_fog_energy, 0.72 if beam_hit.z < -2.0 else 0.40, 1.0 - exp(-dt * 3.0) if dt > 0.0 else 1.0); torch.visible = on > 0.0; spill.visible = torch.visible; haze.visible = torch.visible; RenderingServer.global_shader_parameter_set("torch_state", Vector4(on, 0, 0, 0))
func brightness() -> float: return power * cell
# read from the bone itself: the light node only follows it at the end of the frame
func lens() -> Transform3D: return skel.global_transform * skel.get_bone_global_pose(b_torch) * torch.transform
func beam_from() -> Vector3: return lens().origin
func beam_dir() -> Vector3: return -lens().basis.z.normalized()

# ---- walking
var pace := 0.0                          # how fast he means to go; walk is what comes of it
var free := 1.0                          # the share of the way that nothing stands in
var path := 0.0                          # the direction his way takes: it bends after the stick, it does not jump
var itch := 0.0                          # standing: the longer and the further the camera has turned away, the sooner the feet follow
# A checkpoint is a hard cut. No momentum or queued turn survives the cut.
func reset_motion() -> void:
	release_phone()
	hand_w = 0.0
	hand_to = 0.0
	wish = Vector2.ZERO
	velocity = Vector3.ZERO
	walk = 0.0
	pace = 0.0
	spin = 0.0
	lean = 0.0
	dodge = 0.0
	free = 1.0
	itch = 0.0
	turning = false
	backwards = false
	strides = false
	feet.fresh = true
	stride_pitch = 0.0
	reach_pitch = 0.0
	glance = Vector2.ZERO
	phase = START_PHASE
	flinch_time = 0.0
	brisk_weight = 0.0

var stride_pitch := 0.0
var reach_pitch := 0.0
var glance := Vector2.ZERO
var beam_ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ONE, 9)
var brisk_weight := 0.0
var flinch_time := 0.0
func flinch() -> void:
	flinch_time = 0.58

func tick(dt: float) -> void:
	clock += dt; var push := Vector2(0, 0.95) if stroll else wish.limit_length(1.0) if control else Vector2.ZERO; var going := push.length() > 0.05
	brisk_weight = move_toward(brisk_weight, 1.0 if going and brisk else 0.0, dt * 5.0)
	var rate := lerpf(1.0, 1.28, ease_w(brisk_weight))
	var want := 0.0; var face := yaw
	var off := angle_difference(yaw, cam_yaw); var late := smoothstep(0.85, 1.35, absf(off)); var hurry := 0.0
	if going:
		var go_yaw := cam_yaw + atan2(-push.x, push.y)
		if walk < 0.06: path = go_yaw
		var bend := angle_difference(path, go_yaw)
		# Reversing the stick is a weight transfer, not a semicircle.
		# Brake on the old line until the stride has almost settled.
		var reversing := absf(bend) > deg_to_rad(148.0)
		if reversing and walk < 0.17:
			path = go_yaw
			bend = 0.0
			reversing = false
		if not reversing:
			path = wrapf(path + clampf(bend * (1.0 - exp(-dt * 10.0)), -dt * 6.5, dt * 6.5), -PI, PI)
		# chest and light stay with the camera, which stays behind him; the hips turn towards the path, or walk it backwards
		var d := angle_difference(cam_yaw, path); backwards = absf(d) > deg_to_rad(80.0 if backwards else 100.0); var leg := angle_difference(0.0, d + PI) if backwards else d; face = cam_yaw + clampf(leg, -0.95, 0.95)
		want = clampf(cos(angle_difference(yaw, face)), 0.25, 1.0) * clampf(push.length() * 1.15, 0.45, 1.0) * (0.86 if backwards else 1.0) * clampf(1.25 - absf(bend) * 0.55, 0.12, 1.0)
		if reversing: want = 0.0
		turning = false
		itch = 0.0
		var most := 3.0 + 5.0 * late; spin = move_toward(spin, clampf(angle_difference(yaw, face) * (5.2 + 2.0 * late), -most, most), dt * (22.0 + 20.0 * late)); yaw = wrapf(yaw + spin * dt, -PI, PI)
	else:
		# standing: eyes and chest go first. When that is no longer comfortable the feet step round, and the hips go where the feet have gone.
		backwards = backwards and walk > 0.05; var to := cam_yaw if is_nan(face_to) else face_to; off = angle_difference(yaw, to)
		itch = itch + dt * lerpf(1.7, 13.0, smoothstep(0.35, 1.05, absf(off))) if absf(off) > 0.35 else maxf(itch - dt * 3.0, 0.0)
		if not is_nan(face_to) and absf(off) > 0.10: itch = 1.0
		if itch >= 1.0: turning = true
		hurry = smoothstep(0.75, 1.45, absf(off)); var goal := yaw
		if turning:
			var feet_at := (feet.ahead(0) + feet.ahead(1)) * 0.5; var there := feet_at + clampf(off - feet_at, -0.24, 0.24); goal = yaw + (minf(there, off) if off > 0.0 else maxf(there, off))
			if absf(off) < 0.05 and not feet.stepping() and maxf(absf(feet.ahead(0) - off), absf(feet.ahead(1) - off)) < feet.NEAR: turning = false; itch = 0.0
		if dt > 0.0: var sd := glide_to(angle_difference(yaw, goal), spin, lerpf(0.17, 0.10, hurry), dt); yaw = wrapf(yaw + sd.x, -PI, PI); spin = sd.y
	feet.aim = off if turning else NAN; feet.hurry = hurry; rotation.y = yaw
	if walk < 0.02 and want > 0.0: phase = START_PHASE
	var old := phase; pace = maxf(pace, walk); pace = move_toward(pace, want, dt * (3.0 if want > pace else 3.6)); walk = move_toward(walk, pace * lerpf(0.14, lerpf(0.45, 1.0, smoothstep(0.25, 0.70, free)), smoothstep(0.03, 0.12, free)), dt * (3.4 if free > 0.5 else 6.5)); if not going: walk = minf(walk, pace)
	var before := global_position; var step := Vector3(-sin(path), 0, -cos(path)) * walk_speed * rate * ease_w(walk); velocity = step
	if dt > 0.0:
		dodge = lerpf(dodge, way_round(step.normalized()) if going and free < 0.45 else 0.0, 1.0 - exp(-dt * 12.0)); slide(step * dt); if absf(dodge) > 0.02: slide(Vector3(cos(path), 0, -sin(path)) * dodge * 0.42 * dt)
		if touched: touched = false; unwedge(before, dt)
	var floor_y: float = ground.call(global_position) if ground.is_valid() else 0.0; global_position.y = lerpf(global_position.y, floor_y, 1.0 - exp(-dt * 13.0)) if dt > 0.0 and absf(floor_y - global_position.y) < 1.5 else floor_y
	if dt > 0.0:      # leaning on a wall is not walking
		var got := Vector2(global_position.x - before.x, global_position.z - before.z).length() / dt
		# Predict the camera from actual travel along a wall, not a step
		# through it. The floor height is handled separately by the rig.
		velocity = (global_position - before) / dt
		velocity.y = 0.0
		free = lerpf(free, clampf(got / maxf(step.length(), 0.001), 0.0, 1.0) if step.length() > 0.004 else 1.0, 1.0 - exp(-dt * 14.0))
	if walk > 0.001: phase = fposmod(phase + dt / c_walk.length * rate * (-1.0 if backwards else 1.0), 1.0)
	strides = going; if ease_w(walk) > 0.35:
		for s in STRIKE:
			var a := fposmod(s[0] - old, 1.0); var b := fposmod(phase - old, 1.0)
			if (not backwards and a > 0.0 and a <= b) or (backwards and fposmod(old - s[0], 1.0) <= fposmod(old - phase, 1.0) and old != phase): stepped.emit(s[1], ease_w(walk) * lerpf(1.0, 1.12, brisk_weight))
	# arm
	if torch_soon > 0.0:
		torch_soon -= dt; if arm < 0.25 and not torch_up and control: toggle_torch()
	if raise_t >= 0.0:
		raise_t += dt * RAISE_RATE; arm = minf(arm + dt * 4.0, 1.0)
		if raise_t >= PRESS and not lit: lit = true; switched.emit(true)
		if raise_t >= c_raise.length: raise_t = -1.0; settle = 0.0
	elif torch_up: settle = minf(settle + dt / 0.8, 1.0); arm = 1.0
	else: arm = maxf(arm - dt / 0.85, 0.0)
	battery(dt); light_up(dt); aim_soft = aim_soft.lerp(aim_at, 1.0 - exp(-dt * 11.0)); pose(dt)
var strides := false
## a post, a door frame, the corner of a bench: when a step to the side is enough he takes it himself.  -1 left, 1 right, 0 there is no way round or no need
var dodge := 0.0
func way_round(d: Vector3) -> float:
	var r := Vector3(-d.z, 0, d.x)
	for o in [0.12, 0.24, 0.36]:
		for q in ([1.0, -1.0] if dodge >= 0.0 else [-1.0, 1.0]):
			var t := global_transform; if test_move(t, r * o * q, null, 0.001): continue
			t.origin += r * o * q; if not test_move(t, d * 0.42, null, 0.001): return q
	return 0.0
## the way along what stands there: everything is a wall to him, so nothing low can lift him, wedge him or hold him
var touched := false
func slide(go: Vector3) -> void:
	var first := Vector3.ZERO
	for i in 4:
		if go.length_squared() < 1e-9: return
		var hit := move_and_collide(go, false, 0.001, false, 4)
		if hit == null: return
		touched = true; var n := Vector3.ZERO
		for k in hit.get_collision_count(): n += hit.get_normal(k)
		n.y = 0.0; if n.length() < 0.05: n = -go
		n = n.normalized(); if hit.get_depth() > 0.004: global_position += n * minf(hit.get_depth(), 0.02)      # out of it again, a little every picture
		go = hit.get_remainder(); go.y = 0.0; if go.dot(n) < 0.0: go = go.slide(n)
		if first != Vector3.ZERO and go.dot(first) < 0.0: return      # a corner
		first = n
## between two things that stand a little closer than he is wide the engine calls every direction blocked, the way back too: do not go in, and if something closed on him, come out
func pinned(at: Vector3) -> bool: return test_move(Transform3D(global_transform.basis, at), Vector3.ZERO, null, 0.001)
func unwedge(before: Vector3, dt: float) -> void:
	if not pinned(global_position): return
	if not pinned(before): global_position = before; return
	for r in [0.04, 0.09, 0.16, 0.26, 0.38]:
		for k in 12:
			var at: Vector3 = before + Vector3(cos(k * PI / 6.0), 0, sin(k * PI / 6.0)) * r
			if not pinned(at): global_position = before + (at - before).limit_length(0.8 * dt); return
## a spring without overshoot: how far to move towards to, and the speed after it
static func glide_to(to: float, v: float, seconds: float, dt: float) -> Vector2:
	var w := 2.0 / seconds; var x := w * dt; var e := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x); var t := (v - w * to) * dt; return Vector2(to + (t - to) * e, (v - w * t) * e)
func ease_w(x: float) -> float: return x * x * (3.0 - 2.0 * x)

# ---- the body
func pose(dt := 0.0) -> void:
	var ws := ease_w(walk); var a := ease_w(arm); var ti := fposmod(clock, c_idle.length); var tw := phase * c_walk.length; var ta := fposmod(clock, c_aim.length); var s := 1.0 if raise_t < 0.0 else 0.0; s *= ease_w(settle) if torch_up else 1.0; var tr := raise_t if raise_t >= 0.0 else c_raise.length
	var m := [a * (1.0 - ws), a * (1.0 - 0.55 * ws), a * (1.0 - 0.6 * ws), a, a * (1.0 - 0.85 * ws)]
	for i in nb:
		var track := 2*i
		var k: float = m[kind[i]]
		var r: Quaternion
		if k < 1.0:
			if ws < 1.0: r = c_idle.rotation_track_interpolate(track,ti)
			if ws > 0.0:
				var stride := c_walk.rotation_track_interpolate(track,tw)
				r = stride if ws == 1.0 else r.slerp(stride,ws)
		if k > 0.0:
			var up: Quaternion
			if s < 1.0: up = c_raise.rotation_track_interpolate(track,tr)
			if s > 0.0:
				var aimed := c_aim.rotation_track_interpolate(track,ta)
				up = aimed if s == 1.0 else up.slerp(aimed,s)
			r = up if k == 1.0 else r.slerp(up,k)
		skel.set_bone_pose_rotation(i,r)
	for i in moving_joints:
		var track := 2*i+1
		var pos := c_idle.position_track_interpolate(track,ti)
		if ws > 0.0: pos = pos.lerp(c_walk.position_track_interpolate(track,tw),ws)
		var k: float = m[kind[i]]
		if k > 0.0:
			var up: Vector3
			if s < 1.0: up = c_raise.position_track_interpolate(track,tr)
			if s > 0.0:
				var aim := c_aim.position_track_interpolate(track,ta)
				up = aim if s == 1.0 else up.lerp(aim,s)
			pos = pos.lerp(up,k)
		skel.set_bone_pose_position(i,pos)
	if sit > 0.001: seated(ease_w(sit)); feet.fresh = true
	else: stand(dt, ws)
	# Short recoil through the upper body. Feet and collision stay planted.
	if flinch_time > 0.0:
		flinch_time = maxf(0.0, flinch_time - dt)
		var weight := smoothstep(0.0, 0.48, flinch_time) * smoothstep(0.0, 0.10, 0.58 - flinch_time)
		for b in b_spine: turn_bone(b, Quaternion(Vector3.RIGHT, 0.027 * weight))
		for b in b_neck: turn_bone(b, Quaternion(Vector3.RIGHT, -0.045 * weight))
	point(dt, a * smoothstep(0.55, 1.0, tr / c_raise.length) if raise_t >= 0.0 else a); drape(ws, a, s, tr, tw)
	free_hand(dt)
	if lit or power > 0.0 or raise_t >= 0.0:
		var dir := beam_dir()
		beam_ray.from = beam_from()
		beam_ray.to = beam_ray.from + dir * 16.0
		var hit := get_world_3d().direct_space_state.intersect_ray(beam_ray)
		beam_hit = hit.position + hit.normal * 0.30 if hit else beam_ray.from + dir * 9.0

var stand_y := 0.0
func stand(dt: float, ws: float) -> void:      # boots on the ground, hips over them
	skel.position = Vector3(0.0, stand_y, 0.0) if dt <= 0.0 else Vector3(skel.position.x, stand_y, skel.position.z); var t0 := skel.global_transform; t0.origin -= t0.basis * Vector3(skel.position.x, 0, skel.position.z)
	feet.tick(dt, t0, global_position, strides, ws, phase, backwards, spin, ground); var low := feet.reach_down(t0); feet.drop = maxf(low, lerpf(feet.drop, low, 1.0 - exp(-dt * 9.0))) if dt > 0.0 else 0.0
	skel.position = Vector3(feet.shift.x, stand_y - feet.drop, feet.shift.z); var t1 := skel.global_transform; feet.place(t1); feet.solve(t1, 1.0)
	lean = lerpf(lean, clampf(spin * 0.034, -0.10, 0.10) * ws, 1.0 - exp(-dt * 6.0)) if dt > 0.0 else 0.0
func seated(w: float) -> void:      # thighs forward, shins down, hands in the lap; the whole figure lower
	skel.position = Vector3(0.0, stand_y - 0.415 * w, 0.0)
	for s in ["L", "R"]:
		var o := 1.0 if s == "L" else -1.0; turn_bone(skel.find_bone("upperleg01." + s), Quaternion(Vector3.UP, 0.07 * o * w) * Quaternion(Vector3.RIGHT, 1.47 * w)); turn_bone(skel.find_bone("lowerleg01." + s), Quaternion(Vector3.RIGHT, -1.50 * w)); turn_bone(skel.find_bone("upperarm01." + s), Quaternion(Vector3.RIGHT, 0.42 * w) * Quaternion(Vector3.FORWARD, -0.10 * o * w)); turn_bone(skel.find_bone("lowerarm01." + s), Quaternion(Vector3.UP, -0.35 * o * w) * Quaternion(Vector3.RIGHT, 0.62 * w))
func turn_bone(b: int, q: Quaternion) -> void:      # turn a bone by q, given in skeleton space
	var p := skel.get_bone_parent(b); var g := skel.get_bone_global_pose(p).basis.get_rotation_quaternion() if p >= 0 else Quaternion.IDENTITY; skel.set_bone_pose_rotation(b, (g.inverse() * q * g * skel.get_bone_pose_rotation(b)).normalized())
func point(dt: float, k: float) -> void:
	# the spine takes the larger share of a sideways turn, the shoulder the rest; a little of the gait stays in the beam
	var inv := skel.global_transform.affine_inverse(); var tb := skel.get_bone_global_pose(b_torch); var beam := tb.basis.y.normalized(); var to := (inv * aim_soft - tb.origin); var soft := 1.0 - exp(-dt * 14.0) if dt > 0.0 else 1.0
	if to.length() < 0.6: to = Vector3.FORWARD
	to = to.normalized(); var side := clampf(angle_difference(atan2(-beam.x, -beam.z), atan2(-to.x, -to.z)), -1.25, 1.25); var up := clampf(asin(clampf(to.y, -1, 1)) - asin(clampf(beam.y, -1, 1)), -0.9, 0.8)
	var ahead := angle_difference(yaw, cam_yaw); ahead = clampf(ahead, -1.1, 1.1) * 0.36 * (1.0 - sit) if absf(ahead) < 2.2 and bow <= 0.0 else 0.0      # first the eyes, then the chest, the hips last
	spine_turn = spine_turn.lerp(Vector2(side * 0.62, up * 0.24) * k + Vector2(ahead * (1.0 - k), 0.0), soft if k > 0.5 else 1.0 - exp(-dt * 5.0) if dt > 0.0 else 1.0)
	# Shift weight as the feet accelerate or brake. Keep the pelvis anchored.
	var weight := (pace - walk) * 0.06 + (0.065 * brisk_weight + 0.035 * float(strides)) * walk
	stride_pitch = lerpf(stride_pitch, weight * (-0.6 if backwards else 1.0), 1.0 - exp(-dt * 7.0))
	# The eyes find a handle before the arm fully extends. Bend from the
	# waist on low targets and ease upright as the receiver reaches the ear.
	var gaze := Vector2.ZERO
	var bend := 0.0
	if hand_to > 0.0 and sit == 0.0 and bow <= 0.0:
		var local := inv * hand_at - skel.get_bone_global_pose(b_neck.back()).origin
		var dist := Vector2(local.x,local.z).length()
		var interest := (1.0 - ease_w(lift)) * smoothstep(0.10,0.35,dist)
		gaze = Vector2(clampf(atan2(-local.x,-local.z),-0.44,0.44),clampf(atan2(local.y,dist),-0.44,0.15)) * interest
		bend = smoothstep(0.22,1.1,-local.y) * interest * 0.24
		if at_phone:
			bend = smoothstep(0.015,0.58,-local.y) * interest * 0.57
	glance = glance.lerp(gaze, 1.0 - exp(-dt * 12.0))
	reach_pitch = lerpf(reach_pitch,bend,1.0 - exp(-dt * 8.0))
	# Breath catches during a hunt. Keep the hands stable at the phone.
	var breath := sin(clock * 2.2) * 0.008 + scared * sin(clock * 4.8) * 0.012
	breath *= (1.0 - maxf(hand_w,ease_w(walk))) * (1.0 - sit) * (1.0 - lift)
	var trunk := Quaternion(Vector3.UP,spine_turn.x * 0.2) * Quaternion(Vector3.RIGHT,(spine_turn.y - reach_pitch - stride_pitch + breath) * 0.2) * Quaternion(Vector3.BACK,lean * 0.2)
	for b in b_spine: turn_bone(b,trunk)
	if k > 0.001:
		# turning the arm also carries the lens along, so the direction is worked out again from where it ends up
		var sway := Vector3(sin(clock * 1.7) * 0.0030 + sin(clock * 0.63 + 1.0) * 0.0040, sin(clock * 2.1 + 0.6) * 0.0028 + sin(clock * 0.81) * 0.0036, 0.0) + Vector3(sin(clock * 27.0) * sin(clock * 5.0), sin(clock * 31.0 + 1.0) * sin(clock * 6.3), 0.0) * 0.007 * scared; var goal := inv * aim_soft; var b := b_arm[2]; var keep := skel.get_bone_pose_rotation(b); var all := Quaternion.IDENTITY
		for n in 4:
			tb = skel.get_bone_global_pose(b_torch); var d := goal - tb.origin; d = d.normalized() if d.length() > 0.5 else to; var q := Quaternion(tb.basis.y.normalized(), (d + sway).normalized()); turn_bone(b, q); all = (q * all).normalized()
		skel.set_bone_pose_rotation(b, keep); var ang := all.get_angle(); if ang > PI: ang = TAU - ang
		all = Quaternion.IDENTITY.slerp(all, minf(1.0, 1.4 / maxf(ang, 0.001))); arm_fix = arm_fix.slerp(all, 1.0 - exp(-dt * 40.0) if dt > 0.0 else 1.0)      # the hand answers a moment late, so the stride still shows in the beam
		turn_bone(b_arm[0], Quaternion.IDENTITY.slerp(arm_fix, k * 0.15)); turn_bone(b, Quaternion.IDENTITY.slerp(arm_fix, k * 0.85))
	# the head looks where the camera looks, before the body has come round
	var look := Vector2(clampf(angle_difference(yaw, cam_yaw), -1.2, 1.2) - spine_turn.x, clampf(cam_pitch, -0.5, 0.4) - spine_turn.y) * (0.75 if k > 0.3 else 0.5)
	if absf(angle_difference(yaw, cam_yaw)) > 2.2: look = Vector2.ZERO
	look.y -= breath
	look = look.lerp(glance, clampf(hand_w * 1.6,0.0,0.85))
	if lift > 0.0: look = look.lerp(Vector2(0.09, -0.13 + 0.025 * sin(clock * 1.8)), ease_w(lift))
	if bow > 0.0: look = Vector2(0.0, -0.80 * bow)
	head_turn = head_turn.lerp(look, 1.0 - exp(-dt * 5.0) if dt > 0.0 else 0.0)
	for b in b_neck: turn_bone(b, Quaternion(Vector3.UP, head_turn.x / 4.0) * Quaternion(Vector3.RIGHT, head_turn.y / 4.0) * Quaternion(Vector3.BACK, 0.025 * ease_w(lift)))
# ---- the free hand reaches for things: shoulder and elbow worked out from where the hand should be
func reach(at: Vector3, on := true, rate := 4.0, up := Vector3.ZERO) -> void: hand_to = 1.0 if on else 0.0; hand_rate = rate; hand_up = up; if on: hand_at = at
func bone_at(n: String) -> Vector3: return (skel.global_transform * skel.get_bone_global_pose(skel.find_bone(n))).origin
# Phone props have different local axes. Aim their earpiece at the animated
# head, then solve the wrist and fingers in the very same skeleton pose.
var at_phone := false
var receiver: Node3D
var cradle: Transform3D
var desk_phone := false
var lift := 0.0
var raising := false

func take_phone(prop: Node3D, desk: bool, instant := false) -> void:
	receiver = prop
	cradle = prop.global_transform
	desk_phone = desk
	lift = 1.0 if instant else 0.0
	raising = true
	reach(cradle.origin, true, 3.8)
	if instant: hand_w = 1.0

func release_phone() -> void:
	if is_instance_valid(receiver): receiver.global_transform = cradle
	receiver = null
	at_phone = false
	lift = 0.0
	raising = false

func phone_pose(dt: float) -> void:
	lift = move_toward(lift, 1.0 if raising else 0.0, dt / 0.76)
	var u := ease_w(lift)
	var head := skel.global_transform * skel.get_bone_global_pose(b_neck.back())
	var frame := head.basis.orthonormalized()
	var axis := Vector3(0.0, 0.80, 0.60)
	var basis := Basis(-axis, Vector3.LEFT, (-axis).cross(Vector3.LEFT)) if desk_phone else Basis(Vector3.RIGHT, axis, Vector3.RIGHT.cross(axis))
	var ear := head * Vector3(-0.112, 0.065, -0.015)
	var end := Transform3D(frame * basis, ear - frame * axis * (0.092 if desk_phone else 0.11))
	var pose := cradle.interpolate_with(end, u)
	pose.origin += frame * Vector3(-0.055, 0.095, 0.035) * (4.0 * u * (1.0 - u))
	receiver.global_transform = pose
	hand_at = pose.origin + pose.basis.y * (0.022 if desk_phone else 0.0)

func free_hand(dt: float) -> void:
	if receiver: phone_pose(dt)
	hand_w = move_toward(hand_w, hand_to, dt * hand_rate)
	if shake_t >= 0.0:      # the torch hand rattles it next to the ear
		var k := sin(PI * clampf(shake_t / SHAKE, 0.0, 1.0)); var s := sin(shake_t * 34.0) * 0.20 * k; turn_bone(b_arm[2], Quaternion(Vector3.RIGHT, 0.35 * k)); turn_bone(skel.find_bone("lowerarm01.R"), Quaternion(Vector3.RIGHT, 0.45 * k + s)); turn_bone(skel.find_bone("wrist.R"), Quaternion(Vector3.RIGHT, s * 1.4))
	if hand_w < 0.001: return
	var w := ease_w(hand_w); var a := skel.find_bone("upperarm01.L"); var b := skel.find_bone("lowerarm01.L"); var c := skel.find_bone("wrist.L"); var keep := [skel.get_bone_pose_rotation(a), skel.get_bone_pose_rotation(b), skel.get_bone_pose_rotation(c)]
	var pa := skel.get_bone_global_pose(a).origin; var pb := skel.get_bone_global_pose(b).origin; var pc := skel.get_bone_global_pose(c).origin; var to := skel.global_transform.affine_inverse() * hand_at; var d := to - pa; var palm := 0.11; var grip := smoothstep(0.0,0.72,lift)
	# The wrist stays below and in front of the ear, so the forearm folds
	# upward instead of forcing the elbow through the shoulder.
	var palm_dir := d.normalized().lerp(Vector3(0.18, 0.88, 0.44), grip).normalized()
	palm = lerpf(palm, 0.098, grip)
	d -= palm_dir * palm
	var l1 := pa.distance_to(pb); var l2 := pb.distance_to(pc); var len_ := clampf(d.length(), 0.18, l1 + l2 - 0.012); var bend := (pb - pa).cross(pc - pb); bend = bend.normalized() if bend.length() > 0.001 else Vector3.RIGHT
	var now := (pa - pb).angle_to(pc - pb); var want := acos(clampf((l1 * l1 + l2 * l2 - len_ * len_) / (2.0 * l1 * l2), -1.0, 1.0)); turn_bone(b, Quaternion(bend, now - want))
	pc = skel.get_bone_global_pose(c).origin; turn_bone(a, Quaternion((pc - pa).normalized(), d.normalized())); pb = skel.get_bone_global_pose(b).origin; pc = skel.get_bone_global_pose(c).origin
	# let the elbow hang below the line from shoulder to hand
	var ax := (pc - pa).normalized(); var e := (pb - pa) - ax * (pb - pa).dot(ax); var down := Vector3(-0.35, -1.0, 0.1).lerp(Vector3(-0.28, -1.0, -0.3), grip); down -= ax * down.dot(ax)
	if e.length() > 0.02 and down.length() > 0.1: turn_bone(a, Quaternion(ax, e.signed_angle_to(down, ax)))
	# Close around the handle before it leaves the cradle. The wrist must
	# also line up on the return path, while the lift weight goes to zero.
	var curl := smoothstep(0.50,0.96,hand_w) if at_phone else grip
	if curl > 0.0:
		var finger := skel.get_bone_global_pose(skel.find_bone("finger3-1.L")).origin
		turn_bone(c, Quaternion.IDENTITY.slerp(Quaternion((finger - pc).normalized(), palm_dir), curl))
		# Curl the four fingertips towards the handle rather than into the hood.
		for i in range(1, 6):
			var knuckle := skel.find_bone("finger%d-1.L" % i)
			var tip := skel.find_bone("finger%d-3.L" % i)
			var root := skel.get_bone_global_pose(knuckle).origin
			var finger_dir := (skel.get_bone_global_pose(tip).origin - root).normalized()
			var aim := to + Vector3(0.018, (3.5 - i) * 0.018, 0.0) - root
			if i == 1: aim = to + Vector3(0.012,-0.022,-0.008) - root
			if aim.length() > 0.006:
				var turn := Quaternion(finger_dir, aim.normalized())
				turn_bone(knuckle, Quaternion.IDENTITY.slerp(turn, curl * minf(1.0, 1.1 / maxf(turn.get_angle(), 0.01))))
	for i in 3: var bone: int = [a, b, c][i]; skel.set_bone_pose_rotation(bone, (keep[i] as Quaternion).slerp(skel.get_bone_pose_rotation(bone), w))
func palm() -> Transform3D: return skel.global_transform * skel.get_bone_global_pose(skel.find_bone("wrist.L"))
func drape(ws: float, a: float, s: float, tr: float, tw: float) -> void:
	var f := func(c: String, t: float, ln: float, wrap: bool) -> Vector3: var n: int = folds[c].y; var x := t / ln * (n if wrap else n - 1); var i := clampi(int(x), 0, n - 1); return Vector3(folds[c].x + i, folds[c].x + ((i + 1) % n if wrap else mini(i + 1, n - 1)), clampf(x - i, 0.0, 1.0))
	var i0: float = folds.idle.x; var a0: float = folds.aim.x; var r1: float = folds.raise.x + folds.raise.y - 1; var g: Vector3 = f.call("walk", tw, c_walk.length, true); var up: Vector3 = f.call("raise", tr, c_raise.length, false) if raise_t >= 0.0 else Vector3(r1, a0, s)
	var body := up if torch_up else Vector3(i0, a0, a)
	for m in cloth: m.set_instance_shader_parameter("fold_a", Vector4(body.x, body.y, body.z, ws)); m.set_instance_shader_parameter("fold_b", Vector4(g.x, g.y, g.z, 0.0)); m.set_instance_shader_parameter("fold_c", Vector4(up.x, up.y, up.z, a))
