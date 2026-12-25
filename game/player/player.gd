extends CharacterBody3D
## The explorer. Walks with the strides cut from the film, and keeps the flashlight on whatever the camera looks at.
## game.gd calls look() and tick() once per drawn frame, so body, light and camera never disagree.
signal stepped(foot: int, strength: float)      # 0 left, 1 right
signal switched(on: bool)
signal flickered(amount: float)
@export var folds := {}                 # clip -> (first row, rows) in the cloth fold tables
@export var walk_speed := 0.9963        # metres per second the walk clip was performed at
const Curves = preload("res://core/curves.gd")
const STRIKE := [[0.497, 0], [0.001, 1]]      # share of the stride at which each boot lands
const START_PHASE := 0.53               # left boot in front, right about to lift: the way the explorer stands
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
var turning := false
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
var spine_turn := Vector2.ZERO; var arm_fix := Quaternion.IDENTITY; var head_turn := Vector2.ZERO
var aim_soft := Vector3(0, 1.4, -8)
var c_idle: Animation; var c_walk: Animation; var c_aim: Animation; var c_raise: Animation
var nb := 0; var kind := PackedInt32Array(); var b_torch := 0; var b_arm: Array[int] = []; var b_spine: Array[int] = []; var b_neck: Array[int] = []; var b_foot: Array[int] = []
var cloth: Array[MeshInstance3D] = []; var energy := 105.0; var cookie: Texture2D

func _ready() -> void:
	c_idle = clips.get_animation("idle"); c_walk = clips.get_animation("walk"); c_aim = clips.get_animation("aim"); c_raise = clips.get_animation("raise"); clips.active = false
	nb = skel.get_bone_count(); kind.resize(nb); b_torch = skel.find_bone("flashlight"); energy = torch.light_energy
	for i in nb:      # 0 legs, 1 spine, 2 neck and head, 3 flashlight arm, 4 free arm
		var n := skel.get_bone_name(i); var arm_bone := n.begins_with("clavicle") or n.begins_with("shoulder") or n.begins_with("upperarm") or n.begins_with("lowerarm") or n.begins_with("wrist") or n.begins_with("finger") or n.begins_with("metacarpal")
		kind[i] = 3 if n in ["flashlight", "switch"] or (arm_bone and n.ends_with(".R")) else 4 if arm_bone else 1 if n.begins_with("spine") or n == "pack" else 2 if n.begins_with("neck") or n == "head" else 0
	for n in ["spine05", "spine04", "spine03", "spine02", "spine01"]: b_spine.append(skel.find_bone(n))
	for n in ["neck01", "neck02", "neck03", "head"]: b_neck.append(skel.find_bone(n))
	for n in ["clavicle.R", "shoulder01.R", "upperarm01.R"]: b_arm.append(skel.find_bone(n))
	for n in ["foot.L", "foot.R", "toe.L", "toe.R"]: b_foot.append(skel.find_bone(n))
	for m in skel.get_children():
		if m is MeshInstance3D and m.mesh.surface_get_material(0) is ShaderMaterial and (m.mesh.surface_get_material(0) as ShaderMaterial).shader.resource_path.get_file() in ["chr_cloth.gdshader", "chr_strap.gdshader", "chr_shadow.gdshader"]: cloth.append(m)
	yaw = rotation.y; cam_yaw = yaw; light_up(0.0); pose()

# ---- the flashlight
func toggle_torch() -> void:
	if raise_t >= 0.0: return
	if torch_up:
		torch_up = false
		if lit: lit = false; switched.emit(false)
	elif arm < 0.25: torch_up = true; raise_t = 0.0; settle = 0.0
