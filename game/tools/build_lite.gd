extends SceneTree
# Assembles the light picture (graphics mode "Sangat Rendah"): res://lite/{station,player,master,main}.tscn, from the buffers written by blender/h03_export.py
#   godot --path game --rendering-method gl_compatibility -s res://tools/build_lite.gd -- <folder with build.json + geo.bin>
# Skeleton, clips, collision, game logic, camera rig and sound are the ones of the full picture.
var J: Dictionary; var bin: PackedByteArray; var top: Node; var mats := {}; var look := {}
const ZI := {"peron": 0, "yard": 0, "rel": 0, "hall": 1, "wing": 2, "shed": 3, "car": 4}
# whose air lights a thing that moves: doors stand between two rooms
const WHERE := {"pintu_hall": ["hall", "wing"], "pintu_peron": ["peron", "wing"], "pintu": ["wing", "wing"], "pintu_gerbong": ["rel", "car"], "gagang": ["wing", "wing"], "tuas": ["wing", "wing"], "papan": ["wing", "wing"], "sekring": ["wing", "wing"], "sekring_pasang": ["shed", "shed"], "roda": ["shed", "shed"], "engkol": ["shed", "shed"], "peluit": ["car", "car"], "baterai_1": ["wing", "wing"], "baterai_2": ["shed", "shed"], "baterai_3": ["wing", "wing"], "baterai_4": ["car", "car"], "catatan_1": ["wing", "wing"], "catatan_2": ["shed", "shed"], "catatan_3": ["car", "car"], "kereta": ["rel", "rel"], "palang": ["peron", "peron"], "tanda": ["peron", "peron"]}
func place(a: String, b: String, k: float) -> Dictionary: return {"air_a": look["vol_" + a], "lo_a": look["box_" + a][0], "hi_a": look["box_" + a][1], "zone_a": ZI[a], "air_b": look["vol_" + b], "lo_b": look["box_" + b][0], "hi_b": look["box_" + b][1], "zone_b": ZI[b], "zone_k": k}
const DEPTH := 1 << 19      # layer 20: only the flashlight's shadow map sees it
func by(r) -> PackedByteArray: return bin.slice(int(r[0]), int(r[0]) + int(r[1]))
func far(m: Dictionary) -> Dictionary: 
	var o := {}
	for x in m.get("far", []): o[float(x[0])] = by(x[1]).to_int32_array()
	return o      # lighter triangles for a distance
func own(n: Node, p: Node, nm := "") -> Node:
	if nm != "": n.name = nm
	p.add_child(n); n.owner = top; return n
func keep(r: Resource, f: String) -> Resource: ResourceSaver.save(r, f, ResourceSaver.FLAG_COMPRESS); r.take_over_path(f); return r
func save(n: Node, f: String) -> void: var pk := PackedScene.new(); var e := pk.pack(n); print("pack ", f, " ", e, " ", ResourceSaver.save(pk, f))
func tex(n: String) -> Texture2D: return load("res://lite/textures/%s.png" % n)
func mat(sh: String, p: Dictionary, nm: String) -> ShaderMaterial:
	if mats.has(nm): return mats[nm]
	var m := ShaderMaterial.new(); m.shader = load("res://lite/shaders/%s.gdshader" % sh)
	for k in p: m.set_shader_parameter(k, p[k])
	m.render_priority = -100 if sh == "sky" else -20 if nm.begins_with("orang_") else -10 if nm.begins_with("dia_") else 15 if sh == "leaf" else 10 if nm.begins_with("yard_") else 0      # solid things near him first. The sky belongs to the see-through things (it writes no depth): after everything solid, before beams, halos and rain
	ResourceSaver.save(m, "res://lite/materials/%s.tres" % nm); m.take_over_path("res://lite/materials/%s.tres" % nm); mats[nm] = m; return m
