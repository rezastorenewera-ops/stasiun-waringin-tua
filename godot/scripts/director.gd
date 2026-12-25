extends Node3D
## Runs the 31-second reveal. Everything in the scene is a pure function of `time`, so it plays live, scrubs, and captures identically.
##   live:     open the project and press Play  (R restart, Space pause, C free camera)
##   capture:  godot --path godot -- capture <first> <last> <sub-frames> <folder>
const START := -6.5          # the shot runs from START to END; t = 0 is where the first, twelve-second version began
const END := 24.5
const LEAD := 7.0            # the performance animation starts at t = -LEAD
@export var focus_distance := 4.0
@export var beam_hit := Vector3.ZERO
@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var cam: Camera3D = $Camera3D
@onready var mirror: Camera3D = $FloorMirror/MirrorCamera
@onready var door: SpotLight3D = $Lights/DoorLamp
@onready var tubes := [$Lights/TubeNear, $Lights/TubeFar]
@onready var post: SpotLight3D = $Lights/PostLamp
@onready var torch: SpotLight3D = $Explorer/Skeleton3D/TorchMount/TorchLight
@onready var bounce: OmniLight3D = $Lights/TorchBounce
@onready var spill: OmniLight3D = $Explorer/Skeleton3D/TorchMount/LensSpill
@onready var haze: MeshInstance3D = $Explorer/Skeleton3D/TorchMount/BeamHaze
@onready var master: Node3D = $StationMaster
@onready var master_head: Node3D = $StationMaster/Head
@onready var rain: MultiMeshInstance3D = $Atmosphere/Rain
@onready var drips: MultiMeshInstance3D = $Atmosphere/Drips
@onready var behind: Array[Node] = [$Atmosphere/RainBehind, $Atmosphere/SplashesBehind, $Atmosphere/DripsBehind]      # rain over the stretch walked before t = 0
@onready var falling: Array[Node] = [rain, drips, behind[0], behind[2]]
var time := START
var paused := false
var free_look := false
var jitter := Vector2.ZERO
var was := Transform3D.IDENTITY      # camera one sub-frame ago
var base := {}
var solo: PackedStringArray = []      # look-dev: only these lights
func lit(n: String) -> float: return 1.0 if solo.is_empty() or n in solo else 0.0
var glow_door: ShaderMaterial; var glow_a: ShaderMaterial; var glow_b: ShaderMaterial
const DOOR := [[0.0, 1.0], [5.95, 1.0], [5.99, 0.35], [6.05, 0.92], [6.12, 1.0], [6.38, 1.0], [6.42, 0.18], [6.50, 0.62], [6.55, 0.12], [6.62, 0.85], [6.70, 0.95], [6.78, 0.10], [6.92, 0.07], [7.02, 0.34], [7.08, 0.07], [7.6, 0.05], [8.72, 0.03], [8.76, 0.12], [8.84, 0.025], [10.0, 0.010], [12.5, 0.006], [14.10, 0.006], [14.16, 0.075], [14.22, 0.02], [14.34, 0.10], [14.62, 0.085], [14.68, 0.03], [14.74, 0.11], [15.10, 0.10], [15.16, 0.045], [15.9, 0.03], [16.6, 0.006], [23.0, 0.006], [23.95, 0.004], [24.10, 0.012], [24.5, 0.012]]
# the flashlight's battery after the reveal
const CELL := [[13.05, 1.0], [13.09, 0.45], [13.17, 0.80], [13.22, 1.0], [13.52, 1.0], [13.55, 0.22], [13.61, 0.30], [13.65, 0.95], [13.80, 0.80], [13.86, 0.0], [15.51, 0.0], [15.53, 0.65], [15.57, 0.08], [15.63, 0.10], [15.66, 1.0], [20.58, 1.0], [20.61, 0.30], [20.68, 0.85], [20.74, 0.70], [20.80, 0.0], [21.28, 0.0], [21.30, 0.45], [21.33, 0.12], [21.37, 0.12], [21.40, 0.62], [22.30, 0.55], [22.36, 0.47], [22.44, 0.56], [22.96, 0.52], [23.00, 0.18], [23.07, 0.50], [23.38, 0.46], [23.42, 0.09], [23.50, 0.40], [23.55, 0.33], [23.64, 0.05], [23.72, 0.30], [23.86, 0.17], [24.02, 0.0]]

func curve(k: Array, t: float) -> float:
	for i in range(1, k.size()):
		if t < k[i][0]: return lerpf(k[i - 1][1], k[i][1], clampf((t - k[i - 1][0]) / (k[i][0] - k[i - 1][0]), 0.0, 1.0))
	return k[-1][1]
