extends Node3D
## The station of the light picture. Same lamps, same timing as world/station.gd, but every colour goes straight to the baked light.
## Also everything in it that moves or can be switched: doors, the house lamps, the generator, the train.
signal lamp_dipped(which: String, amount: float)
const Curves = preload("res://core/curves.gd")
const FAR := 24.0                 # reach of the flashlight's shadow map, as in torch.gdshaderinc
@export var ground: Array = []    # [x0, y0, x1, y1, height at x0, height at x1] in the model's axes (y = -z); the first that fits counts
@export var lamps_at: Dictionary = {}; @export var places: Dictionary = {}; @export var doors: Dictionary = {}
@onready var pane: SubViewport = $TorchMap
@onready var eye: Camera3D = $TorchMap/TorchEye
@onready var hall: Node3D = $Station/Hall
@onready var blobs := [$Blob, $BlobMaster]
var time := 0.0
var door_t := -1.0                # running through the failure of the door lamp, else -1
var door_level := 1.0
var tube_level := [1.0, 1.0]
var yard_level := 1.0
var glow := {}; var halo := {}
var lens_shape: Projection
var feet: Array[int] = []
var bones: ImageTexture; var bone_data := PackedFloat32Array(); var binds: Array[Transform3D] = []
# ---- house lamps: name -> [wanted, now, seconds since it was switched]
var house := {"lorong": [0.0, 0.0, 9.0], "kantor": [0.0, 0.0, 9.0], "gudang": [0.0, 0.0, 9.0], "hall": [0.0, 0.0, 9.0], "lentera": [0.0, 0.0, 9.0]}
const BULBS := {"lorong": ["lorong1", "lorong2"], "kantor": ["loket", "kantor"], "gudang": ["gudang"], "hall": ["hall1", "hall2"], "lentera": ["lentera"]}
var swing := {}                   # door -> [now 0..1, wanted, seconds the way takes]
var engine := 0.0; var engine_turn := 0.0; var engine_to := 0.0
var train_z := 200.0; var train_v := 0.0; var train_on := 0.0
var folk := []                    # who is lit by the air of a place: [materials, place now, place before, share of the new one]
func brightness(b: float) -> void: RenderingServer.global_shader_parameter_set("exposure", 1.8 * b)
func rgb(c: Color, k: float) -> Vector4: var l := c.srgb_to_linear(); return Vector4(l.r * k, l.g * k, l.b * k, 0.0)
func prop(n: String) -> Node3D: return get_node("Props/" + n)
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
	prop("tuas").rotation_degrees.x = 16.0; for n in BULBS: for b in BULBS[n]: glow["bola_" + b].set_shader_parameter("colour", Color(1.0, 0.72, 0.42))
func map_into(x: ShaderMaterial) -> void: if x.shader.code.contains("world.gdshaderinc") or x.shader.code.contains("character.gdshaderinc"): x.set_shader_parameter("torch_map", pane.get_texture())
func meet(who: Node3D) -> void:      # the people carry materials of their own
	var own := {}
	for m in who.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var x = m.mesh.surface_get_material(s)
			if x is ShaderMaterial: map_into(x); x.set_shader_parameter("bones", bones); if x.shader.code.contains("character.gdshaderinc"): own[x] = true
	folk.append([own.keys(), "", "", 1.0])
func carry(skel: Skeleton3D) -> void:      # where every bone has taken its part of the body: three rows a bone, read by the shaders
	var n := binds.size()
	for i in n:
		var t := skel.get_bone_global_pose(i) * binds[i]
		for r in 3: var k := (r * n + i) * 4; bone_data[k] = t.basis.x[r]; bone_data[k + 1] = t.basis.y[r]; bone_data[k + 2] = t.basis.z[r]; bone_data[k + 3] = t.origin[r]
	var im := Image.create_from_data(n, 3, false, Image.FORMAT_RGBAF, bone_data.to_byte_array())
	if bones == null: bones = ImageTexture.create_from_image(im)
	else: bones.update(im)
