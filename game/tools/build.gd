extends SceneTree
# Assembles res://world/station.tscn, res://player/player.tscn, res://master/master.tscn and res://core/main.tscn from the buffers written by blender/g05_export.py
#   godot --path game -s res://tools/build.gd -- <folder with build.json + geo.bin>
var J: Dictionary; var bin: PackedByteArray; var root3: Node3D; var mats := {}
func by(r) -> PackedByteArray: return bin.slice(int(r[0]), int(r[0]) + int(r[1]))
func v3(r) -> PackedVector3Array: return by(r).to_vector3_array()
func f32(r) -> PackedFloat32Array: return by(r).to_float32_array()
var top: Node
func own(n: Node, p: Node, nm := "") -> Node:
	if nm != "": n.name = nm
	p.add_child(n); n.owner = top; return n
func save(n: Node, f: String) -> void: var pk := PackedScene.new(); var e := pk.pack(n); print("pack ", f, " ", e, " ", ResourceSaver.save(pk, f))
func tex(n: String) -> Texture2D: return load("res://textures/" + n)
func shader_mat(sh: String, p: Dictionary, nm: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % sh)
	for k in p: m.set_shader_parameter(k, p[k])
	var f := "res://materials/%s.tres" % nm; ResourceSaver.save(m, f); m.take_over_path(f); return m
func vol(n: String) -> ImageTexture3D:
	var meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/gi.json"))[n]; var s = meta.n; var d := FileAccess.get_file_as_bytes("res://assets/gi_%s.bin" % n)
	var sl := int(s[0]) * int(s[1]) * 8; var im: Array[Image] = []
	for z in int(s[2]) * 4: im.append(Image.create_from_data(int(s[0]), int(s[1]), false, Image.FORMAT_RGBAH, d.slice(z * sl, (z + 1) * sl)))
	var t := ImageTexture3D.new(); t.create(Image.FORMAT_RGBAH, int(s[0]), int(s[1]), int(s[2]) * 4, false, im); var f := "res://assets/gi_%s.res" % n; ResourceSaver.save(t, f, ResourceSaver.FLAG_COMPRESS); t.take_over_path(f); return t