func ease5(t: float, a: float, b: float) -> float:
	var u := clampf((t - a) / (b - a), 0.0, 1.0); return u * u * u * (10.0 - 15.0 * u + 6.0 * u * u)
func rgb(c: Color, k: float) -> Vector4: var l := c.srgb_to_linear(); return Vector4(l.r * k, l.g * k, l.b * k, 0.0)

func _ready() -> void:
	for o in OS.get_cmdline_user_args():      # look-dev overrides:  Node/Path:property=value
		if "=" in o and ":" in o: var kv := o.split("="); var np := kv[0].split(":"); get_node(np[0]).set_indexed(":".join(np.slice(1)), str_to_var(kv[1]))
		elif o.begins_with("soft="): RenderingServer.positional_soft_shadow_filter_set_quality(int(o.substr(5)))
		elif o.begins_with("scale="): get_viewport().scaling_3d_scale = float(o.substr(6))
	base = {"door": door.light_energy, "t0": tubes[0].light_energy, "t1": tubes[1].light_energy, "torch": torch.light_energy, "ps": post.light_specular, "ts": tubes[1].light_specular}
	glow_door = $Station/Dynamic/door_lamp_bulb.mesh.surface_get_material(0); glow_a = $Station/Dynamic/tube_glow_0.mesh.surface_get_material(0); glow_b = $Station/Dynamic/tube_glow_1.mesh.surface_get_material(0)
	var tex := ($FloorMirror as SubViewport).get_texture()
	for g in ["Static", "Interior"]:
		for mi in $Station.get_node(g).get_children():
			for s in mi.mesh.get_surface_count():
				var m: Material = mi.mesh.surface_get_material(s)
				if m is ShaderMaterial and m.shader.resource_path.contains("world_floor"): m.set_shader_parameter("planar", tex); m.set_shader_parameter("has_planar", 1.0)
	anim.play("performance"); set_time(START)
	var a := OS.get_cmdline_user_args()
	if a.size() >= 5 and a[0] == "capture": capture(int(a[1]), int(a[2]), int(a[3]), a[4])
	elif a.size() >= 3 and a[0] == "stills": stills(a[1], a.slice(2))
	elif a.size() >= 1 and a[0] == "bench": bench()
	elif has_node("Soundtrack"): get_node("Soundtrack").play()