func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _init() -> void:
	var dir := OS.get_cmdline_user_args()[0]; J = JSON.parse_string(FileAccess.get_file_as_string(dir + "/build.json")); bin = FileAccess.get_file_as_bytes(dir + "/geo.bin")
	for d in ["materials", "meshes", "data"]: DirAccess.make_dir_recursive_absolute("res://lite/" + d)
	# ---- baked light
	for z in ["peron", "hall", "wing", "shed", "car", "rel"]:
		if J.has("map_" + z): var m = J["map_" + z]; look["map_" + z] = keep(ImageTexture.create_from_image(Image.create_from_data(int(m.w), int(m.h), false, Image.FORMAT_RGBA8, by(m.d))), "res://lite/data/light_%s.res" % z)
		var v = J["vol_" + z]; var d := by(v.d); var sl := int(v.n[0]) * int(v.n[1]) * 8; var im: Array[Image] = []
		for k in int(v.n[2]) * 4: im.append(Image.create_from_data(int(v.n[0]), int(v.n[1]), false, Image.FORMAT_RGBAH, d.slice(k * sl, (k + 1) * sl)))
		var t := ImageTexture3D.new(); t.create(Image.FORMAT_RGBAH, int(v.n[0]), int(v.n[1]), int(v.n[2]) * 4, false, im); look["vol_" + z] = keep(t, "res://lite/data/air_%s.res" % z); look["box_" + z] = [v3(v.box[0]), v3(v.box[1])]
		if not J.has("cube_" + z): continue
		var c = J["cube_" + z]; var fa: Array[Image] = []; for f in c.faces: fa.append(Image.create_from_data(int(c.n), int(c.n), true, Image.FORMAT_RGBA8, by(f)))
		var cu := Cubemap.new(); cu.create_from_images(fa); look["cube_" + z] = keep(cu, "res://lite/data/mirror_%s.res" % z)
	var V = J.vat; for x in [["off", Image.FORMAT_RGBAH], ["nrm", Image.FORMAT_RGBA8]]: look["fold_" + x[0]] = keep(ImageTexture.create_from_image(Image.create_from_data(int(V.width), int(V.rows) * int(V.frames), false, x[1], by(V[x[0]]))), "res://lite/data/fold_%s.res" % x[0])
	var noise := tex("noise"); var cookie := tex("torch_cookie")
	# ---- materials
	var station := func(m: Dictionary) -> ShaderMaterial:
		var hall: bool = m.group == "hall"; var z: String = "peron" if m.group == "yard" else m.group; var dry: bool = ZI[z] > 1; var p := {"noise_tex": noise, "cookie": cookie, "zone": ZI[z]}
		if m.shader == "leaf": return mat("leaf", {}, "leaf")
		if m.shader != "flat": p.merge({"tex_a": tex(m.mat + "_a"), "tex_b": tex(m.mat + "_b")})
		if m.shader in ["floor", "wall_map", "solid_map"]: p["light_tex"] = look["map_" + z]
		p["wet_all"] = {"floor": 0.45 if hall else 1.0, "wall_map": 0.25 if hall or dry else 0.7, "solid_map": 0.25 if dry else 0.5}.get(m.shader, 0.6); p["relief"] = 0.8 if m.shader == "floor" and hall else 1.0
		if m.shader in ["wall", "wall_map"]: p["band"] = Vector4(1.32, 0.095, 0.15, 0.12) if hall or dry else Vector4(1.18, 0.085, 0.165, 0.15)
		if m.shader == "floor": p.merge({"wet_tex": tex("wet_" + z), "ripple_tex": tex("ripples"), "cube": look["cube_" + z], "cube_at": Vector3(2.4, 1.6, -7.6) if hall else Vector3(0.55, 1.55, 3.2), "cube_lo": Vector3(-1.6, 0, -14.2) if hall else Vector3(-1.9, 0, -2.15), "cube_hi": Vector3(6.6, 4.45, -2.35) if hall else Vector3(3.5, 3.7, 15.0)})
		return mat(m.shader, p, String(m.look) if m.shader != "flat" else z + "_flat")
	var person := func(m: Dictionary) -> ShaderMaterial:
		if m.shader == "torch_glass": return mat("torch_glass", {}, "torch_glass")
		var p := {"noise_tex": noise, "cookie": cookie, "skinned": m.group == "explorer"}; p.merge(place("peron", "hall", 0.0)); var tag := "orang_" if m.group == "explorer" else "dia_"
		if String(m.group).begins_with("prop."): var pn := String(m.group).substr(5); var w: Array = WHERE.get(pn, WHERE.get(pn.trim_suffix("_0").trim_suffix("_1"), WHERE.get(pn.get_slice("_", 0), ["peron", "peron"]))); p.merge(place(w[0], w[1], 0.5 if w[0] != w[1] else 0.0), true); tag = "benda_%s_%s_" % w
		if m.mat != "": p["tex_a"] = tex(m.mat + "_a")
		if m.mat != "" and m.shader != "chr_hair": p["tex_b"] = tex(m.mat + "_b")
		if m.shader in ["chr_cloth", "chr_strap"]: p.merge({"fold_off": look.fold_off, "fold_nrm": look.fold_nrm, "fold_dim": Vector2i(int(V.width), int(V.rows))})
		return mat(m.shader, p, tag + (String(m.name) if tag.length() < 7 and not tag.begins_with("benda") else String(m.shader) + "_" + String(m.mat)))
	var glow := {"door_lamp_bulb": [Color(1.0, 0.72, 0.40), 30.0], "post_bulb": [Color(0.78, 0.90, 1.0), 60.0], "tube_glow_0": [Color(0.86, 1.0, 0.90), 9.0], "tube_glow_1": [Color(0.86, 1.0, 0.90), 6.0], "signal_lens": [Color(1.0, 0.05, 0.03), 14.0], "jendela_kereta": [Color(1.0, 0.74, 0.40), 5.0], "lampu_depan": [Color(1.0, 0.92, 0.76), 60.0]}
	# ---- the people: the full picture's scenes with other meshes in them
	var player: Node3D = (load("res://player/player.tscn") as PackedScene).instantiate(); var master: Node3D = (load("res://master/master.tscn") as PackedScene).instantiate(); var skel: Skeleton3D = player.get_node("Explorer/Skeleton3D")
	for m in skel.get_children() + master.get_children() + master.get_node("Head").get_children(): if m is MeshInstance3D: m.get_parent().remove_child(m); m.free()
	var root3 := Node3D.new(); root3.name = "Station"; root3.set_script(load("res://lite/station_lite.gd")); top = root3; var st := own(Node3D.new(), root3, "Station"); var zone := {}
	for z in ["peron", "yard", "hall", "wing", "shed", "car", "depth"]: zone[z] = own(Node3D.new(), st, z.capitalize())
	# what moves: every one a node standing at its own hinge
	var props := own(Node3D.new(), root3, "Props"); for n in J.chapter.props: var q = J.chapter.props[n]; var h: Node3D = own(Node3D.new(), props, n); h.position = Vector3(q.at[0], q.at[2], -q.at[1]); h.rotation_degrees.y = q.rz; h.visible = not q.has("hidden"); zone["prop." + n] = h
	for m in J.meshes:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = by(m.v).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = by(m.n).to_vector3_array(); a[Mesh.ARRAY_INDEX] = by(m.i).to_int32_array(); var depth: bool = String(m.shader).begins_with("depth"); var fl := 0
		if not depth:
			a[Mesh.ARRAY_TEX_UV] = by(m.uv).to_vector2_array(); a[Mesh.ARRAY_TEX_UV2] = by(m.uv2).to_vector2_array(); a[Mesh.ARRAY_TANGENT] = by(m.t).to_float32_array(); a[Mesh.ARRAY_CUSTOM0] = by(m.c0).to_float32_array(); fl = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
			if m.has("col"): a[Mesh.ARRAY_COLOR] = by(m.col).to_color_array()
		if m.has("b"): a[Mesh.ARRAY_CUSTOM1] = by(m.b).to_float32_array(); a[Mesh.ARRAY_CUSTOM2] = by(m.w).to_float32_array(); fl |= (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], far(m), fl); var who: String = m.group
		am.surface_set_material(0, mat(m.shader, {}, m.shader) if depth else mat("glow", {"colour": glow.get(m.mat, [Color(1.0, 0.70, 0.38), 0.0])[0], "energy": glow.get(m.mat, [0, 0.0])[1]}, "glow_" + m.mat) if m.shader == "glow" else person.call(m) if who.begins_with("prop.") or not zone.has(who) else station.call(m))
		keep(am, "res://lite/meshes/%s_%s.res" % [who.replace(".", "_"), String(m.name).replace("-", "m").replace(".", "_")]); var mi := MeshInstance3D.new(); mi.mesh = am; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.name = String(m.name).replace(".", "_")
		if depth: mi.layers = DEPTH
		match who:
			"explorer": top = player; own(mi, skel); mi.custom_aabb = AABB(Vector3(-0.85, -0.15, -1.05), Vector3(1.7, 2.15, 1.60))
			"master": top = master; own(mi, master)
			"master_head": top = master; own(mi, master.get_node("Head")); mi.position = -(master.get_node("Head") as Node3D).position
			_:
				top = root3; own(mi, zone[who])
				if who.begins_with("prop.") and am.get_aabb().size.length() < 0.35: mi.visibility_range_end = 14.0; mi.visibility_range_end_margin = 0.5      # three pixels at most
	# the lamps of the full picture only lend their numbers here
	top = player
	for n in ["TorchLight", "LensSpill"]: var l: Light3D = player.find_child(n, true, false); l.light_cull_mask = 0; l.shadow_enabled = false; if l is SpotLight3D: l.light_projector = null
	(player.find_child("BeamHaze", true, false) as MeshInstance3D).material_override = mat("beam", {"noise_tex": noise, "gain": 3.4, "len": 3.2}, "beam")
	top = root3
	# ---- the night sky, seen through the same wet air
	var bq := QuadMesh.new(); bq.size = Vector2(2, 2); var sky := MeshInstance3D.new(); sky.mesh = bq; sky.material_override = mat("sky", {}, "sky"); sky.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400)); sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own(sky, root3, "Sky")
	# ---- lamps in wet air
	var halos := own(Node3D.new(), root3, "Halos"); var quad := QuadMesh.new(); quad.size = Vector2(1, 1)
	for x in [["Door", Vector3(0.55, 3.55, -1.63), Vector3(1.0, 0.62, 0.30), 0.55, 2.4], ["TubeNear", Vector3(0.55, 2.82, 3.55), Vector3(0.78, 1.0, 0.82), 0.30, 2.6], ["TubeFar", Vector3(0.55, 2.86, 10.5), Vector3(0.78, 1.0, 0.82), 0.26, 2.6], ["Post", Vector3(-9.42, 6.12, -7.02), Vector3(0.62, 0.80, 1.0), 0.75, 6.5], ["Signal", Vector3(-5.95, 4.35, -30.4), Vector3(1.0, 0.06, 0.03), 0.8, 2.2]] + J.chapter.lamps.keys().map(func(n: String) -> Array: var q = J.chapter.lamps[n]; return ["L_" + n, Vector3(q[0], q[2], -q[1]), Vector3(1.0, 0.66, 0.34), 0.0, 0.7 if n == "lentera" else 1.9]):
		var h := MeshInstance3D.new(); h.mesh = quad; h.position = x[1]; h.material_override = mat("halo", {"colour": x[2], "energy": x[3], "size": x[4]}, "halo_" + String(x[0]).to_lower()); h.custom_aabb = AABB(Vector3.ONE * -x[4] * 0.5, Vector3.ONE * x[4]); h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own(h, halos, x[0])
	# ---- rain
	var roofs := keep(ImageTexture.create_from_image(Image.create_from_data(int(J.rain_top.w), int(J.rain_top.h), false, Image.FORMAT_RH, by(J.rain_top.d))), "res://lite/data/roofs.res")
	var air := own(Node3D.new(), root3, "Rain"); var rng := RandomNumberGenerator.new(); rng.seed = 5; var spl := by(J.splash).to_vector3_array(); var dri := by(J.drip).to_vector3_array(); var some := PackedVector3Array(); for i in range(0, spl.size(), 3): some.append(spl[i])
	for x in [["Streaks", "rain", 11000, PackedVector3Array()], ["Splashes", "splash", some.size(), some], ["Drips", "drip", dri.size(), dri]]:
		var q := quad.duplicate(); q.material = mat(x[1], {"roof_tex": roofs} if x[1] == "rain" else {}, x[1]); var u := MultiMesh.new(); u.transform_format = MultiMesh.TRANSFORM_3D; u.use_custom_data = true; u.mesh = q; u.instance_count = x[2]
		for i in x[2]: u.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())); u.set_instance_transform(i, Transform3D(Basis(), x[3][i] if x[3].size() > 0 else Vector3.ZERO))
		keep(u, "res://lite/data/%s.res" % x[1]); var mi := MultiMeshInstance3D.new(); mi.multimesh = u; mi.custom_aabb = AABB(Vector3(-22, -2, -22), Vector3(40, 14, 46)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own(mi, air, x[0])
	# ---- contact with the ground
	var pl := PlaneMesh.new(); pl.size = Vector2(1.5, 1.5)
	for n in ["Blob", "BlobMaster"]: var b := MeshInstance3D.new(); b.mesh = pl; b.material_override = mat("blob", {}, "blob"); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own(b, root3, n)
	# ---- the flashlight's shadow map
	var sv := SubViewport.new(); sv.size = Vector2i(512, 512); sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sv.positional_shadow_atlas_size = 0; own(sv, root3, "TorchMap"); var ec := Camera3D.new(); ec.fov = 54.6; ec.near = 0.12; ec.far = 24.0; ec.cull_mask = DEPTH; var ee := Environment.new(); ee.background_mode = Environment.BG_COLOR; ee.background_color = Color(1, 1, 1); ec.environment = ee; own(ec, sv, "TorchEye")
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.060, 0.082, 0.105); e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0, 0, 0); e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; we.environment = e; own(we, root3, "WorldEnvironment")
	# ---- walls: what they stop, what they hide
	var C = J.chapter; var solid := func(p: Node, nm: String, list: Array) -> StaticBody3D:
		var body: StaticBody3D = own(StaticBody3D.new(), p, nm); body.collision_layer = 1; body.collision_mask = 0
		for b in list: var lo := Vector3(b[0], b[2], -b[4]); var hi := Vector3(b[3], b[5], -b[1]); var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = hi - lo; c.shape = bs; c.position = (lo + hi) * 0.5; own(c, body, "Wall%d" % body.get_child_count())
		return body
	var body: StaticBody3D = solid.call(root3, "Collision", C.box); var under: StaticBody3D = solid.call(root3, "Floors", C.floor); under.collision_layer = 8      # feet follow the height table; only camera and light ask for these
	for n in C.props: if C.props[n].has("size"): solid.call(zone["prop." + n], "Leaf", [C.props[n].size])
	for h in C.hull:
		var pts := PackedVector3Array(); for q in h.p: pts.append(Vector3(q[0], 0.0, -q[1])); pts.append(Vector3(q[0], h.z, -q[1]))
		var c := CollisionShape3D.new(); var cx := ConvexPolygonShape3D.new(); cx.points = pts; c.shape = cx; own(c, body, String(h.name).replace(".", "p") + "_c")
	# what only feet stop at, never the camera or the light
	var edge: StaticBody3D = solid.call(root3, "Edge", C.edge); edge.collision_layer = 4; for n in C.bars: var bar: StaticBody3D = solid.call(root3, "Bar_" + n, C.bars[n]); bar.collision_layer = 4
	root3.set("ground", C.height); root3.set("sheets", C.lembar); root3.set("lamps_at", C.lamps); root3.set("doors", C.props.keys().filter(func(n: String) -> bool: return C.props[n].has("open")).reduce(func(d: Dictionary, n: String) -> Dictionary: d[n] = Vector2(C.props[n].rz, C.props[n].open); return d, {})); var st_boxes := {}; for z in ["peron", "hall", "wing", "shed", "car", "rel"]: st_boxes[z] = place(z, z, 0.0)
	root3.set("places", st_boxes)
	for h in C.hides: var lo := Vector3(h[0], h[2], -h[4]); var hi := Vector3(h[3], h[5], -h[1]); var bo := BoxOccluder3D.new(); bo.size = (hi - lo - Vector3(0.02, 0.02, 0.02)).max(Vector3.ONE * 0.02); var oc := OccluderInstance3D.new(); oc.occluder = bo; oc.position = (lo + hi) * 0.5; own(oc, st, "Hides%d" % st.get_child_count())
	save(root3, "res://lite/station.tscn"); save(player, "res://lite/player.tscn"); save(master, "res://lite/master.tscn")
	# ---- the game
	var main := Node3D.new(); main.name = "Main"; main.set_script(load("res://core/game.gd")); top = main; var was: Node = (load("res://core/main.tscn") as PackedScene).instantiate()
	for x in [["Station", "res://lite/station.tscn"], ["StationMaster", "res://lite/master.tscn"], ["Player", "res://lite/player.tscn"]]: var n: Node3D = (load(x[1]) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE); own(n, main, x[0]); n.transform = was.get_node(x[0]).transform
	var c0: Camera3D = was.get_node("Camera3D"); var cam := Camera3D.new(); cam.set_script(c0.get_script()); cam.near = c0.near; cam.far = c0.far; cam.fov = c0.fov; cam.current = true; cam.cull_mask = 0xFFFFF & ~DEPTH; own(cam, main, "Camera3D")
	var snd := Node.new(); snd.set_script(load("res://audio/sound.gd")); own(snd, main, "Sound"); var hud := CanvasLayer.new(); hud.layer = 5; hud.set_script(load("res://ui/hud.gd")); own(hud, main, "Hud")
	save(main, "res://lite/main.tscn"); quit()