func fail(curve: Array) -> void: cell_curve = curve; cell_t = curve[0][0]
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
func tick(dt: float) -> void:
	clock += dt; var push := wish.limit_length(1.0) if control else Vector2.ZERO; var going := push.length() > 0.05; var rate := 1.28 if brisk else 1.0; var want := 0.0; var face := yaw; var raised := torch_up
	if going:
		var go_yaw := cam_yaw + atan2(-push.x, push.y); var d := angle_difference(cam_yaw, go_yaw)
		if raised:      # chest and light stay with the camera; the hips turn towards the path, or walk it backwards
			backwards = absf(d) > deg_to_rad(80.0 if backwards else 100.0); var leg := angle_difference(0.0, d + PI) if backwards else d; face = cam_yaw + clampf(leg, -0.95, 0.95)
		else: backwards = false; face = go_yaw
		want = clampf(cos(angle_difference(yaw, face)), 0.25, 1.0) * clampf(push.length() * 1.15, 0.45, 1.0) * (0.86 if backwards else 1.0); turning = false
	else:
		backwards = backwards and walk > 0.05
		if raised:
			var off := absf(angle_difference(yaw, cam_yaw)); turning = off > (0.05 if turning else 0.52)
			if turning: face = cam_yaw; want = 0.0
		else: turning = false
	yaw = wrapf(yaw + clampf(angle_difference(yaw, face) * (1.0 - exp(-dt * (6.5 if going else 4.2))), -3.4 * dt, 3.4 * dt), -PI, PI); rotation.y = yaw
	if walk < 0.02 and want > 0.0: phase = START_PHASE
	var old := phase; walk = move_toward(walk, want, dt * (3.0 if want > walk else 3.6)); var shuffle := 0.30 if turning and walk < 0.05 else 0.0
	var dir := Vector3.ZERO
	if walk > 0.001:
		dir = Vector3(-sin(yaw), 0, -cos(yaw)) * (-1.0 if backwards else 1.0)
		if raised and going: dir = Vector3(-sin(cam_yaw + atan2(-push.x, push.y)), 0, -cos(cam_yaw + atan2(-push.x, push.y)))
	velocity = dir * walk_speed * rate * ease_w(walk); velocity.y = 0.0; var before := global_position
	var real := get_physics_process_delta_time() if Engine.is_in_physics_frame() else get_process_delta_time(); var speed := velocity; velocity *= dt / maxf(real, 0.0001); move_and_slide(); velocity = speed; global_position.y = 0.0      # the engine moves by its own clock; the legs go by ours
	if walk > 0.3 and dt > 0.0:      # leaning on a wall is not walking
		var got := (global_position - before).length() / dt
		if got < velocity.length() * 0.35 or (before + dir * walk_speed * dt).distance_to(global_position) > walk_speed * rate * dt * 1.2: walk = move_toward(walk, minf(walk, 0.12), dt * 6.5)
	if walk > 0.001 or shuffle > 0.0: phase = fposmod(phase + dt / c_walk.length * rate * (-1.0 if backwards else 1.0) * (0.8 if shuffle > 0.0 else 1.0), 1.0)
	turn_step = lerpf(turn_step, shuffle, 1.0 - exp(-dt * 7.0))
	if ease_w(walk) > 0.35 or turn_step > 0.2:
		for s in STRIKE:
			var a := fposmod(s[0] - old, 1.0); var b := fposmod(phase - old, 1.0)
			if (not backwards and a > 0.0 and a <= b) or (backwards and fposmod(old - s[0], 1.0) <= fposmod(old - phase, 1.0) and old != phase): stepped.emit(s[1], ease_w(walk) * (1.12 if brisk else 1.0) if walk > 0.1 else 0.45)
	# arm
	if raise_t >= 0.0:
		raise_t += dt * RAISE_RATE; arm = minf(arm + dt * 4.0, 1.0)
		if raise_t >= PRESS and not lit: lit = true; switched.emit(true)
		if raise_t >= c_raise.length: raise_t = -1.0; settle = 0.0
	elif torch_up: settle = minf(settle + dt / 0.8, 1.0); arm = 1.0
	else: arm = maxf(arm - dt / 0.85, 0.0)
	light_up(dt); aim_soft = aim_soft.lerp(aim_at, 1.0 - exp(-dt * 11.0)); pose(dt)
var turn_step := 0.0
func ease_w(x: float) -> float: return x * x * (3.0 - 2.0 * x)

# ---- the body
func pose(dt := 0.0) -> void:
	var ws := maxf(ease_w(walk), turn_step); var a := ease_w(arm); var ti := fposmod(clock, c_idle.length); var tw := phase * c_walk.length; var ta := fposmod(clock, c_aim.length); var s := 1.0 if raise_t < 0.0 else 0.0; s *= ease_w(settle) if torch_up else 1.0; var tr := raise_t if raise_t >= 0.0 else c_raise.length
	var m := [a * (1.0 - ws), a * (1.0 - 0.55 * ws), a * (1.0 - 0.6 * ws), a, a * (1.0 - 0.85 * ws)]
	for i in nb:
		var r := c_idle.rotation_track_interpolate(2 * i, ti); var p := c_idle.position_track_interpolate(2 * i + 1, ti)
		if ws > 0.0: r = r.slerp(c_walk.rotation_track_interpolate(2 * i, tw), ws); p = p.lerp(c_walk.position_track_interpolate(2 * i + 1, tw), ws)
		var k: float = m[kind[i]]
		if k > 0.0:
			var r2: Quaternion; var p2: Vector3
			if s < 1.0: r2 = c_raise.rotation_track_interpolate(2 * i, tr); p2 = c_raise.position_track_interpolate(2 * i + 1, tr)
			if s > 0.0: var ra := c_aim.rotation_track_interpolate(2 * i, ta); var pa := c_aim.position_track_interpolate(2 * i + 1, ta); r2 = ra if s >= 1.0 else r2.slerp(ra, s); p2 = pa if s >= 1.0 else p2.lerp(pa, s)
			r = r.slerp(r2, k); p = p.lerp(p2, k)
		skel.set_bone_pose_rotation(i, r); skel.set_bone_pose_position(i, p)
	point(dt, a * smoothstep(0.55, 1.0, tr / c_raise.length) if raise_t >= 0.0 else a); drape(ws, a, s, tr, tw)
	var from := beam_from(); var q := PhysicsRayQueryParameters3D.create(from, from + beam_dir() * 16.0, 1); var hit := get_world_3d().direct_space_state.intersect_ray(q); beam_hit = hit.position + hit.normal * 0.30 if hit else from + beam_dir() * 9.0