func _init() -> void:
	var dir := OS.get_cmdline_user_args()[0]; J = JSON.parse_string(FileAccess.get_file_as_string(dir + "/build.json")); bin = FileAccess.get_file_as_bytes(dir + "/geo.bin")
	root3 = Node3D.new(); top = root3; root3.name = "Station"; root3.set_script(load("res://world/station.gd"))
	# ---- shared lookups
	var ge := vol("ext"); var gi := vol("int"); var rh := Image.create_from_data(832, 1280, false, Image.FORMAT_RF, FileAccess.get_file_as_bytes("res://assets/rain_height.bin")); rh.convert(Image.FORMAT_RH); var rt := ImageTexture.create_from_image(rh); ResourceSaver.save(rt, "res://assets/rain_height.res", ResourceSaver.FLAG_COMPRESS); rt.take_over_path("res://assets/rain_height.res")
	var noise := tex("noise.png"); var common := {"gi_ext": ge, "gi_int": gi, "noise_tex": noise, "rain_height": rt}
	# ---- station materials
	for n in J.materials:
		var m = J.materials[n]; var p := common.duplicate(); var sh := "world_solid"
		if m.has("tex"):
			p.merge({"tex_col": tex(m.tex + "_col.jpg"), "tex_nrm": tex(m.tex + "_nrm.jpg"), "tex_rha": tex(m.tex + "_rha.jpg"), "sat": m.get("sat", 1.0), "nrm_k": m.nrm})
		p["wet"] = m.wet
		var t = m.get("tint", m.get("flat", [1, 1, 1])); p["tint"] = Vector3(t[0], t[1], t[2])
		if m.has("rough"): p["rough_flat"] = m.rough
		if m.has("band"): p["band"] = Vector4(m.band[0], m.band[1], m.band[2], m.band[3])
		match m.kind:
			"floor": sh = "world_floor"
			"floorin": sh = "world_floor_indoor"
			"wall": sh = "world_wall"
			"flat": sh = "world_flat"
			"leaf": sh = "leaf"
			"glow": sh = "glow"; p = {"colour": Color(1, 1, 1), "energy": 1.0}
		mats[n] = shader_mat(sh, p, n)
	for s in ["sign_ruang", "sign_nama", "sign_larang", "sign_loket", "sign_jalur", "sign_jadwal", "poster_a", "poster_b", "clock_face"]:
		var p := common.duplicate(); p.merge({"tex_col": tex(s + "_col.png"), "tex_nrm": tex(s + "_nrm.png"), "tex_orm": tex(s + "_orm.png"), "wet": 0.25 if s in ["poster_b", "sign_jadwal"] else 0.6}); mats[s] = shader_mat("sign", p, s)
	mats["door_glow"] = shader_mat("glow", {"colour": Color(1.0, 0.72, 0.40), "energy": 30.0}, "door_glow"); mats["post_glow"] = shader_mat("glow", {"colour": Color(0.78, 0.90, 1.0), "energy": 60.0}, "post_glow"); mats["tube_glow_a"] = shader_mat("glow", {"colour": Color(0.86, 1.0, 0.90), "energy": 9.0}, "tube_glow_a"); mats["tube_glow_b"] = shader_mat("glow", {"colour": Color(0.86, 1.0, 0.90), "energy": 6.0}, "tube_glow_b"); mats["signal_red"] = shader_mat("glow", {"colour": Color(1.0, 0.05, 0.03), "energy": 14.0}, "signal_red")
	# ---- character materials
	var beads := tex("beads.png"); var C := common.duplicate(); C["beads"] = beads
	var V = J.vat; var fold := []
	for x in [["off", "fold_off"], ["nrm", "fold_nrm"]]: var im := Image.create_from_data(int(V.width), int(V.rows) * int(V.frames), false, Image.FORMAT_RGBAH, by(V[x[0]])); var it := ImageTexture.create_from_image(im); var f := "res://assets/%s.res" % x[1]; ResourceSaver.save(it, f, ResourceSaver.FLAG_COMPRESS); it.take_over_path(f); fold.append(it)
	var cloth := func(g: String, q: Dictionary) -> ShaderMaterial:
		var p := C.duplicate(); p.merge({"fold_off": fold[0], "fold_nrm": fold[1], "fold_dim": Vector2i(int(V.width), int(V.rows))}); p.merge(q); return shader_mat("chr_strap" if g == "strap" else "chr_cloth", p, "chr_" + g)
	var scan := func(n: String) -> Dictionary: return {"tex_col": tex(n + "_col.jpg"), "tex_nrm": tex(n + "_nrm.jpg"), "tex_orm": tex(n + "_rha.jpg")}
	mats["chr_jacket"] = cloth.call("jacket", {"tex_col": tex("jacket_col.png"), "tex_nrm": tex("jacket_nrm.png"), "tex_orm": tex("jacket_orm.png"), "weave_nrm": tex("denim_fabric_04_nrm.jpg"), "weave_tile": 9.0, "weave_k": 0.45, "wet": 0.9, "sheen": 0.5})
	mats["chr_pants"] = cloth.call("pants", {"tex_col": tex("pants_col.png"), "tex_nrm": tex("pants_nrm.png"), "tex_orm": tex("pants_orm.png"), "weave_nrm": tex("denim_fabric_04_nrm.jpg"), "weave_tile": 9.0, "weave_k": 0.6, "wet": 0.9, "sheen": 0.5})
	var g := func(nm: String, sc: String, tint: Vector3, scale: float, extra := {}) -> void: var p := C.duplicate(); p.merge(scan.call(sc)); p.merge({"tint": tint, "tri_scale": scale, "weave_k": 0.8}); p.merge(extra, true); mats[nm] = shader_mat("chr_gear", p, nm)
	var sp := C.duplicate(); sp.merge(scan.call("denim_fabric_04")); mats["chr_webbing_pad"] = cloth.call("strap", {"tex_col": tex("denim_fabric_04_col.jpg"), "tex_nrm": tex("denim_fabric_04_nrm.jpg"), "tex_orm": tex("denim_fabric_04_rha.jpg"), "tint": Vector3(0.040, 0.038, 0.034), "tri_scale": 5.0, "weave_k": 0.9, "wet": 0.6, "bead_k": 0.5})
	g.call("chr_canvas", "denim_fabric_04", Vector3(0.110, 0.112, 0.068), 3.6, {"wet": 0.55, "bead_k": 0.45, "wet_rough": 0.66}); g.call("chr_canvas_lid", "denim_fabric_04", Vector3(0.092, 0.094, 0.056), 3.6, {"wet": 0.8, "bead_k": 0.7, "wet_rough": 0.58}); g.call("chr_webbing", "denim_fabric_04", Vector3(0.035, 0.033, 0.028), 6.0, {"wet": 0.6}); g.call("chr_glove", "fabric_leather_02", Vector3(0.210, 0.140, 0.080), 8.0, {"wet": 0.40, "bead_k": 0.10, "weave_k": 2.4, "wet_rough": 0.55}); g.call("chr_boot", "brown_leather", Vector3(0.090, 0.056, 0.034), 4.0, {"wet_rough": 0.34, "wet": 0.9, "bead_k": 0.6}); g.call("chr_sole", "brown_leather", Vector3(0.022, 0.021, 0.020), 5.0, {"wet": 1.0, "bead_k": 0.1})
	var fl := func(nm: String, t: Vector3, r: float, extra := {}) -> void: var p := C.duplicate(); p.merge({"tint": t, "rough_flat": r}); p.merge(extra, true); mats[nm] = shader_mat("chr_flat", p, nm)
	var fp := C.duplicate(); fp.merge({"tex_col": tex("face_col.png"), "tex_nrm": tex("face_nrm.png"), "tex_orm": tex("face_orm.png")}); mats["chr_face"] = shader_mat("chr_face", fp, "chr_face"); var hp := C.duplicate(); hp["tex_col"] = tex("hair_col.png"); mats["chr_hair"] = shader_mat("chr_hair", hp, "chr_hair"); fl.call("chr_strand", Vector3(0.018, 0.013, 0.0105), 0.5, {"wet": 0.0, "bead_k": 0.0})
	fl.call("chr_plastic", Vector3(0.018, 0.018, 0.019), 0.42); fl.call("chr_skin", Vector3(0.30, 0.17, 0.11), 0.5, {"wet": 0.3, "bead_k": 0.3}); fl.call("chr_torch_body", Vector3(0.028, 0.028, 0.030), 0.38, {"wet": 0.4, "bead_k": 0.35, "metal": 0.0, "enamel": 1.0}); fl.call("chr_torch_button", Vector3(0.30, 0.075, 0.02), 0.55, {"wet": 0.3, "bead_k": 0.0}); fl.call("chr_torch_reflector", Vector3(0.7, 0.7, 0.7), 0.12, {"wet": 0.0, "bead_k": 0.0, "metal": 1.0})
	mats["chr_torch_led"] = shader_mat("torch_glass", {"energy": 90.0}, "chr_torch_led"); mats["chr_torch_lens"] = shader_mat("torch_glass", {"energy": 7.0, "off_colour": Vector3(0.012, 0.014, 0.016)}, "chr_torch_lens")
	g.call("chr_fig_coat", "denim_fabric_04", Vector3(0.013, 0.016, 0.029), 4.0, {"wet": 0.25, "bead_k": 0.0}); g.call("chr_fig_trousers", "denim_fabric_04", Vector3(0.017, 0.018, 0.024), 4.0, {"wet": 0.35, "bead_k": 0.0}); fl.call("chr_fig_skin", Vector3(0.120, 0.074, 0.050), 0.55, {"wet": 0.2, "bead_k": 0.0}); fl.call("chr_fig_hair", Vector3(0.016, 0.014, 0.013), 0.6, {"wet": 0.0, "bead_k": 0.0}); fl.call("chr_fig_shoe", Vector3(0.02, 0.018, 0.017), 0.35, {"wet": 0.3, "bead_k": 0.0}); fl.call("chr_fig_black", Vector3(0.012, 0.012, 0.013), 0.30, {"wet": 0.0, "bead_k": 0.0}); fl.call("chr_fig_red", Vector3(0.34, 0.018, 0.014), 0.7, {"wet": 0.0, "bead_k": 0.0}); fl.call("chr_fig_gold", Vector3(0.60, 0.40, 0.13), 0.36, {"wet": 0.0, "bead_k": 0.0, "metal": 0.7}); fl.call("chr_fig_wood", Vector3(0.14, 0.085, 0.045), 0.6, {"wet": 0.0, "bead_k": 0.0}); fl.call("chr_fig_green", Vector3(0.02, 0.13, 0.05), 0.55, {"wet": 0.0, "bead_k": 0.0}); fl.call("chr_fig_white", Vector3(0.52, 0.50, 0.42), 0.6, {"wet": 0.0, "bead_k": 0.0})
	# ---- what only throws shadows
	var sm := StandardMaterial3D.new(); ResourceSaver.save(sm, "res://materials/shadow.tres"); sm.take_over_path("res://materials/shadow.tres"); mats["shadow"] = sm; var sk := StandardMaterial3D.new(); sk.cull_mode = BaseMaterial3D.CULL_DISABLED; ResourceSaver.save(sk, "res://materials/shadow_skin.tres"); sk.take_over_path("res://materials/shadow_skin.tres"); mats["shadow_skin"] = sk; mats["shadow_cloth"] = shader_mat("chr_shadow", {"fold_off": fold[0], "fold_nrm": fold[1], "fold_dim": Vector2i(int(V.width), int(V.rows))}, "shadow_cloth")
	# ---- nodes
	var station := own(Node3D.new(), root3, "Station"); var groups := {}
	for k in ["static", "interior", "foliage", "dynamic"]: groups[k] = own(Node3D.new(), station, k.capitalize())
	var casters := own(Node3D.new(), station, "ShadowCasters")
	var player := CharacterBody3D.new(); player.name = "Player"; player.set_script(load("res://player/player.gd")); top = player; var actor := own(Node3D.new(), player, "Explorer"); var skel: Skeleton3D = own(Skeleton3D.new(), actor, "Skeleton3D"); var S = J.skeleton; var nb: int = S.names.size()
	for i in nb: skel.add_bone(S.names[i])
	var skin := Skin.new()
	for i in nb:
		if int(S.parents[i]) >= 0: skel.set_bone_parent(i, int(S.parents[i]))
		var r = S.rest[i]; skel.set_bone_rest(i, Transform3D(Basis(), Vector3(r[0], r[1], r[2]))); var b = S.bind[i]; skin.add_bind(i, Transform3D(Basis(), -Vector3(b[0], b[1], b[2])))
	ResourceSaver.save(skin, "res://assets/explorer_skin.res"); skin.take_over_path("res://assets/explorer_skin.res")
	var master := Node3D.new(); master.name = "StationMaster"; master.set_script(load("res://master/master.gd")); top = master; var piv = J.figure_pivot; var headn := own(Node3D.new(), master, "Head"); headn.position = Vector3(piv[0], piv[1], piv[2])
	for m in J.meshes:
		var am := ArrayMesh.new(); var whole: String = String(m.name).get_slice("~", 0)      # "name~3" is the fourth length of a long thing
		for s in m.surfaces:
			var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v3(s.v); a[Mesh.ARRAY_NORMAL] = v3(s.n); a[Mesh.ARRAY_TEX_UV] = by(s.uv).to_vector2_array(); a[Mesh.ARRAY_INDEX] = by(s.i).to_int32_array(); var fl2 := 0
			if s.has("uv2"): a[Mesh.ARRAY_TEX_UV2] = by(s.uv2).to_vector2_array()
			if s.has("t"): a[Mesh.ARRAY_TANGENT] = f32(s.t)
			if s.has("c0"): a[Mesh.ARRAY_CUSTOM0] = f32(s.c0); fl2 |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
			if s.has("b"): a[Mesh.ARRAY_BONES] = by(s.b).to_int32_array(); a[Mesh.ARRAY_WEIGHTS] = f32(s.w); fl2 |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
			var ld := {}; for q in s.get("lods", []): ld[float(q[0])] = by(q[1]).to_int32_array()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], ld, fl2); var mn: String = s.material
			if m.name == "door_lamp_bulb": mn = "door_glow"
			elif m.name == "post_bulb": mn = "post_glow"
			elif m.name == "tube_glow_0": mn = "tube_glow_a"
			elif m.name == "tube_glow_1": mn = "tube_glow_b"
			if not mats.has(mn): push_error("no material " + mn)
			am.surface_set_material(am.get_surface_count() - 1, mats.get(mn))
		var f := "res://meshes/%s_%s.res" % [m.group, String(m.name).replace(".", "p").replace("-", "m").replace("~", "_part")]; ResourceSaver.save(am, f, ResourceSaver.FLAG_COMPRESS); am.take_over_path(f); var mi := MeshInstance3D.new(); mi.mesh = am; var who: String = "character" if m.name.begins_with("orang") else "figure_head" if m.name == "dia_kepala" else "figure" if m.name == "dia_badan" else "" if m.group == "shadow" else String(m.group); top = player if who == "character" else master if who.begins_with("figure") else root3
		match who:
			"": own(mi, casters, m.name)
			"character": own(mi, skel, m.name); mi.visibility_range_end = 4.0 if m.name == "brows" else 0.0; mi.skin = skin; mi.skeleton = NodePath(".."); mi.custom_aabb = AABB(Vector3(-0.85, -0.15, -1.05), Vector3(1.7, 2.15, 1.60))
			"figure": own(mi, master, m.name)
			"figure_head": own(mi, headn, m.name); mi.position = -headn.position
			_: own(mi, groups[m.group], String(m.name).replace(".", "p").replace("~", "_part"))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.group == "shadow": mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; mi.layers = 32 if m.name == "lampu" else 64 if who != "character" else 32 | 64; continue
		var kind := ""
		if m.surfaces.size() > 0 and J.materials.has(m.surfaces[0].material): kind = J.materials[m.surfaces[0].material].kind
		if (kind in ["floor", "floorin"]) or whole in ["platform_face", "ballast_stones", "sleepers_0", "sleepers_1", "rail_0-1", "rail_01", "rail_1-1", "rail_11", "bank", "wet_leaves"]: mi.layers = 2
		# layer 10: may catch the light scattered back from the lens
		if m.group == "static" or (m.group == "character" and not String(m.name).begins_with("torch")): mi.layers |= 512
	top = root3
	# simple slabs inside the thick walls stand in for them in the lamps' shadow maps
	var slabs := own(Node3D.new(), station, "ShadowSlabs")
	for b in [[Vector3(-1.72, -0.2, -2.33), Vector3(-0.30, 4.9, -2.22)], [Vector3(1.40, -0.2, -2.33), Vector3(6.6, 4.9, -2.22)], [Vector3(-0.30, 3.10, -2.33), Vector3(1.40, 4.9, -2.22)], [Vector3(-1.72, -0.2, -14.0), Vector3(-1.60, 4.9, -2.33)], [Vector3(3.46, -0.2, -2.2), Vector3(3.56, 4.9, 15.0)], [Vector3(-3.2, -0.30, -30.0), Vector3(6.0, -0.12, 16.0)], [Vector3(-2.0, -0.2, -17.6), Vector3(-1.9, 6.5, -13.9)], [Vector3(-2.0, 4.9, -17.6), Vector3(6.6, 5.0, -2.2)], [Vector3(-2.0, -0.2, -17.7), Vector3(6.6, 5.0, -17.6)]]:
		var bm := BoxMesh.new(); bm.size = b[1] - b[0]; var bi := MeshInstance3D.new(); bi.mesh = bm; bi.position = (b[0] + b[1]) * 0.5; bi.layers = 32; bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; own(bi, slabs, "Slab%d" % slabs.get_child_count())
		if b[1].y > 3.0: var oc := OccluderInstance3D.new(); var bo := BoxOccluder3D.new(); bo.size = bm.size; oc.occluder = bo; oc.position = bi.position; own(oc, slabs, "Hides%d" % slabs.get_child_count())
	# ---- the clips cut from the performance, as editable animations; player.gd blends them
	top = player; var lib := AnimationLibrary.new()
	for c in J.clips:
		var k = J.clips[c]; var an := Animation.new(); var fr: int = k.frames; an.length = k.length; an.loop_mode = Animation.LOOP_LINEAR if k.loop else Animation.LOOP_NONE; var ro := by(k.rot).to_float32_array(); var po := by(k.pos).to_float32_array(); var st: float = k.length / (fr if k.loop else fr - 1)
		for i in nb:
			var a := an.add_track(Animation.TYPE_ROTATION_3D); an.track_set_path(a, "Explorer/Skeleton3D:" + S.names[i]); an.track_set_interpolation_loop_wrap(a, k.loop); var b := an.add_track(Animation.TYPE_POSITION_3D); an.track_set_path(b, "Explorer/Skeleton3D:" + S.names[i]); an.track_set_interpolation_loop_wrap(b, k.loop)
			for f in fr: var q := (f * nb + i) * 4; an.rotation_track_insert_key(a, f * st, Quaternion(ro[q], ro[q + 1], ro[q + 2], ro[q + 3]).normalized()); var u := (f * nb + i) * 3; an.position_track_insert_key(b, f * st, Vector3(po[u], po[u + 1], po[u + 2]))
		lib.add_animation(c, an)
	ResourceSaver.save(lib, "res://assets/clips.res", ResourceSaver.FLAG_COMPRESS); lib.take_over_path("res://assets/clips.res"); var ap: AnimationPlayer = own(AnimationPlayer.new(), player, "AnimationPlayer"); ap.add_animation_library("", lib)
	var folds := {}; for c in J.clips: folds[c] = Vector2i(int(J.clips[c].vat[0]), int(J.clips[c].vat[1]))
	player.set("folds", folds); player.set("walk_speed", J.walk_speed); player.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; player.collision_layer = 2; player.collision_mask = 1
	var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.27; cap.height = 1.97; cs.shape = cap; cs.position.y = 0.735;      # its round end lies below the floor: whatever stands on the floor meets an upright side and cannot get under him
	own(cs, player, "Body")
	top = root3
	# ---- lights
	var L := own(Node3D.new(), root3, "Lights")
	var door := SpotLight3D.new(); door.position = Vector3(0.55, 3.60, -1.63); door.rotation_degrees.x = -90; door.spot_angle = 79; door.spot_angle_attenuation = 0.7; door.spot_range = 16; door.spot_attenuation = 1.9; door.light_color = Color(1.0, 0.63, 0.30); door.light_energy = 15; door.shadow_enabled = true; door.shadow_bias = 0.03; door.shadow_normal_bias = 1.0; door.light_size = 0.03; door.light_volumetric_fog_energy = 1.0; door.shadow_caster_mask = 32; own(door, L, "DoorLamp")
	for i in 2:
		var t := AreaLight3D.new(); t.area_size = Vector2(0.05, 1.2); t.area_range = 11.0; t.area_attenuation = 1.0; t.position = [Vector3(0.55, 2.84, 3.55), Vector3(0.55, 2.88, 10.5)][i]; t.rotation_degrees.x = -90; t.light_color = Color(0.90, 1.0, 0.88); t.light_energy = [4.6, 3.2][i]; t.light_specular = 0.55; t.shadow_enabled = true; t.shadow_blur = 0.35; t.light_volumetric_fog_energy = 0.7; t.shadow_caster_mask = 32; own(t, L, ["TubeNear", "TubeFar"][i])
	var post := SpotLight3D.new(); post.position = Vector3(-9.42, 6.18, -7.02); post.rotation_degrees.x = -90; post.spot_angle = 84; post.spot_angle_attenuation = 0.6; post.spot_range = 40; post.spot_attenuation = 1.5; post.light_color = Color(0.72, 0.86, 1.0); post.light_energy = 34; post.shadow_enabled = true; post.light_size = 0.05; post.light_volumetric_fog_energy = 0.5; post.shadow_caster_mask = 32; own(post, L, "PostLamp")
	var sig := OmniLight3D.new(); sig.position = Vector3(-5.95, 4.35, -30.6); sig.omni_range = 14; sig.light_color = Color(1, 0.06, 0.03); sig.light_energy = 2.0; sig.light_volumetric_fog_energy = 0.7; own(sig, L, "SignalGlow")
	top = player; var ba := BoneAttachment3D.new(); ba.bone_name = "flashlight"; own(ba, skel, "TorchMount"); var torch := SpotLight3D.new(); torch.position = Vector3(0, 0.205, 0); torch.rotation_degrees.x = 90; torch.spot_angle = 27; torch.spot_angle_attenuation = 0.35; torch.spot_range = 45; torch.spot_attenuation = 1.45; torch.light_color = Color(1.0, 0.95, 0.86); torch.light_energy = 105; torch.shadow_enabled = true; torch.shadow_bias = 0.02; torch.light_projector = tex("torch_cookie.png"); torch.light_volumetric_fog_energy = 0.72; torch.light_size = 0.012; torch.shadow_caster_mask = 64; own(torch, ba, "TorchLight")
	var cone := CylinderMesh.new(); cone.height = 3.2; cone.bottom_radius = 0.021; cone.top_radius = 0.021 + 0.30 * 3.2; cone.cap_top = false; cone.cap_bottom = false; cone.radial_segments = 64; cone.rings = 24
	var ch := ArrayMesh.new(); var ca := cone.get_mesh_arrays(); var cv: PackedVector3Array = ca[Mesh.ARRAY_VERTEX]; for i in cv.size(): cv[i].y += 1.6
	ca[Mesh.ARRAY_VERTEX] = cv; ch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ca); var hz := MeshInstance3D.new(); hz.mesh = ch; hz.material_override = shader_mat("beam", {"gain": 1.7, "noise_tex": tex("noise.png")}, "fx_beam"); hz.position = Vector3(0, 0.202, 0); hz.layers = 4; hz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own(hz, ba, "BeamHaze")
	var spill := OmniLight3D.new(); spill.position = Vector3(0, 0.235, 0); spill.omni_range = 0.85; spill.omni_attenuation = 1.6; spill.light_color = Color(1.0, 0.93, 0.82); spill.light_energy = 0.15; spill.light_cull_mask = 512; spill.light_specular = 0.6; spill.light_size = 0.03; spill.light_volumetric_fog_energy = 0.0; own(spill, ba, "LensSpill")      # light scattered back by the wet air in front of the lens
	top = root3; var bounce := OmniLight3D.new(); bounce.omni_range = 7; bounce.omni_attenuation = 1.3; bounce.light_specular = 0.0; bounce.light_color = Color(1.0, 0.86, 0.70); bounce.light_volumetric_fog_energy = 0.0; own(bounce, L, "TorchBounce")
	# ---- atmosphere
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.0065, 0.0095, 0.0145); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0, 0, 0); e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.8
	e.ssao_enabled = true; e.ssao_radius = 0.55; e.ssao_intensity = 2.6; e.ssao_power = 1.4; e.ssao_light_affect = 0.12; e.ssil_enabled = true; e.ssil_radius = 2.6; e.ssil_intensity = 1.1; e.glow_enabled = true; e.glow_intensity = 0.55; e.glow_bloom = 0.0; e.glow_hdr_threshold = 1.1; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.volumetric_fog_enabled = true; e.volumetric_fog_density = 0.010; e.volumetric_fog_albedo = Color(0.88, 0.93, 1.0); e.volumetric_fog_anisotropy = 0.55; e.volumetric_fog_length = 42.0; e.volumetric_fog_detail_spread = 1.8; e.volumetric_fog_ambient_inject = 0.0; e.volumetric_fog_temporal_reprojection_amount = 0.85; we.environment = e; own(we, root3, "WorldEnvironment")
	var air := own(Node3D.new(), root3, "Atmosphere")
	for x in [["MistTracks", Vector3(-9.0, 1.4, -6.0), Vector3(14, 5.0, 46), 0.040, 1.3], ["MistForecourt", Vector3(5.0, 1.4, 1.0), Vector3(20, 5, 30), 0.010, 2.0], ["MistHall", Vector3(2.4, 1.6, -8.4), Vector3(8.4, 4.4, 12.4), 0.012, 3.0]]:
		var fv := FogVolume.new(); fv.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX; fv.position = x[1]; fv.size = x[2]; fv.material = shader_mat("mist", {"noise_tex": noise, "density": x[3], "height": x[4]}, x[0]); own(fv, air, x[0])
	var quad := QuadMesh.new(); quad.size = Vector2(1, 1); var rng := RandomNumberGenerator.new(); rng.seed = 5
	var mm := func(nm: String, sh: String, cnt: int, pts, box: AABB) -> void:
		var q := quad.duplicate(); q.material = shader_mat(sh, common, nm.to_lower()); var u := MultiMesh.new(); u.transform_format = MultiMesh.TRANSFORM_3D; u.use_custom_data = true; u.mesh = q; u.instance_count = cnt
		for i in cnt: u.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())); u.set_instance_transform(i, Transform3D(Basis(), pts[i] if pts != null else Vector3.ZERO))
		var f := "res://assets/%s.res" % nm.to_lower(); ResourceSaver.save(u, f, ResourceSaver.FLAG_COMPRESS); u.take_over_path(f); var mi := MultiMeshInstance3D.new(); mi.multimesh = u; mi.custom_aabb = box; mi.layers = 4; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own(mi, air, nm)
	var spl := v3(J.splash); var dri := v3(J.drip); var ahead := AABB(Vector3(-16, -2, -18), Vector3(26, 12, 28)); var behind := AABB(Vector3(-16, -2, 0), Vector3(26, 12, 24))
	mm.call("Rain", "rain", 34000, null, ahead); mm.call("Splashes", "splash", 9000, spl.slice(0, 9000), ahead); mm.call("Drips", "drip", 90, dri.slice(0, 90), ahead)
	# the stretch of platform walked before t = 0; hidden once it is behind the camera
	mm.call("RainBehind", "rain", 13000, null, behind); mm.call("SplashesBehind", "splash", spl.size() - 9000, spl.slice(9000), behind); mm.call("DripsBehind", "drip", dri.size() - 90, dri.slice(90), behind); var rb: ShaderMaterial = (air.get_node("RainBehind") as MultiMeshInstance3D).multimesh.mesh.material; rb.set_shader_parameter("span", Vector2(-19.0, -9.0)); ResourceSaver.save(rb, "res://materials/rainbehind.tres")
	# ---- wet-floor mirror
	var sv := SubViewport.new(); sv.size = Vector2i(960, 540); sv.use_hdr_2d = true; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sv.positional_shadow_atlas_size = 2048; sv.positional_shadow_atlas_16_bits = true; own(sv, root3, "FloorMirror"); var mc := Camera3D.new(); mc.cull_mask = 1; mc.near = 0.05; mc.far = 120; var me := Environment.new(); me.background_mode = Environment.BG_COLOR; me.background_color = Color(0.006, 0.009, 0.014); me.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; me.ambient_light_color = Color(0, 0, 0); me.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; me.tonemap_mode = Environment.TONE_MAPPER_LINEAR; mc.environment = me; own(mc, sv, "MirrorCamera")
	# ---- finishing pass
	var cl := CanvasLayer.new(); own(cl, root3, "Finish"); cl.layer = 0; var cr2 := ColorRect.new(); cr2.set_anchors_preset(Control.PRESET_FULL_RECT); cr2.mouse_filter = Control.MOUSE_FILTER_IGNORE; var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/grade.gdshader"); cr2.material = gm; own(cr2, cl, "Grade")
	# ---- what the player and the camera bump into (Blender axes: x, y along the platform, z up)
	var body: StaticBody3D = own(StaticBody3D.new(), root3, "Collision"); body.collision_layer = 1; body.collision_mask = 0
	for b in J.collision.box:
		var lo := Vector3(b[0], b[2], -b[4]); var hi := Vector3(b[3], b[5], -b[1]); var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = hi - lo; c.shape = bs; c.position = (lo + hi) * 0.5; own(c, body, "Wall%d" % body.get_child_count())
	for h in J.collision.hull:
		var pts := PackedVector3Array(); for q in h.p: pts.append(Vector3(q[0], 0.0, -q[1])); pts.append(Vector3(q[0], h.z, -q[1]))
		var c := CollisionShape3D.new(); var cx := ConvexPolygonShape3D.new(); cx.points = pts; c.shape = cx; own(c, body, String(h.name).replace(".", "p") + "_c")
	var ground := CollisionShape3D.new(); var gb := BoxShape3D.new(); gb.size = Vector3(60, 0.4, 90); ground.shape = gb; ground.position = Vector3(0, -0.2, -4); own(ground, body, "Ground")
	# layer 12: everything the distant yard lamp may light. The pack's front pocket faces away from it, and at that range the shadow map is too coarse to say so.
	for r in [root3, player, master]:
		for gi_ in r.find_children("*", "GeometryInstance3D", true, false):
			if not String(gi_.name).contains("pocket"): gi_.layers |= 2048
	post.light_cull_mask = 2048
	save(root3, "res://world/station.tscn"); save(player, "res://player/player.tscn"); save(master, "res://master/master.tscn")
	# ---- the game itself
	var main := Node3D.new(); main.name = "Main"; main.set_script(load("res://core/game.gd")); top = main
	for x in [["Station", "res://world/station.tscn", Transform3D.IDENTITY], ["StationMaster", "res://master/master.tscn", Transform3D(Basis(Vector3.UP, deg_to_rad(-7.0)), Vector3(0.98, 0, -9.45))], ["Player", "res://player/player.tscn", Transform3D(Basis(), Vector3(0.05, 0, 11.6))]]:
		var n: Node3D = (load(x[1]) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE); own(n, main, x[0]); n.transform = x[2]
	var cam := Camera3D.new(); cam.set_script(load("res://player/camera_rig.gd")); cam.near = 0.05; cam.far = 160.0; cam.keep_aspect = Camera3D.KEEP_HEIGHT; cam.fov = 43.0; cam.current = true; cam.cull_mask = 0xFFFFF; var at := CameraAttributesPractical.new(); at.dof_blur_far_enabled = true; at.dof_blur_amount = 0.035; cam.attributes = at; own(cam, main, "Camera3D")
	var snd := Node.new(); snd.set_script(load("res://audio/sound.gd")); own(snd, main, "Sound"); var hud := CanvasLayer.new(); hud.layer = 5; hud.set_script(load("res://ui/hud.gd")); own(hud, main, "Hud")
	save(main, "res://core/main.tscn"); quit()
