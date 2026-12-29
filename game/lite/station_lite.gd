extends "res://lite/dunia.gd"
## The station of the light picture. Same lamps, same timing as world/station.gd, but every colour goes straight to the baked light.
## Also everything in it that moves or can be switched: doors, the house lamps, the generator, the train.
@onready var hall: Node3D = $Station/Hall
var tube_level := [1.0, 1.0]
# ---- house lamps: name -> [wanted, now, seconds since it was switched]
var house := {"lorong": [0.0, 0.0, 9.0], "kantor": [0.0, 0.0, 9.0], "gudang": [0.0, 0.0, 9.0], "hall": [0.0, 0.0, 9.0], "lentera": [0.0, 0.0, 9.0]}
const BULBS := {"lorong": ["lorong1", "lorong2"], "kantor": ["loket", "kantor"], "gudang": ["gudang"], "hall": ["hall1", "hall2"], "lentera": ["lentera"]}
var engine := 0.0; var engine_turn := 0.0; var engine_to := 0.0
var train_z := 200.0; var train_v := 0.0; var train_on := 0.0
func _ready() -> void:
	for k in ["door_lamp_bulb", "tube_glow_0", "tube_glow_1", "post_bulb", "signal_lens", "jendela_kereta", "lampu_depan"] + ["bola_jalan"] + BULBS.values().reduce(func(a: Array, b: Array) -> Array: return a + b, []).map(func(n: String) -> String: return "bola_" + n): glow[k] = (find_child("*" + k, true, false) as MeshInstance3D).mesh.surface_get_material(0)
	for h in $Halos.get_children(): halo[String(h.name)] = h.material_override
	lens_shape = Projection.create_perspective(eye.fov, 1.0, eye.near, eye.far);
	for m in find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var x: Material = m.mesh.surface_get_material(s)
			if x is ShaderMaterial: map_into(x)
	for n in ["kereta_loko", "kereta_gerbong"]: prop(n).visible = false
	for i in 2: var w: Node3D = prop("kereta_gerbong").duplicate(); w.name = "kereta_gerbong_%d" % (i + 2); $Props.add_child(w)
	for n in doors: swing[n] = [0.0, 0.0, 1.6]
	prop("tuas").rotation_degrees.x = 16.0; for n in BULBS: for b in BULBS[n]: glow["bola_" + b].set_shader_parameter("colour", Color(1.0, 0.82, 0.63))
# ---- where things are
func place_of(p: Vector3) -> String:
	if p.x < -2.45: return "car" if p.x < -6.58 and p.x > -9.3 and p.z < -1.2 and p.z > -18.7 else "rel"
	if (p.x > 3.52 and p.z > -2.3) or p.x > 6.72: return "wing"
	return "shed" if p.z < -14.32 and p.x > -1.72 and p.x < 5.2 and p.z > -24.2 else "hall" if p.z < -2.3 and p.x > -1.6 else "peron" if p.z > -2.3 else "rel"
# ---- switches
func fail_door() -> void: if door_t < 0.0: door_t = Curves.DOOR[0][0]
func lamp(n: String, on: bool, at_once := false) -> void:
	var to := 1.0 if on else 0.0; if house[n][0] == to and not at_once: return
	house[n][0] = to; house[n][2] = 0.0; if at_once: house[n][1] = to; house[n][2] = 9.0
	elif on: lamp_dipped.emit(n, 0.8)
func bulb_near(n: String, to: Vector3) -> Vector3:
	var best := Vector3.ZERO; var d := 1e9
	for b in BULBS.get(n, []): var q := Vector3(lamps_at[b][0], lamps_at[b][2], -lamps_at[b][1]); if q.distance_to(to) < d: d = q.distance_to(to); best = q
	return best
func lit(n: String) -> bool: return house[n][0] > 0.5
func safe_at(p: Vector3) -> bool:      # standing in the light of a lamp that works
	match place_of(p):
		"wing": return lit("kantor") if p.z > 6.0 or p.x < 6.7 else lit("lorong")
		"shed": return lit("gudang")
		"hall": return lit("hall")
		"car": return lit("lentera") and p.z < -14.6
		"peron": return (door_level > 0.4 and p.z < 1.5) or (tube_level[0] > 0.4 and absf(p.z - 3.55) < 3.2) or (tube_level[1] > 0.4 and absf(p.z - 10.5) < 3.2)
	return false
