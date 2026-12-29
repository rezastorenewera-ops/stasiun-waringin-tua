extends Node3D
## What every world of the light picture shares (station, train, river): the people in the baked air, doors, the flashlight with its shadow map.
const WORLD_DIR := "res://lite/shaders/"; @export var world := 0      # which variant of the shaders the people wear here: 0 station, 1 train, 2 river
signal lamp_dipped(which: String, amount: float)
const Curves = preload("res://core/curves.gd")
const FAR := 24.0                 # reach of the flashlight's shadow map, as in torch.gdshaderinc
@export var ground: Array = []    # [x0, y0, x1, y1, height at x0, height at x1] in the model's axes (y = -z); the first that fits counts
@export var sheets: Array = []    # loose iron he walks over: [x, y, angle, half length, half width, and the plane it lies in: a x + b y + c], the same axes
@export var lamps_at: Dictionary = {}; @export var places: Dictionary = {}; @export var doors: Dictionary = {}
@onready var pane: SubViewport = $TorchMap
@onready var eye: Camera3D = $TorchMap/TorchEye
@onready var blobs := [$Blob, $BlobMaster]
var time := 0.0
var door_t := -1.0                # running through the failure of the door lamp, else -1
var door_level := 1.0; var yard_level := 1.0
var glow := {}; var halo := {}
var lens_shape: Projection
var feet: Array[int] = []
var bones: ImageTexture; var bone_data := PackedFloat32Array(); var binds: Array[Transform3D] = []
var swing := {}                   # door -> [now 0..1, wanted, seconds the way takes]
var folk := []                    # who is lit by the air of a place: [materials, place now, place before, share of the new one]
func brightness(b: float) -> void: RenderingServer.global_shader_parameter_set("exposure", 1.8 * b)
func rgb(c: Color, k: float) -> Vector4: var l := c.srgb_to_linear(); return Vector4(l.r * k, l.g * k, l.b * k, 0.0)
func prop(n: String) -> Node3D: return get_node("Props/" + n)
func map_into(x: ShaderMaterial) -> void: if x.shader.code.contains("world.gdshaderinc") or x.shader.code.contains("character.gdshaderinc"): x.set_shader_parameter("torch_map", pane.get_texture())
func meet(who: Node3D) -> void:      # the people carry materials of their own
	var own := {}
	for m in who.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var x = m.mesh.surface_get_material(s)
			if x is ShaderMaterial: dress(x); map_into(x); x.set_shader_parameter("bones", bones); if x.shader.code.contains("character.gdshaderinc"): own[x] = true
	folk.append([own.keys(), "", "", 1.0])
func carry(skel: Skeleton3D) -> void:      # where every bone has taken its part of the body: three rows a bone, read by the shaders
	var n := binds.size()
	for i in n:
		var t := skel.get_bone_global_pose(i) * binds[i]
		for r in 3: var k := (r * n + i) * 4; bone_data[k] = t.basis.x[r]; bone_data[k + 1] = t.basis.y[r]; bone_data[k + 2] = t.basis.z[r]; bone_data[k + 3] = t.origin[r]
	var im := Image.create_from_data(n, 3, false, Image.FORMAT_RGBAF, bone_data.to_byte_array())
	if bones == null: bones = ImageTexture.create_from_image(im)
	else: bones.update(im)
func on_sheet(p: Vector3, more := 0.0) -> float:      # height of the iron under a point, 0 beside it
	for s in sheets:
		var d := Vector2(p.x - s[0], -p.z - s[1]).rotated(-s[2]); if absf(d.x) < s[3] + more and absf(d.y) < s[4] + more and absf(p.y) < 0.4: return maxf(s[5] * p.x - s[6] * p.z + s[7], 0.012)
	return 0.0
func height(p: Vector3) -> float:
	if not sheets.is_empty(): var up := on_sheet(p); if up > 0.0: return up
	for g in ground: if p.x >= g[0] and p.x <= g[2] and -p.z >= g[1] and -p.z <= g[3]: return lerpf(g[4], g[5], (p.x - g[0]) / maxf(g[2] - g[0], 0.01))
	return 0.0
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
func open(n: String, seconds := 1.6, wanted := 1.0) -> void:
	for k in swing: if k == n or (k.begins_with(n) and k.trim_prefix(n) in ["_0", "_1", "_kiri", "_kanan"]): swing[k][1] = wanted; swing[k][2] = seconds
	if has_node("Bar_" + n): get_node("Bar_" + n + "/Wall0").set_deferred("disabled", wanted > 0.5)
