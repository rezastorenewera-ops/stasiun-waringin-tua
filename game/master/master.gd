extends Node3D
## The station master. Lit, he stands still; his head comes round to whoever holds the light.
signal noticed
signal gone
const Curves = preload("res://core/curves.gd")
@onready var head: Node3D = $Head
var seen := 0.0            # seconds he has spent in the beam
var turn_t := -1.0
var from := 0.0
func in_beam(player: Node3D) -> bool:
	if player.brightness() < 0.3 or not visible: return false
	var to: Vector3 = global_position + Vector3.UP * 1.35 - player.beam_from(); if to.length() > 13.0 or to.normalized().dot(player.beam_dir()) < cos(deg_to_rad(13.0)): return false
	var q := PhysicsRayQueryParameters3D.create(player.beam_from(), global_position + Vector3.UP * 1.35, 1); return get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func tick(dt: float, player: Node3D) -> void:
	if not visible: return
	if in_beam(player): seen += dt
	var near := global_position.distance_to(player.global_position)
	if turn_t < 0.0 and (seen > 1.3 or near < 5.0): turn_t = 0.0; from = head.rotation.y; noticed.emit()
	if turn_t >= 0.0:
		turn_t += dt; var to := to_local(player.global_position); var want := clampf(atan2(-to.x, -to.z), -1.25, 1.25); var k := Curves.smooth(turn_t / 1.4); head.rotation = Vector3(0.0, lerpf(from, want, k), deg_to_rad(2.0) * k)
func leave() -> void: if visible: visible = false; gone.emit()