func rush(z: float, v: float) -> void:      # the last train
	train_z = z; train_v = v; train_on = 1.0
	if flare.is_empty():      # its lamps in the rain
		for i in 2: var h: MeshInstance3D = $Halos/Post.duplicate(); h.material_override = h.material_override.duplicate(); h.material_override.set_shader_parameter("colour", Vector3(1.0, 0.88, 0.66)); h.material_override.set_shader_parameter("size", [15.0, 7.0][i]); h.custom_aabb = AABB(Vector3.ONE * -8.0, Vector3.ONE * 16.0); $Halos.add_child(h); flare.append(h)
	for n in ["kereta_loko", "kereta_gerbong", "kereta_gerbong_2", "kereta_gerbong_3"]: prop(n).visible = true
func darken(on: bool) -> void: yard_level = 0.0 if on else 1.0; tube_level = [0.0, 0.0] if on else [1.0, 1.0]; if on: door_t = -1.0; door_level = 0.0
func signal_green(on: bool) -> void: var c := Color(0.10, 1.0, 0.45) if on else Color(1.0, 0.05, 0.03); glow.signal_lens.set_shader_parameter("colour", c); halo.Signal.set_shader_parameter("colour", Vector3(0.08, 1.0, 0.42) if on else Vector3(1.0, 0.06, 0.03))
var flare: Array[MeshInstance3D] = []
var morning := 0.0           # 0 night .. 1 a quarter past four, the rain over
var hull: StaticBody3D = null; var guest: Array[Node3D] = []      # KA 63 at track one, seen from close by: engine and two carriages; the open door of the first one is at DOOR63
const DOOR63 := Vector3(-2.62, 0.0, 3.10)
func height(p: Vector3) -> float: return lerpf(0.0, 0.35, smoothstep(-2.45, -2.75, p.x)) if not guest.is_empty() and guest[0].visible and p.x < -2.45 and absf(p.z - DOOR63.z) < 0.7 else super.height(p)      # one step up into the open carriage
func park(on: bool, lit_ := false) -> void:
	if on and guest.is_empty():
		for q in [["loko63", -8.55], ["gerbong63", 2.55], ["gerbong63", 14.45]]:
			var n: Node3D = (load("res://lite/%s.tscn" % q[0]) as PackedScene).instantiate(); n.position = Vector3(-4.35, -0.85, q[1]); $Props.add_child(n); guest.append(n); var a: Dictionary = places["rel"]
			for m in n.get_children():
				if not m is MeshInstance3D: continue
				var x: ShaderMaterial = m.mesh.surface_get_material(0).duplicate(); m.material_override = x; dress(x); map_into(x)
				for k in ["air_", "lo_", "hi_", "zone_"]: x.set_shader_parameter(k + "a", a[k + "a"]); x.set_shader_parameter(k + "b", a[k + "a"])
	if on and hull == null:      # so big a thing is not to be walked through, and the camera stays outside
		hull = StaticBody3D.new(); hull.collision_mask = 0; add_child(hull)
		for q in [[-8.75, 1.95], [2.45, 13.85], [14.35, 25.75]]: var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(2.76, 4.4, q[1] - q[0]); c.shape = b; c.position = Vector3(-4.35, 1.3, (q[0] + q[1]) * 0.5); hull.add_child(c)
	if hull: hull.collision_layer = 1 if on else 0
	for n in guest: n.visible = on; for m in n.get_children(): if String(m.name).begins_with("bola_"): m.visible = lit_; (m.material_override as ShaderMaterial).set_shader_parameter("colour", Color(1.0, 0.68, 0.36)); (m.material_override as ShaderMaterial).set_shader_parameter("energy", 0.42)
var used_to_dark := 0.0      # eyes open up when every lamp is out
func train_gone() -> bool: return train_on > 0.0 and train_z < -110.0
static func house_colour(n: String, level: float) -> Color:
	if n == "hall": return Color(0.82, 0.94, 0.98)
	return Color(1.0, 0.82, 0.63).lerp(Color(1.0, 0.40, 0.12), clampf(1.0 - level * 1.3, 0.0, 1.0))