func set_open(n: String, k := 1.0) -> void:
	open(n, 0.0001, k); for d in swing: if swing[d][1] != swing[d][0]: swing[d][0] = swing[d][1]; turn_door(d)
func is_open(n: String) -> bool: return swing.keys().any(func(k: String) -> bool: return k.begins_with(n) and swing[k][1] > 0.5)
func turn_door(n: String) -> void:
	var a: Vector2 = doors[n]
	var door := prop(n)
	door.rotation_degrees.y = lerpf(a.x, a.y, Curves.smooth(swing[n][0]))
	# Movement can query the doorway again before the next physics frame.
	# Keep its StaticBody3D at the same angle as the visible leaf.
	var leaf := door.get_node_or_null("Leaf") as StaticBody3D
	if leaf: leaf.force_update_transform()
func dress(x: ShaderMaterial) -> void:      # the same people walk through every world: give them the shaders of this one
	var f: String = x.shader.resource_path.get_file(); var want: String = WORLD_DIR + ("w%d/" % world if world > 0 else "") + f; if x.shader.resource_path != want and ResourceLoader.exists(want): x.shader = load(want)
const Options = preload("res://core/settings.gd")
var weather_level := -1
var shadow_size := Vector2i.ZERO

func weather_budget() -> void:
	var level := 0
	if Options.touch and Options.steady:
		if Options.ease <= 0.61: level = 2
		elif Options.ease <= 0.77: level = 1
	if level == weather_level: return
	weather_level = level
	if shadow_size == Vector2i.ZERO: shadow_size = pane.size
	pane.size = Vector2i(Vector2(shadow_size) * [1.0,0.75,0.625][level])
	# The rain buffer is randomly seeded, unlike the door drips. Keep
	# every fixed drip and retain the layer closest to the player.
	var rain := get_node_or_null("Rain/Streaks") as MultiMeshInstance3D
	if not rain: rain = get_node_or_null("Rain") as MultiMeshInstance3D
	if rain:
		var mesh := rain.multimesh
		mesh.visible_instance_count = -1 if level == 0 else roundi(mesh.instance_count * (0.75 if level == 1 else 0.54))

func walk_in(dt: float, player: Node3D, master: Node3D) -> void:
	weather_budget()
	if feet.is_empty():
		var skin: Skin = load("res://assets/explorer_skin.res"); for i in skin.get_bind_count(): binds.append(skin.get_bind_pose(i))
		bone_data.resize(binds.size() * 12); carry(player.skel); meet(player); meet(master)
		for n in ["foot.L", "foot.R"]: feet.append(player.skel.find_bone(n))
	carry(player.skel); breathe(folk[0], player.global_position, dt); breathe(folk[1], master.global_position, dt)
func swing_doors(dt: float) -> void:
	for n in swing:
		var s: Array = swing[n]; if s[0] != s[1]: s[0] = move_toward(s[0], s[1], dt / s[2]); turn_door(n)
func light_and_shadow(player: Node3D, master: Node3D) -> void:
	# the flashlight, and what stands in its way
	var rs := RenderingServer; var lens: Transform3D = player.lens(); var on: float = player.brightness(); var t: SpotLight3D = player.torch; rs.global_shader_parameter_set("torch_beam", rgb(t.light_color, t.light_energy * 1.1)); rs.global_shader_parameter_set("torch_at", lens.origin); rs.global_shader_parameter_set("torch_dir", -lens.basis.z.normalized())
	pane.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on > 0.0 else SubViewport.UPDATE_DISABLED
	if on > 0.0: eye.global_transform = lens.orthonormalized(); rs.global_shader_parameter_set("torch_mat", lens_shape * Projection(eye.global_transform.affine_inverse()))
	rs.global_shader_parameter_set("torch_bounce", Vector4(player.beam_hit.x, player.beam_hit.y, player.beam_hit.z, 1.6 * on))
	blobs[0].global_position = player.global_position + Vector3.UP * 0.008; var f: Array[Vector3] = []; for b in feet: f.append(player.skel.global_transform * player.skel.get_bone_global_pose(b).origin - player.global_position)
	blobs[0].set_instance_shader_parameter("feet", Vector4(f[0].x, f[0].z, f[1].x, f[1].z)); blobs[1].visible = master.visible; blobs[1].global_position = master.global_position + Vector3.UP * 0.008
func place_of(_p: Vector3) -> String: return ""