# ---- where things are
func height(p: Vector3) -> float:
	for g in ground: if p.x >= g[0] and p.x <= g[2] and -p.z >= g[1] and -p.z <= g[3]: return lerpf(g[4], g[5], (p.x - g[0]) / maxf(g[2] - g[0], 0.01))
	return 0.0
func place_of(p: Vector3) -> String:
	if p.x < -2.45: return "car" if p.x < -6.58 and p.x > -9.3 and p.z < -1.2 and p.z > -18.7 else "rel"
	if (p.x > 3.52 and p.z > -2.3) or p.x > 6.72: return "wing"
	return "shed" if p.z < -14.32 else "hall" if p.z < -2.3 and p.x > -1.6 else "peron" if p.z > -2.3 else "rel"
func breathe(f: Array, p: Vector3, dt: float) -> void:      # change over to the light of the room somebody has walked into
	var z := place_of(p)
	if z != f[1]: f[2] = f[1] if f[1] != "" else z; f[1] = z; f[3] = 0.0 if dt > 0.0 else 1.0
	elif f[3] >= 1.0: return
	else: f[3] = minf(f[3] + dt / 0.4, 1.0)
	var a: Dictionary = places[f[2]]; var b: Dictionary = places[f[1]]
	for m in f[0]:
		if f[3] == 0.0 or dt <= 0.0 or f[3] >= 1.0:
			for k in ["air_", "lo_", "hi_", "zone_"]: m.set_shader_parameter(k + "a", a[k + "a"]); m.set_shader_parameter(k + "b", b[k + "a"])
		m.set_shader_parameter("zone_k", f[3])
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
func open(n: String, seconds := 1.6, wanted := 1.0) -> void:
	for k in swing: if k == n or (k.begins_with(n) and k.trim_prefix(n) in ["_0", "_1", "_kiri", "_kanan"]): swing[k][1] = wanted; swing[k][2] = seconds
	if has_node("Bar_" + n): get_node("Bar_" + n + "/Wall0").set_deferred("disabled", wanted > 0.5)
func set_open(n: String, k := 1.0) -> void:
	open(n, 0.0001, k); for d in swing: if swing[d][1] != swing[d][0]: swing[d][0] = swing[d][1]; turn_door(d)
func is_open(n: String) -> bool: return swing.keys().any(func(k: String) -> bool: return k.begins_with(n) and swing[k][1] > 0.5)
func turn_door(n: String) -> void: var a: Vector2 = doors[n]; prop(n).rotation_degrees.y = lerpf(a.x, a.y, Curves.smooth(swing[n][0]))
func rush(z: float, v: float) -> void:      # the last train
	train_z = z; train_v = v; train_on = 1.0
	if flare.is_empty():      # its lamps in the rain
		for i in 2: var h: MeshInstance3D = $Halos/Post.duplicate(); h.material_override = h.material_override.duplicate(); h.material_override.set_shader_parameter("colour", Vector3(1.0, 0.88, 0.66)); h.material_override.set_shader_parameter("size", [15.0, 7.0][i]); h.custom_aabb = AABB(Vector3.ONE * -8.0, Vector3.ONE * 16.0); $Halos.add_child(h); flare.append(h)
	for n in ["kereta_loko", "kereta_gerbong", "kereta_gerbong_2", "kereta_gerbong_3"]: prop(n).visible = true