# Fade before skipping the three window beams on a struggling phone.
# The yard light on actors and walls stays independent of this effect.
var mist_detail := 1.0
func hall_mist(at: Vector3, dt: float) -> float:
	mist_detail = move_toward(mist_detail, 0.0 if weather_level >= 2 else 1.0, dt * 2.0)
	if yard_level <= 0.0 or mist_detail <= 0.0: return 0.0
	var border := minf(minf(at.x + 1.51, 6.6 - at.x), minf(at.z + 14.2, 0.5 - at.z))
	return mist_detail * smoothstep(0.0, 1.2, border)

func tick(dt: float, cam: Camera3D, player: Node3D) -> void:
	time += dt; var rs := RenderingServer; rs.global_shader_parameter_set("scene_time", time); var master: Node3D = get_node("../StationMaster")
	walk_in(dt, player, master)
	rs.global_shader_parameter_set("hall_mist", hall_mist(cam.global_position, dt))
	if door_t >= 0.0:
		door_t += dt; var l := Curves.at(Curves.DOOR, door_t)
		if absf(l - door_level) > 0.2: lamp_dipped.emit("door", absf(l - door_level))
		door_level = l
	# bulbs that are switched on catch in fits; switched off, the wire goes on glowing for a moment
	var h := {}
	for n in house:
		var q: Array = house[n]; q[2] += dt; var u: float = q[2]; var was: float = q[1]
		if q[0] > 0.5: q[1] = 1.0 if u > 1.3 else clampf(u * 5.0, 0.0, 1.0) * (0.35 + 0.65 * smoothstep(0.7, 1.2, u)) * (0.25 if sin(u * 41.0 + n.length()) * sin(u * 17.0) > 0.35 and u < 1.05 else 1.0)
		else: q[1] = maxf(q[1] - dt / 0.12, 0.0) if q[1] > 0.02 else 0.0
		if was - q[1] > 0.3 and q[0] > 0.5: lamp_dipped.emit(n, was - q[1])
		h[n] = q[1] * (1.0 - 0.03 * sin(time * 47.0 + n.length()) - 0.06 * smoothstep(0.90, 1.0, sin(time * 2.9 + n.length() * 2.0) * sin(time * 1.3))) if n != "lentera" else q[1] * (0.88 + 0.12 * sin(time * 9.0) * sin(time * 5.3 + 1.0))
	var d := door_level * (1.0 + 0.012 * sin(time * 43.0)); var warm := Color(1.0, 0.70, 0.40).lerp(Color(1.0, 0.36, 0.10), clampf(1.0 - d * 1.5, 0.0, 1.0))
	var h0: float = tube_level[0] * (1.0 - 0.03 * absf(sin(time * 31.0)) - 0.10 * smoothstep(0.93, 1.0, sin(time * 5.3 + 1.0) * sin(time * 1.7 + 0.4))); var h1: float = tube_level[1] * (0.85 - 0.5 * smoothstep(0.90, 0.99, sin(time * 9.1) * sin(time * 2.3 + 2.0)))
	glow.door_lamp_bulb.set_shader_parameter("energy", 34.0 * pow(maxf(d, 0.0), 0.8)); glow.door_lamp_bulb.set_shader_parameter("colour", warm.lerp(Color(1, 0.8, 0.5), 0.35 * d)); glow.tube_glow_0.set_shader_parameter("energy", 9.0 * h0); glow.tube_glow_1.set_shader_parameter("energy", 6.0 * h1); glow.post_bulb.set_shader_parameter("energy", 60.0 * yard_level)
	halo.Door.set_shader_parameter("energy", 0.24 * pow(maxf(d, 0.0), 0.6)); halo.TubeNear.set_shader_parameter("energy", 0.16 * h0); halo.TubeFar.set_shader_parameter("energy", 0.13 * h1); halo.Post.set_shader_parameter("energy", 0.75 * yard_level)
	for n in BULBS:
		var colour := house_colour(n, h[n])
		for b in BULBS[n]:
			glow["bola_" + b].set_shader_parameter("energy", (30.0 if n != "lentera" else 9.0) * h[n])
			glow["bola_" + b].set_shader_parameter("colour", colour)
			halo["L_" + b].set_shader_parameter("energy", (0.15 if n != "lentera" else 0.42) * h[n])
	used_to_dark = lerpf(used_to_dark, 1.0 - yard_level, 1.0 - exp(-dt * 0.35)) if yard_level < 0.5 else maxf(used_to_dark - dt * 2.0, 0.0); var sky := Vector4(0.0085, 0.0125, 0.0190, 0.0) * (1.0 + 1.6 * used_to_dark * (1.0 - morning)) + Vector4(0.36, 0.47, 0.64, 0.0) * morning * morning; rs.global_shader_parameter_set("dawn", Vector4(0.022 * morning, 0.030 * morning, 0.043 * morning, 1.0 if morning > 0.3 else 0.0)); var yard := rgb(Color(0.68, 0.85, 1.0), 96.0 * yard_level); var tubes := rgb(Color(0.83, 0.97, 0.98), 6.9 * (0.5 * h0 + 0.5 * h1)); var into := yard * 0.80 + tubes * 1.9 * 0.27      # what of it reaches the rooms
	var one := func(n: String, k: float) -> Vector4: return rgb(house_colour(n, h[n]), k * h[n])
	rs.global_shader_parameter_set("lamps_ext", Projection(rgb(warm, 9.0 * d), tubes, yard, sky)); rs.global_shader_parameter_set("lamps_int", Projection(rgb(warm, 9.0 * d), one.call("hall", 6.0), yard, sky))
	rs.global_shader_parameter_set("lamps_wing", Projection(one.call("lorong", 13.0), one.call("kantor", 8.5), into, sky)); rs.global_shader_parameter_set("lamps_shed", Projection(one.call("gudang", 13.0), one.call("hall", 6.0), yard, sky)); rs.global_shader_parameter_set("lamps_car", Projection(one.call("lentera", 7.0), Vector4.ZERO, yard, sky))
	glow.bola_jalan.set_shader_parameter("energy", 26.0 * d); halo.L_jalan.set_shader_parameter("energy", 0.29 * pow(maxf(d, 0.0), 0.6))
	swing_doors(dt)
	engine = lerpf(engine, engine_to, 1.0 - exp(-dt * 0.9)); engine_turn = fposmod(engine_turn + engine * 26.0 * dt, TAU); prop("roda").rotation.x = engine_turn
	if train_on > 0.0:
		train_z -= train_v * dt; prop("kereta_loko").position.z = train_z; for i in 3: prop(["kereta_gerbong", "kereta_gerbong_2", "kereta_gerbong_3"][i]).position.z = train_z + 14.4 + i * 15.7
		running(cam)
	light_and_shadow(player, master); rooms(cam)