func set_time(t: float) -> void:
	time = t; var rs := RenderingServer; rs.global_shader_parameter_set("scene_time", t); anim.seek(t + LEAD, true)
	# lamps
	var d := curve(DOOR, t) * (1.0 + 0.012 * sin(t * 43.0)); door.light_energy = base.door * d; var warm := Color(1.0, 0.63, 0.30).lerp(Color(1.0, 0.36, 0.10), clampf(1.0 - d * 1.5, 0.0, 1.0)); door.light_color = warm
	glow_door.set_shader_parameter("energy", 34.0 * pow(maxf(d, 0.0), 0.8)); glow_door.set_shader_parameter("colour", warm.lerp(Color(1, 0.8, 0.5), 0.35 * d))
	var h0 := 1.0 - 0.03 * absf(sin(t * 31.0)) - 0.10 * smoothstep(0.93, 1.0, sin(t * 5.3 + 1.0) * sin(t * 1.7 + 0.4)); var h1 := 0.85 - 0.5 * smoothstep(0.90, 0.99, sin(t * 9.1) * sin(t * 2.3 + 2.0))
	tubes[0].light_energy = base.t0 * h0; tubes[1].light_energy = base.t1 * h1; glow_a.set_shader_parameter("energy", 9.0 * h0); glow_b.set_shader_parameter("energy", 6.0 * h1)
	# flashlight: the thumb closes the switch at 7.92 s
	var on := smoothstep(7.915, 7.945, t) * curve(CELL, t); torch.light_color = Color(1.0, 0.70, 0.42).lerp(Color(1.0, 0.95, 0.86), smoothstep(0.0, 0.8, on)); torch.light_energy = base.torch * on; torch.visible = on > 0.0; bounce.visible = torch.visible; spill.visible = torch.visible; haze.visible = torch.visible; bounce.position = beam_hit; bounce.light_energy = 1.1 * on; rs.global_shader_parameter_set("torch_state", Vector4(on, 0, 0, 0))
	rs.global_shader_parameter_set("gi_door", rgb(warm, base.door * d)); rs.global_shader_parameter_set("gi_tube", rgb(tubes[0].light_color, 6.0 * h0)); rs.global_shader_parameter_set("gi_post", rgb(post.light_color, 90.0)); rs.global_shader_parameter_set("gi_sky", Vector4(0.0085, 0.0125, 0.0190, 0.0))
	if not solo.is_empty():
		door.visible = lit("door") > 0.0; tubes[0].visible = lit("tube") > 0.0; tubes[1].visible = lit("tube") > 0.0; post.visible = lit("post") > 0.0; torch.visible = torch.visible and lit("torch") > 0.0; bounce.visible = bounce.visible and lit("bounce") > 0.0
		for k in ["door", "tube", "post", "sky"]:
			if lit("gi_" + k) == 0.0: rs.global_shader_parameter_set("gi_" + k, Vector4.ZERO)
	for n in behind: n.visible = t < 0.0
	# close to the lamps on the way in, their glints in the puddles are held back; fully restored before t = 0
	var gl := ease5(t, -2.4, -0.4); post.light_specular = base.ps * lerpf(0.42, 1.0, gl); tubes[1].light_specular = base.ts * lerpf(0.28, 1.0, gl)
	# the station master hears them; when the light comes back he is gone, and then he is not
	master.visible = t < 14.0 or t > 21.03
	if t < 14.0: master.position = Vector3(0.98, 0, -9.45); master.rotation = Vector3(0, deg_to_rad(-7.0), 0); master_head.rotation = Vector3(0, deg_to_rad(-46.0) * ease5(t, 10.75, 12.15), deg_to_rad(2.0) * ease5(t, 10.75, 12.0))
	else: master.position = Vector3(0.80, 0, -5.30); master.rotation = Vector3(deg_to_rad(0.25) * sin(t * 1.3), deg_to_rad(176.0), deg_to_rad(0.35) * sin(t * 0.9)); master_head.rotation = Vector3(deg_to_rad(lerpf(-11.0, -4.0, ease5(t, 21.9, 23.3))), 0, deg_to_rad(9.0) * ease5(t, 22.0, 23.5))
	# lens
	var at: CameraAttributesPractical = cam.attributes; at.dof_blur_far_distance = focus_distance * 1.25 + 0.6; at.dof_blur_far_transition = focus_distance * 3.2; at.dof_blur_near_distance = maxf(focus_distance * 0.55, 0.3); at.dof_blur_near_transition = focus_distance * 0.42
	var plain := cam.global_transform
	if jitter != Vector2.ZERO: cam.rotate_object_local(Vector3.UP, jitter.x); cam.rotate_object_local(Vector3.RIGHT, jitter.y)
	if jitter != Vector2.ZERO:
		for n in falling: n.multimesh.mesh.material.set_shader_parameter("cam_fix", cam.global_transform * plain.affine_inverse()); n.multimesh.mesh.material.set_shader_parameter("cam_was", cam.global_transform * was.affine_inverse())
	place_mirror()

func place_mirror() -> void:
	var x := cam.global_transform; var m := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	mirror.global_transform = Transform3D(Basis(m.call(x.basis.x), -m.call(x.basis.y), m.call(x.basis.z)), m.call(x.origin)); mirror.fov = cam.fov

func _process(dt: float) -> void:
	if OS.get_cmdline_user_args().size() >= 1: return
	if not paused: time += dt
	if time > END: time = START; if has_node("Soundtrack"): get_node("Soundtrack").play()
	if free_look: var k := cam.global_transform; set_time(time); cam.global_transform = k; place_mirror()
	else: set_time(time)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_R: time = START; if has_node("Soundtrack"): get_node("Soundtrack").play()
			KEY_SPACE: paused = not paused; if has_node("Soundtrack"): get_node("Soundtrack").stream_paused = paused
			KEY_C: free_look = not free_look
			KEY_ESCAPE: get_tree().quit()
	if free_look and e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): cam.rotate_y(-e.relative.x * 0.002); cam.rotate_object_local(Vector3.RIGHT, -e.relative.y * 0.002)

func streaks(s: float) -> void:
	for n in falling: n.multimesh.mesh.material.set_shader_parameter("streak_time", s)

