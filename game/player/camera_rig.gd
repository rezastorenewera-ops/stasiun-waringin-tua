extends Camera3D
## Over-the-shoulder camera with the film's framing: height, distance and lens are the film's own.
const PIVOT := 1.47
const FREE := Vector3(0.50, 0.0, 3.70)       # right, up, back: the walk along the platform
const AIM := Vector3(0.80, 0.03, 2.05)       # closer once the flashlight is up
var yaw := 0.0
var pitch := -0.05
var aim_w := 0.0
var pivot := Vector3.ZERO
var room := 1.0                              # share of the distance that is free of walls
var side := 1.0
var clock := 0.0
var focus := 3.0
var aim_point := Vector3.ZERO
var ball := SphereShape3D.new()

func _ready() -> void: ball.radius = 0.14
func snap(at: Vector3, y: float) -> void: pivot = at + Vector3.UP * PIVOT; yaw = y; pitch = -0.05; room = 1.0; side = 1.0
func turn(d: Vector2) -> void: yaw = wrapf(yaw - d.x, -PI, PI); pitch = clampf(pitch - d.y, -0.62, 0.55)
func clear(from: Vector3, to: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = ball; q.transform.origin = from; q.motion = to - from; q.collision_mask = 1
	return get_world_3d().direct_space_state.cast_motion(q)[0]
func tick(dt: float, who: Node3D, raised: bool, moving: float) -> void:
	clock += dt; aim_w = lerpf(aim_w, 1.0 if raised else 0.0, 1.0 - exp(-dt * 3.2)); var want := who.global_position + Vector3.UP * PIVOT; pivot = pivot.lerp(want, 1.0 - exp(-dt * 13.0))
	var drift := Vector2(sin(clock * 0.53) * 0.0022 + sin(clock * 1.31 + 1.0) * 0.0012, sin(clock * 0.61 + 2.0) * 0.0020 + sin(clock * 1.47) * 0.0011) + Vector2(sin(clock * 5.34) * 0.0009, cos(clock * 10.68) * 0.0008) * moving
	var b := Basis.from_euler(Vector3(pitch + drift.y, yaw + drift.x, 0.0)); var o := FREE.lerp(AIM, aim_w); o.z *= 1.0 - 0.22 * smoothstep(0.0, 0.5, pitch)
	# out to the shoulder, then back. With a wall behind that shoulder (a doorway, a corner) the camera slides in behind the back rather than being squeezed against it.
	var best := -1.0; var pick := 1.0
	for i in 5:
		var f := 1.0 - i * 0.25; var c := clear(pivot, pivot + b.x * o.x * f + Vector3.UP * o.y); var from := pivot + (b.x * o.x * f + Vector3.UP * o.y) * c; var got := clear(from, from + b.z * o.z); var score := got * (0.62 + 0.38 * f * c)
		if score > best + 0.01: best = score; pick = f * c
	side = move_toward(side, lerpf(side, pick, 1.0 - exp(-dt * 5.5)), dt * 2.2) if dt > 0.0 else pick; var s := clear(pivot, pivot + b.x * o.x + Vector3.UP * o.y); side = minf(side, s)
	var sh := pivot + (b.x * o.x + Vector3.UP * o.y) * side; var r := clear(sh, sh + b.z * o.z); room = r if r < room or dt <= 0.0 else lerpf(room, r, 1.0 - exp(-dt * 3.0))
	var p := sh + b.z * o.z * room; p.y = maxf(p.y, 0.16); global_transform = Transform3D(b, p); fov = lerpf(42.0, 40.0, aim_w)
	var fwd := -b.z; var start := p + fwd * maxf(o.z * room + 0.35, 0.6); var q := PhysicsRayQueryParameters3D.create(start, start + fwd * 30.0, 1); var hit := get_world_3d().direct_space_state.intersect_ray(q); aim_point = hit.position if hit else start + fwd * 30.0
	focus = lerpf(focus, lerpf(o.z * room + 0.6, clampf(p.distance_to(aim_point), 2.5, 12.0), 0.35 + 0.65 * aim_w), 1.0 - exp(-dt * 4.0)); var at: CameraAttributesPractical = attributes; at.dof_blur_far_distance = focus * 1.25 + 1.4; at.dof_blur_far_transition = focus * 3.4 + 2.0
