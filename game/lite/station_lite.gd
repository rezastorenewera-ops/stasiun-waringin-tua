extends Node3D
## The station of the light picture. Same lamps, same timing as world/station.gd, but every colour goes straight to the baked light.
signal lamp_dipped(which: String, amount: float)
const Curves = preload("res://core/curves.gd")
const FAR := 24.0                 # reach of the flashlight's shadow map, as in torch.gdshaderinc
@onready var pane: SubViewport = $TorchMap
@onready var eye: Camera3D = $TorchMap/TorchEye
@onready var hall: Node3D = $Station/Hall
@onready var blobs := [$Blob, $BlobMaster]
var time := 0.0
var door_t := -1.0                # running through the failure of the door lamp, else -1
var door_level := 1.0
var tube_level := [1.0, 1.0]
var glow := {}; var halo := {}
var lens_shape: Projection
var feet: Array[int] = []
var bones: ImageTexture; var bone_data := PackedFloat32Array(); var binds: Array[Transform3D] = []
func brightness(b: float) -> void: RenderingServer.global_shader_parameter_set("exposure", 1.8 * b)
func rgb(c: Color, k: float) -> Vector4: var l := c.srgb_to_linear(); return Vector4(l.r * k, l.g * k, l.b * k, 0.0)
func _ready() -> void:
	for k in ["door_lamp_bulb", "tube_glow_0", "tube_glow_1"]: glow[k] = (find_child("*" + k, true, false) as MeshInstance3D).mesh.surface_get_material(0)
	for h in $Halos.get_children(): halo[String(h.name)] = h.material_override
	lens_shape = Projection.create_perspective(eye.fov, 1.0, eye.near, eye.far);
	for m in find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var x: Material = m.mesh.surface_get_material(s)
			if x is ShaderMaterial: map_into(x)
func map_into(x: ShaderMaterial) -> void: if x.shader.code.contains("world.gdshaderinc") or x.shader.code.contains("character.gdshaderinc"): x.set_shader_parameter("torch_map", pane.get_texture())
func meet(who: Node3D) -> void:      # the people carry materials of their own
	for m in who.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			if m.mesh.surface_get_material(s) is ShaderMaterial: map_into(m.mesh.surface_get_material(s)); m.mesh.surface_get_material(s).set_shader_parameter("bones", bones)
func carry(skel: Skeleton3D) -> void:      # where every bone has taken its part of the body: three rows a bone, read by the shaders
	var n := binds.size()
	for i in n:
		var t := skel.get_bone_global_pose(i) * binds[i]
		for r in 3: var k := (r * n + i) * 4; bone_data[k] = t.basis.x[r]; bone_data[k + 1] = t.basis.y[r]; bone_data[k + 2] = t.basis.z[r]; bone_data[k + 3] = t.origin[r]
	var im := Image.create_from_data(n, 3, false, Image.FORMAT_RGBAF, bone_data.to_byte_array())
	if bones == null: bones = ImageTexture.create_from_image(im)
	else: bones.update(im)
func fail_door() -> void: if door_t < 0.0: door_t = Curves.DOOR[0][0]
func tick(dt: float, cam: Camera3D, player: Node3D) -> void:
	time += dt; var rs := RenderingServer; rs.global_shader_parameter_set("scene_time", time)
	if feet.is_empty():
		var skin: Skin = load("res://assets/explorer_skin.res"); for i in skin.get_bind_count(): binds.append(skin.get_bind_pose(i))
		bone_data.resize(binds.size() * 12); carry(player.skel); meet(player); meet(get_node("../StationMaster"))
		for n in ["foot.L", "foot.R"]: feet.append(player.skel.find_bone(n))
	carry(player.skel)
	if door_t >= 0.0:
		door_t += dt; var l := Curves.at(Curves.DOOR, door_t)
		if absf(l - door_level) > 0.2: lamp_dipped.emit("door", absf(l - door_level))
		door_level = l
	var d := door_level * (1.0 + 0.012 * sin(time * 43.0)); var warm := Color(1.0, 0.63, 0.30).lerp(Color(1.0, 0.36, 0.10), clampf(1.0 - d * 1.5, 0.0, 1.0))
	var h0: float = tube_level[0] * (1.0 - 0.03 * absf(sin(time * 31.0)) - 0.10 * smoothstep(0.93, 1.0, sin(time * 5.3 + 1.0) * sin(time * 1.7 + 0.4))); var h1: float = tube_level[1] * (0.85 - 0.5 * smoothstep(0.90, 0.99, sin(time * 9.1) * sin(time * 2.3 + 2.0)))
	glow.door_lamp_bulb.set_shader_parameter("energy", 34.0 * pow(maxf(d, 0.0), 0.8)); glow.door_lamp_bulb.set_shader_parameter("colour", warm.lerp(Color(1, 0.8, 0.5), 0.35 * d)); glow.tube_glow_0.set_shader_parameter("energy", 9.0 * h0); glow.tube_glow_1.set_shader_parameter("energy", 6.0 * h1)
	halo.Door.set_shader_parameter("energy", 0.24 * pow(maxf(d, 0.0), 0.6)); halo.TubeNear.set_shader_parameter("energy", 0.32 * h0); halo.TubeFar.set_shader_parameter("energy", 0.28 * h1)
	var lamps := Projection(rgb(warm, 13.5 * d), rgb(Color(0.90, 1.0, 0.88), 11.0 * (0.5 * h0 + 0.5 * h1)), rgb(Color(0.72, 0.86, 1.0), 90.0), Vector4(0.0085, 0.0125, 0.0190, 0.0)); rs.global_shader_parameter_set("lamps_ext", lamps); lamps[1] *= 2.2; rs.global_shader_parameter_set("lamps_int", lamps)
	# the flashlight, and what stands in its way
	var lens: Transform3D = player.lens(); var on: float = player.brightness(); var t: SpotLight3D = player.torch; rs.global_shader_parameter_set("torch_beam", rgb(t.light_color, t.light_energy * 1.1)); rs.global_shader_parameter_set("torch_at", lens.origin); rs.global_shader_parameter_set("torch_dir", -lens.basis.z.normalized())
	pane.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on > 0.0 else SubViewport.UPDATE_DISABLED
	if on > 0.0: eye.global_transform = lens.orthonormalized(); rs.global_shader_parameter_set("torch_mat", lens_shape * Projection(eye.global_transform.affine_inverse()))
	rs.global_shader_parameter_set("torch_bounce", Vector4(player.beam_hit.x, player.beam_hit.y, player.beam_hit.z, 1.6 * on))
	# nobody sees the hall from the far side of the front wall unless the doorway is in view
	var c := cam.global_position; hall.visible = c.z < 1.0 or cam.global_basis.z.z > -0.2
	blobs[0].global_position = player.global_position + Vector3.UP * 0.008; var f: Array[Vector3] = []; for b in feet: f.append(player.skel.global_transform * player.skel.get_bone_global_pose(b).origin - player.global_position)
	blobs[0].set_instance_shader_parameter("feet", Vector4(f[0].x, f[0].z, f[1].x, f[1].z)); var m: Node3D = get_node("../StationMaster"); blobs[1].visible = m.visible; blobs[1].global_position = m.global_position + Vector3.UP * 0.008
