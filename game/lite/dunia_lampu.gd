extends "res://lite/dunia.gd"
## A world whose lamps are described by the scene itself: every zone has three lamp channels of its own and the night sky.
@export var channels: Dictionary = {}      # zone -> [lamp or "", lamp or "", lamp or "", share of the sky]
@export var zones: Array = []              # zone names in the order of their number
const GLOBALS := ["lamps_ext", "lamps_int", "lamps_wing", "lamps_shed", "lamps_car"]; const FORCE := [13.0, 24.0, 24.0]
var house := {}                            # lamp -> [wanted, now, seconds since it was switched]
var strength := {}                         # lamp -> how strong it is beside an ordinary bulb; colour of a lamp that is not a bulb
var tones := {}; var steady := {}
var night := Vector4(0.0085, 0.0125, 0.0190, 0.0); var used_to_dark := 0.0; var dim := 1.0      # dim: the current is failing
var flash := 0.0; var flash_in := 14.0; var storm := false; signal thunder(far: float)
func _ready() -> void:
	for n in lamps_at: house[n] = [0.0, 0.0, 9.0]
	for m in find_children("bola_*", "MeshInstance3D", true, false): var x: ShaderMaterial = m.mesh.surface_get_material(0); glow[String(m.name)] = x; x.set_shader_parameter("energy", 0.0)
	for h in $Halos.get_children(): halo[String(h.name)] = h.material_override
	lens_shape = Projection.create_perspective(eye.fov, 1.0, eye.near, eye.far)
	for m in find_children("*", "GeometryInstance3D", true, false):
		if m is MeshInstance3D: for s in m.mesh.get_surface_count(): if m.mesh.surface_get_material(s) is ShaderMaterial: map_into(m.mesh.surface_get_material(s))
		if m is MultiMeshInstance3D and m.multimesh.mesh.get_surface_count() > 0: var x: Material = m.multimesh.mesh.surface_get_material(0); if x is ShaderMaterial: map_into(x)
	for m in find_children("kaca*", "MeshInstance3D", true, false) + find_children("*_kaca", "MeshInstance3D", true, false): for s in m.mesh.get_surface_count(): (m.mesh.surface_get_material(s) as ShaderMaterial).set_shader_parameter("torch_map", pane.get_texture())
	for n in doors: swing[n] = [0.0, 0.0, 1.6]
	born()
func born() -> void: pass
func lamp(n: String, on: bool, at_once := false) -> void:
	var to := 1.0 if on else 0.0; if house[n][0] == to and not at_once: return
	house[n][0] = to; house[n][2] = 0.0; if at_once: house[n][1] = to; house[n][2] = 9.0
	elif on: lamp_dipped.emit(n, 0.8)
func lit(n: String) -> bool: return house[n][0] > 0.5
func bulb_near(n: String, to: Vector3) -> Vector3:
	var best := Vector3.ZERO; var d := 1e9
	for b in lamps_at.get(n, []): var q := Vector3(b[0], b[2], -b[1]); if q.distance_to(to) < d: d = q.distance_to(to); best = q
	return best
func safe_at(_p: Vector3) -> bool: return false
func lamps(dt: float) -> void:
	var rs := RenderingServer; var now := {}; rs.global_shader_parameter_set("scene_time", time)
	for n in house:      # bulbs that are switched on catch in fits; switched off, the wire goes on glowing for a moment
		var q: Array = house[n]; q[2] += dt; var u: float = q[2]; var was: float = q[1]
		if q[0] > 0.5: q[1] = 1.0 if u > 1.3 else clampf(u * 5.0, 0.0, 1.0) * (0.35 + 0.65 * smoothstep(0.7, 1.2, u)) * (0.25 if sin(u * 41.0 + n.length()) * sin(u * 17.0) > 0.35 and u < 1.05 else 1.0)
		else: q[1] = maxf(q[1] - dt / 0.12, 0.0) if q[1] > 0.02 else 0.0
		if was - q[1] > 0.3 and q[0] > 0.5: lamp_dipped.emit(n, was - q[1])
		var k: float = q[1] * dim; if not steady.has(n): k *= 1.0 - 0.04 * sin(time * 47.0 + n.length()) - 0.10 * smoothstep(0.86, 1.0, sin(time * 2.9 + n.length() * 2.0) * sin(time * 1.3))
		now[n] = k; var c: Color = tones.get(n, Color(1.0, 0.72, 0.42).lerp(Color(1.0, 0.40, 0.12), clampf(1.0 - k * 1.3, 0.0, 1.0)))
		if glow.has("bola_" + n): glow["bola_" + n].set_shader_parameter("energy", 22.0 * k); glow["bola_" + n].set_shader_parameter("colour", c)
		for i in lamps_at[n].size(): if halo.has("L_%s_%d" % [n, i]): halo["L_%s_%d" % [n, i]].set_shader_parameter("energy", 0.32 * k)
	var bright := 0.0; for n in now: bright = maxf(bright, now[n] if n in near_lamps else 0.0)
	used_to_dark = lerpf(used_to_dark, 1.0 - bright, 1.0 - exp(-dt * (0.45 if bright < used_to_dark else 3.0)))
	if storm:
		flash_in -= dt; flash = maxf(flash - dt * 4.5, 0.0)
		if flash_in < 0.0: flash_in = randf_range(9.0, 24.0) if flash_again <= 0 else randf_range(0.09, 0.22); flash = randf_range(0.6, 1.0); flash_again = randi_range(1, 2) if flash_again <= 0 else flash_again - 1; if flash_again == 1: thunder.emit(randf())
	var sky := night * (1.0 + 1.9 * used_to_dark) + Vector4(0.55, 0.68, 0.95, 0.0) * flash * flash * 0.42
	for i in zones.size():
		var c: Array = channels[zones[i]]; var col: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
		for g in 3: if c[g] != "": var k: float = now[c[g]]; col[g] = rgb(tones.get(c[g], Color(1.0, 0.72, 0.42).lerp(Color(1.0, 0.40, 0.12), clampf(1.0 - k * 1.3, 0.0, 1.0))), k * FORCE[g] * strength.get(c[g], 1.0))
		rs.global_shader_parameter_set(GLOBALS[i], Projection(col[0], col[1], col[2], sky * float(c[3])))
var near_lamps: Array = []; var flash_again := 0