func turn_bone(b: int, q: Quaternion) -> void:      # turn a bone by q, given in skeleton space
	var p := skel.get_bone_parent(b); var g := skel.get_bone_global_pose(p).basis.get_rotation_quaternion() if p >= 0 else Quaternion.IDENTITY; skel.set_bone_pose_rotation(b, (g.inverse() * q * g * skel.get_bone_pose_rotation(b)).normalized())
func point(dt: float, k: float) -> void:
	# the spine takes the larger share of a sideways turn, the shoulder the rest; a little of the gait stays in the beam
	var inv := skel.global_transform.affine_inverse(); var tb := skel.get_bone_global_pose(b_torch); var beam := tb.basis.y.normalized(); var to := (inv * aim_soft - tb.origin); var soft := 1.0 - exp(-dt * 14.0) if dt > 0.0 else 1.0
	if to.length() < 0.6: to = Vector3.FORWARD
	to = to.normalized(); var side := clampf(angle_difference(atan2(-beam.x, -beam.z), atan2(-to.x, -to.z)), -1.25, 1.25); var up := clampf(asin(clampf(to.y, -1, 1)) - asin(clampf(beam.y, -1, 1)), -0.9, 0.8)
	spine_turn = spine_turn.lerp(Vector2(side * 0.62, up * 0.24) * k, soft)
	for b in b_spine: turn_bone(b, Quaternion(Vector3.UP, spine_turn.x / 5.0) * Quaternion(Vector3.RIGHT, spine_turn.y / 5.0))
	if k > 0.001:
		# turning the arm also carries the lens along, so the direction is worked out again from where it ends up
		var sway := Vector3(sin(clock * 1.7) * 0.0030 + sin(clock * 0.63 + 1.0) * 0.0040, sin(clock * 2.1 + 0.6) * 0.0028 + sin(clock * 0.81) * 0.0036, 0.0); var goal := inv * aim_soft; var b := b_arm[2]; var keep := skel.get_bone_pose_rotation(b); var all := Quaternion.IDENTITY
		for n in 4:
			tb = skel.get_bone_global_pose(b_torch); var d := goal - tb.origin; d = d.normalized() if d.length() > 0.5 else to; var q := Quaternion(tb.basis.y.normalized(), (d + sway).normalized()); turn_bone(b, q); all = (q * all).normalized()
		skel.set_bone_pose_rotation(b, keep); var ang := all.get_angle(); if ang > PI: ang = TAU - ang
		all = Quaternion.IDENTITY.slerp(all, minf(1.0, 1.4 / maxf(ang, 0.001))); arm_fix = arm_fix.slerp(all, 1.0 - exp(-dt * 40.0) if dt > 0.0 else 1.0)      # the hand answers a moment late, so the stride still shows in the beam
		turn_bone(b_arm[0], Quaternion.IDENTITY.slerp(arm_fix, k * 0.15)); turn_bone(b, Quaternion.IDENTITY.slerp(arm_fix, k * 0.85))
	# the head looks where the camera looks, before the body has come round
	var look := Vector2(clampf(angle_difference(yaw, cam_yaw), -1.2, 1.2) - spine_turn.x, clampf(cam_pitch, -0.5, 0.4) - spine_turn.y) * (0.75 if k > 0.3 else 0.5)
	if absf(angle_difference(yaw, cam_yaw)) > 2.2: look = Vector2.ZERO
	head_turn = head_turn.lerp(look, 1.0 - exp(-dt * 5.0) if dt > 0.0 else 0.0)
	for b in b_neck: turn_bone(b, Quaternion(Vector3.UP, head_turn.x / 4.0) * Quaternion(Vector3.RIGHT, head_turn.y / 4.0))
func drape(ws: float, a: float, s: float, tr: float, tw: float) -> void:
	var f := func(c: String, t: float, ln: float, wrap: bool) -> Vector3: var n: int = folds[c].y; var x := t / ln * (n if wrap else n - 1); var i := clampi(int(x), 0, n - 1); return Vector3(folds[c].x + i, folds[c].x + ((i + 1) % n if wrap else mini(i + 1, n - 1)), clampf(x - i, 0.0, 1.0))
	var i0: float = folds.idle.x; var a0: float = folds.aim.x; var r1: float = folds.raise.x + folds.raise.y - 1; var g: Vector3 = f.call("walk", tw, c_walk.length, true); var up: Vector3 = f.call("raise", tr, c_raise.length, false) if raise_t >= 0.0 else Vector3(r1, a0, s)
	var body := up if torch_up else Vector3(i0, a0, a)
	for m in cloth: m.set_instance_shader_parameter("fold_a", Vector4(body.x, body.y, body.z, ws)); m.set_instance_shader_parameter("fold_b", Vector4(g.x, g.y, g.z, 0.0)); m.set_instance_shader_parameter("fold_c", Vector4(up.x, up.y, up.z, a))