func darken(on: bool) -> void: yard_level = 0.0 if on else 1.0; tube_level = [0.0, 0.0] if on else [1.0, 1.0]; if on: door_t = -1.0; door_level = 0.0
func signal_green(on: bool) -> void: var c := Color(0.10, 1.0, 0.45) if on else Color(1.0, 0.05, 0.03); glow.signal_lens.set_shader_parameter("colour", c); halo.Signal.set_shader_parameter("colour", Vector3(0.08, 1.0, 0.42) if on else Vector3(1.0, 0.06, 0.03))
var flare: Array[MeshInstance3D] = []
var used_to_dark := 0.0      # eyes open up when every lamp is out
func train_gone() -> bool: return train_on > 0.0 and train_z < -110.0
func tick(dt: float, cam: Camera3D, player: Node3D) -> void:
	time += dt; var rs := RenderingServer; rs.global_shader_parameter_set("scene_time", time); var master: Node3D = get_node("../StationMaster")
	if feet.is_empty():
		var skin: Skin = load("res://assets/explorer_skin.res"); for i in skin.get_bind_count(): binds.append(skin.get_bind_pose(i))
		bone_data.resize(binds.size() * 12); carry(player.skel); meet(player); meet(master)
		for n in ["foot.L", "foot.R"]: feet.append(player.skel.find_bone(n))
	carry(player.skel); breathe(folk[0], player.global_position, dt); breathe(folk[1], master.global_position, dt)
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
	var d := door_level * (1.0 + 0.012 * sin(time * 43.0)); var warm := Color(1.0, 0.63, 0.30).lerp(Color(1.0, 0.36, 0.10), clampf(1.0 - d * 1.5, 0.0, 1.0)); var bulb := func(k: float) -> Color: return Color(1.0, 0.72, 0.42).lerp(Color(1.0, 0.40, 0.12), clampf(1.0 - k * 1.3, 0.0, 1.0))
	var h0: float = tube_level[0] * (1.0 - 0.03 * absf(sin(time * 31.0)) - 0.10 * smoothstep(0.93, 1.0, sin(time * 5.3 + 1.0) * sin(time * 1.7 + 0.4))); var h1: float = tube_level[1] * (0.85 - 0.5 * smoothstep(0.90, 0.99, sin(time * 9.1) * sin(time * 2.3 + 2.0)))
	glow.door_lamp_bulb.set_shader_parameter("energy", 34.0 * pow(maxf(d, 0.0), 0.8)); glow.door_lamp_bulb.set_shader_parameter("colour", warm.lerp(Color(1, 0.8, 0.5), 0.35 * d)); glow.tube_glow_0.set_shader_parameter("energy", 9.0 * h0); glow.tube_glow_1.set_shader_parameter("energy", 6.0 * h1); glow.post_bulb.set_shader_parameter("energy", 60.0 * yard_level)
	halo.Door.set_shader_parameter("energy", 0.24 * pow(maxf(d, 0.0), 0.6)); halo.TubeNear.set_shader_parameter("energy", 0.32 * h0); halo.TubeFar.set_shader_parameter("energy", 0.28 * h1); halo.Post.set_shader_parameter("energy", 0.75 * yard_level)
	for n in BULBS: for b in BULBS[n]: glow["bola_" + b].set_shader_parameter("energy", (30.0 if n != "lentera" else 9.0) * h[n]); glow["bola_" + b].set_shader_parameter("colour", bulb.call(h[n])); halo["L_" + b].set_shader_parameter("energy", (0.34 if n != "lentera" else 0.42) * h[n])
	used_to_dark = lerpf(used_to_dark, 1.0 - yard_level, 1.0 - exp(-dt * 0.35)) if yard_level < 0.5 else maxf(used_to_dark - dt * 2.0, 0.0); var sky := Vector4(0.0085, 0.0125, 0.0190, 0.0) * (1.0 + 1.6 * used_to_dark); var yard := rgb(Color(0.72, 0.86, 1.0), 90.0 * yard_level); var tubes := rgb(Color(0.90, 1.0, 0.88), 11.0 * (0.5 * h0 + 0.5 * h1)); var into := yard * 0.80 + tubes * 1.9 * 0.27      # what of it reaches the rooms
	var one := func(n: String, k: float) -> Vector4: return rgb(bulb.call(h[n]), k * h[n])
	rs.global_shader_parameter_set("lamps_ext", Projection(rgb(warm, 13.5 * d), tubes, yard, sky)); rs.global_shader_parameter_set("lamps_int", Projection(rgb(warm, 13.5 * d), one.call("hall", 22.0), yard, sky))
	rs.global_shader_parameter_set("lamps_wing", Projection(one.call("lorong", 13.0), one.call("kantor", 24.0), into, sky)); rs.global_shader_parameter_set("lamps_shed", Projection(one.call("gudang", 13.0), one.call("hall", 22.0), yard, sky)); rs.global_shader_parameter_set("lamps_car", Projection(one.call("lentera", 7.0), Vector4.ZERO, yard, sky))
	glow.bola_jalan.set_shader_parameter("energy", 26.0 * d); halo.L_jalan.set_shader_parameter("energy", 0.55 * pow(maxf(d, 0.0), 0.6))
	for n in swing:
		var s: Array = swing[n]; if s[0] != s[1]: s[0] = move_toward(s[0], s[1], dt / s[2]); turn_door(n)
	engine = lerpf(engine, engine_to, 1.0 - exp(-dt * 0.9)); engine_turn = fposmod(engine_turn + engine * 26.0 * dt, TAU); prop("roda").rotation.x = engine_turn
	if train_on > 0.0:
		train_z -= train_v * dt; prop("kereta_loko").position.z = train_z; for i in 3: prop(["kereta_gerbong", "kereta_gerbong_2", "kereta_gerbong_3"][i]).position.z = train_z + 14.4 + i * 15.7
		glow.jendela_kereta.set_shader_parameter("colour", Color(1.0, 0.76, 0.45)); glow.jendela_kereta.set_shader_parameter("energy", 1.15 * (0.94 + 0.06 * sin(time * 23.0))); var front := smoothstep(-6.0, 2.0, train_z - cam.global_position.z); for i in 2: flare[i].global_position = Vector3(-4.35, [2.66, 0.95][i], train_z + 0.15); flare[i].material_override.set_shader_parameter("energy", [1.7, 1.0][i] * front); rs.global_shader_parameter_set("train", Vector4(train_z, 0.0, 42.0, 3.4))
	# the flashlight, and what stands in its way
	var lens: Transform3D = player.lens(); var on: float = player.brightness(); var t: SpotLight3D = player.torch; rs.global_shader_parameter_set("torch_beam", rgb(t.light_color, t.light_energy * 1.1)); rs.global_shader_parameter_set("torch_at", lens.origin); rs.global_shader_parameter_set("torch_dir", -lens.basis.z.normalized())
	pane.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on > 0.0 else SubViewport.UPDATE_DISABLED
	if on > 0.0: eye.global_transform = lens.orthonormalized(); rs.global_shader_parameter_set("torch_mat", lens_shape * Projection(eye.global_transform.affine_inverse()))
	rs.global_shader_parameter_set("torch_bounce", Vector4(player.beam_hit.x, player.beam_hit.y, player.beam_hit.z, 1.6 * on))
	rooms(cam); blobs[0].global_position = player.global_position + Vector3.UP * 0.008; var f: Array[Vector3] = []; for b in feet: f.append(player.skel.global_transform * player.skel.get_bone_global_pose(b).origin - player.global_position)
	blobs[0].set_instance_shader_parameter("feet", Vector4(f[0].x, f[0].z, f[1].x, f[1].z)); blobs[1].visible = master.visible; blobs[1].global_position = master.global_position + Vector3.UP * 0.008
# ---- rooms nobody can see from here are not drawn
func rooms(cam: Camera3D) -> void:
	var c := cam.global_position; var f := -cam.global_basis.z; var z := place_of(c); var out := z in ["peron", "rel"]
	hall.visible = (z == "peron" and (c.z < 1.0 or f.z < 0.2)) or z in ["hall", "shed", "rel"] or (z == "wing" and c.z < 0.5)
	$Station/Wing.visible = z == "wing" or (z == "peron" and f.x > -0.45) or (z == "hall" and is_open("pintu_hall")); $Station/Shed.visible = z == "shed" or (z == "hall" and f.z < 0.55)
	$Station/Car.visible = out and f.x < 0.55 or z == "car"; $Station/Yard.visible = z != "shed"; $Station/Peron.visible = z != "shed" or f.z > 0.0
	for n in [["pintu_loket", "Wing"], ["pintu_kantor", "Wing"], ["gagang", "Wing"], ["tuas", "Wing"], ["roda", "Shed"], ["engkol", "Shed"], ["pintu_gerbong", "Car"]]: prop(n[0]).visible = get_node("Station/" + n[1]).visible
	prop("pintu_hall").visible = hall.visible or $Station/Wing.visible