func running(cam: Camera3D) -> void:
	glow.jendela_kereta.set_shader_parameter("colour", Color(1.0, 0.76, 0.45)); glow.jendela_kereta.set_shader_parameter("energy", 1.15 * (0.94 + 0.06 * sin(time * 23.0))); var front := smoothstep(-6.0, 2.0, train_z - cam.global_position.z); for i in 2: flare[i].global_position = Vector3(-4.35, [2.66, 0.95][i], train_z + 0.15); flare[i].material_override.set_shader_parameter("energy", [1.7, 1.0][i] * front); RenderingServer.global_shader_parameter_set("train", Vector4(train_z, 0.0, 42.0, 3.4))
# ---- rooms nobody can see from here are not drawn
func rooms(cam: Camera3D) -> void:
	var c := cam.global_position; var f := -cam.global_basis.z; var z := place_of(c); var out := z in ["peron", "rel"]
	hall.visible = (z == "peron" and (c.z < 1.0 or f.z < 0.2)) or z in ["hall", "shed", "rel"] or (z == "wing" and c.z < 0.5)
	$Station/Wing.visible = z == "wing" or (z == "peron" and f.x > -0.45) or (z == "hall" and is_open("pintu_hall")); $Station/Shed.visible = z == "shed" or (z == "hall" and f.z < 0.55)
	$Station/Car.visible = out and f.x < 0.55 or z == "car"; $Station/Yard.visible = z != "shed"; $Station/Peron.visible = z != "shed" or f.z > 0.0
	for n in [["pintu_loket", "Wing"], ["pintu_kantor", "Wing"], ["gagang", "Wing"], ["tuas", "Wing"], ["roda", "Shed"], ["engkol", "Shed"], ["pintu_gerbong", "Car"]]: prop(n[0]).visible = get_node("Station/" + n[1]).visible
	prop("pintu_hall").visible = hall.visible or $Station/Wing.visible
