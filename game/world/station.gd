extends Node3D
## The station's lamps, rain clock and wet-floor mirror. Colours and energies are the film's.
signal lamp_dipped(which: String, amount: float)
const Curves = preload("res://core/curves.gd")
@onready var door: SpotLight3D = $Lights/DoorLamp
@onready var tubes := [$Lights/TubeNear, $Lights/TubeFar]
@onready var post: SpotLight3D = $Lights/PostLamp
@onready var bounce: OmniLight3D = $Lights/TorchBounce
@onready var pane: SubViewport = $FloorMirror
@onready var mirror: Camera3D = $FloorMirror/MirrorCamera
@onready var grade: ShaderMaterial = $Finish/Grade.material
var time := 0.0
var mirror_scale := 0.5
var door_t := -1.0                # running through the failure of the door lamp, else -1
var door_level := 1.0
var tube_level := [1.0, 1.0]
var base := {}
var glow_door: ShaderMaterial; var glow_a: ShaderMaterial; var glow_b: ShaderMaterial
var frame := 0
func brightness(b: float) -> void: ($WorldEnvironment.environment as Environment).tonemap_exposure = 1.8 * b
func detail(q: int) -> void:      # 0 = the film, 3 = the least that still looks like it
	mirror_scale = [0.5, 0.5, 0.40, 0.25][q]; ($WorldEnvironment.environment as Environment).ssil_enabled = q < 3
	for m in $Atmosphere.find_children("*", "MultiMeshInstance3D", true, false): m.multimesh.visible_instance_count = -1 if q < 3 else int(m.multimesh.instance_count * 0.6)
	var a: CameraAttributesPractical = get_node("../Camera3D").attributes; a.dof_blur_far_enabled = q < 3
func rgb(c: Color, k: float) -> Vector4: var l := c.srgb_to_linear(); return Vector4(l.r * k, l.g * k, l.b * k, 0.0)
func _ready() -> void:
	base = {"door": door.light_energy, "t0": tubes[0].light_energy, "t1": tubes[1].light_energy, "ps": post.light_specular, "ts": tubes[1].light_specular}
	glow_door = $Station/Dynamic/door_lamp_bulb.mesh.surface_get_material(0); glow_a = $Station/Dynamic/tube_glow_0.mesh.surface_get_material(0); glow_b = $Station/Dynamic/tube_glow_1.mesh.surface_get_material(0)
	var tex := pane.get_texture()
	for g in ["Static", "Interior"]:
		for mi in $Station.get_node(g).get_children():
			for s in mi.mesh.get_surface_count():
				var m: Material = mi.mesh.surface_get_material(s)
				if m is ShaderMaterial and m.shader.resource_path.contains("world_floor"): m.set_shader_parameter("planar", tex); m.set_shader_parameter("has_planar", 1.0)
func fail_door() -> void: if door_t < 0.0: door_t = Curves.DOOR[0][0]
func tick(dt: float, cam: Camera3D, player: Node3D) -> void:
	time += dt; frame += 1; var rs := RenderingServer; rs.global_shader_parameter_set("scene_time", time); rs.global_shader_parameter_set("frame_seed", float(frame % 64)); grade.set_shader_parameter("seed", float(frame % 97))
	if door_t >= 0.0:
		door_t += dt; var l := Curves.at(Curves.DOOR, door_t)
		if absf(l - door_level) > 0.2: lamp_dipped.emit("door", absf(l - door_level))
		door_level = l
	var d := door_level * (1.0 + 0.012 * sin(time * 43.0)); door.light_energy = base.door * d; var warm := Color(1.0, 0.63, 0.30).lerp(Color(1.0, 0.36, 0.10), clampf(1.0 - d * 1.5, 0.0, 1.0)); door.light_color = warm; door.visible = d > 0.004
	glow_door.set_shader_parameter("energy", 34.0 * pow(maxf(d, 0.0), 0.8)); glow_door.set_shader_parameter("colour", warm.lerp(Color(1, 0.8, 0.5), 0.35 * d))
	var h0: float = tube_level[0] * (1.0 - 0.03 * absf(sin(time * 31.0)) - 0.10 * smoothstep(0.93, 1.0, sin(time * 5.3 + 1.0) * sin(time * 1.7 + 0.4))); var h1: float = tube_level[1] * (0.85 - 0.5 * smoothstep(0.90, 0.99, sin(time * 9.1) * sin(time * 2.3 + 2.0)))
	tubes[0].light_energy = base.t0 * h0; tubes[1].light_energy = base.t1 * h1; glow_a.set_shader_parameter("energy", 9.0 * h0); glow_b.set_shader_parameter("energy", 6.0 * h1)
	rs.global_shader_parameter_set("gi_door", rgb(warm, base.door * d)); rs.global_shader_parameter_set("gi_tube", rgb(tubes[0].light_color, 6.0 * h0)); rs.global_shader_parameter_set("gi_post", rgb(post.light_color, 90.0)); rs.global_shader_parameter_set("gi_sky", Vector4(0.0085, 0.0125, 0.0190, 0.0))
	# close to the lamps at the south end, their glints in the puddles are held back
	var gl := 1.0 - Curves.smooth((cam.global_position.z - 8.4) / 2.1); post.light_specular = base.ps * lerpf(0.42, 1.0, gl); tubes[1].light_specular = base.ts * lerpf(0.28, 1.0, gl)
	bounce.visible = player.torch.visible; bounce.position = player.beam_hit; bounce.light_energy = 1.1 * player.brightness()
	place_mirror(cam)
func place_mirror(cam: Camera3D) -> void:
	var size := Vector2i((Vector2(cam.get_viewport().get_visible_rect().size) * mirror_scale).max(Vector2(64, 36))); if pane.size != size: pane.size = size
	var x := cam.global_transform; var m := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	mirror.global_transform = Transform3D(Basis(m.call(x.basis.x), -m.call(x.basis.y), m.call(x.basis.z)), m.call(x.origin)); mirror.fov = cam.fov