func capture(first: int, last: int, sub: int, dir: String) -> void:
	# film-style capture: 180-degree shutter sampled by `sub` jittered real-time frames; the averaging happens in tools/develop.py
	var shutter := 0.5 / 30.0; streaks(shutter / sub);
	for i in 4: falling[i].multimesh.mesh.material.set_shader_parameter("gain", 1.0 + (sub - 1) * (0.70 if i % 2 == 0 else 0.35));
	var g: ShaderMaterial = $Finish/Grade.material; g.set_shader_parameter("grain", 0.0); var px := deg_to_rad(40.0) / 1080.0; var c0 := Time.get_ticks_msec(); RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA); var tp := [tubes[0].position, tubes[1].position]
	for w in 26: set_time(START + maxf(first / 30.0 - (26 - w) * 0.006, -0.4)); await RenderingServer.frame_post_draw
	for f in range(first, last + 1):
		for s in sub:
			jitter = Vector2(fmod((s + 0.5) * 0.7548776662, 1.0) - 0.5, fmod((s + 0.5) * 0.5698402910, 1.0) - 0.5) * px; RenderingServer.global_shader_parameter_set("frame_seed", float(f * sub + s) * 1.0)
			anim.seek(START + f / 30.0 + (s - 0.5) / sub * shutter + LEAD, true); was = cam.global_transform; for i in 2: tubes[i].position = tp[i] + Vector3(jitter.x / px * 0.03, 0.0, ((s + 0.5) / sub - 0.5) * 0.24)      # the averaged frames sample the long tube, so its shadows soften without grain
			set_time(START + f / 30.0 + (s + 0.5) / sub * shutter); await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var o := FileAccess.open("%s/f%04d_s%02d.raw" % [dir, f, s], FileAccess.WRITE); o.store_buffer(im.get_data()); o.close(); DirAccess.rename_absolute("%s/f%04d_s%02d.raw" % [dir, f, s], "%s/f%04d_s%02d.rgb" % [dir, f, s])
		if f % 10 == 0: print("frame ", f, "  ", (Time.get_ticks_msec() - c0) / 1000.0, " s")
	get_tree().quit()

func stills(dir: String, times: Array) -> void:
	var c0 := Time.get_ticks_msec()
	var warm := 12
	for q in times:
		if q.begins_with("warm="): warm = int(q.substr(5))
	for q in times:
		if "=" in q or q == "mirror": continue
		var t := float(q.get_slice("@", 0)); solo = q.get_slice("@", 1).split(",") if "@" in q else PackedStringArray(); door.visible = true; tubes[0].visible = true; tubes[1].visible = true; post.visible = true
		for w in warm: set_time(t - (warm - 1 - w) * 0.004); RenderingServer.global_shader_parameter_set("frame_seed", float(w)); await RenderingServer.frame_post_draw; print("  warm-up ", w, " ", (Time.get_ticks_msec() - c0) / 1000.0, " s")
		get_viewport().get_texture().get_image().save_png("%s/still_%s.png" % [dir, q.replace("@", "_")]); print("still ", t)
		if "mirror" in times: var mi := ($FloorMirror as SubViewport).get_texture().get_image(); print(mi.get_format(), " max ", mi.get_pixel(480, 200)); mi.adjust_bcs(6.0, 1.0, 1.0); mi.linear_to_srgb() if false else null; mi.convert(Image.FORMAT_RGB8); mi.save_png("%s/mirror.png" % dir)
	get_tree().quit()

func bench() -> void:      # cost of each feature on this machine
	var env: Environment = $WorldEnvironment.environment; var lights: Array = [door, tubes[0], tubes[1], post]
	var tests := {"baseline": [func(): pass, func(): pass],
		"no mirror": [func(): $FloorMirror.render_target_update_mode = SubViewport.UPDATE_DISABLED, func(): $FloorMirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS],
		"no rain fx": [func(): $Atmosphere/Rain.hide(); $Atmosphere/Splashes.hide(), func(): $Atmosphere/Rain.show(); $Atmosphere/Splashes.show()],
		"no fog": [func(): env.volumetric_fog_enabled = false, func(): env.volumetric_fog_enabled = true],
		"no ssao/ssil": [func(): env.ssao_enabled = false; env.ssil_enabled = false, func(): env.ssao_enabled = true; env.ssil_enabled = true],
		"no shadows": [func(): for l in lights: l.shadow_enabled = false, func(): for l in lights: l.shadow_enabled = true],
		"no foliage": [func(): $Station/Foliage.hide(), func(): $Station/Foliage.show()],
		"no glow/dof": [func(): env.glow_enabled = false; cam.attributes.dof_blur_far_enabled = false; cam.attributes.dof_blur_near_enabled = false, func(): env.glow_enabled = true; cam.attributes.dof_blur_far_enabled = true; cam.attributes.dof_blur_near_enabled = true],
		"3D at 25%": [func(): get_viewport().scaling_3d_scale = 0.25, func(): get_viewport().scaling_3d_scale = 1.0]}
	for w in 3: set_time(2.0 + w * 0.01); await RenderingServer.frame_post_draw
	for k in tests:
		tests[k][0].call(); set_time(2.1); await RenderingServer.frame_post_draw
		var c := Time.get_ticks_msec()
		for w in 2: set_time(2.2 + w * 0.01); await RenderingServer.frame_post_draw
		print("%-14s %5d ms" % [k, (Time.get_ticks_msec() - c) / 2]); tests[k][1].call()
	get_tree().quit()
