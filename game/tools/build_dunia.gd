extends SceneTree
# Assembles a world of chapters two and three from the buffers of blender/h10_dunia.py -> res://lite/<world>.tscn and res://lite/bab<n>.tscn. People, clips, camera and sound are the ones of the station.
#   godot --path game --rendering-method gl_compatibility -s res://tools/build_dunia.gd -- <folder with build.json + geo.bin> <world> <chapter> <number of the shader variant>
var J: Dictionary; var bin: PackedByteArray; var top: Node; var mats := {}; var look := {}; var world := ""; var wn := 1; var D: Dictionary
const DEPTH := 1 << 19
func by(r) -> PackedByteArray: return bin.slice(int(r[0]), int(r[0]) + int(r[1]))
func far(m: Dictionary) -> Dictionary: 
	var o := {}
	for x in m.get("far", []): o[float(x[0])] = by(x[1]).to_int32_array()
	return o      # lighter triangles for a distance
func own(n: Node, p: Node, nm := "") -> Node:
	if nm != "": n.name = nm
	p.add_child(n); n.owner = top; return n
func dir() -> String: return "res://lite/%s/" % world
func keep(r: Resource, f: String) -> Resource: ResourceSaver.save(r, f, ResourceSaver.FLAG_COMPRESS); r.take_over_path(f); return r
func save(n: Node, f: String) -> void: var pk := PackedScene.new(); var e := pk.pack(n); print("pack ", f, " ", e, " ", ResourceSaver.save(pk, f))
func tex(n: String) -> Texture2D: return load("res://lite/textures/%s.png" % n)
func shader(n: String) -> Shader: return load("res://lite/shaders/w%d/%s.gdshader" % [wn, n]) if ResourceLoader.exists("res://lite/shaders/w%d/%s.gdshader" % [wn, n]) else load("res://lite/shaders/%s.gdshader" % n)
func mat(sh: String, p: Dictionary, nm: String) -> ShaderMaterial:
	if mats.has(nm): return mats[nm]
	var m := ShaderMaterial.new(); m.shader = shader(sh)
	for k in p: m.set_shader_parameter(k, p[k])
	m.render_priority = -100 if sh == "sky" else 15 if sh in ["leaf", "sungai", "lewat_tanah"] else -10 if nm.begins_with("penelepon") else 0
	keep(m, dir() + "materials/%s.tres" % nm); mats[nm] = m; return m
func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func pos(q: Array) -> Vector3: return Vector3(q[0], q[2], -q[1])
func place(a: String, b: String, k: float) -> Dictionary: return {"air_a": look["vol_" + a], "lo_a": look["box_" + a][0], "hi_a": look["box_" + a][1], "zone_a": zi(a), "air_b": look["vol_" + b], "lo_b": look["box_" + b][0], "hi_b": look["box_" + b][1], "zone_b": zi(b), "zone_k": k}
var order: Array = []; func zi(z: String) -> int: return maxi(order.find(D.get("udara_zona", {}).get(z, z)), 0)
func variants() -> void:      # the shaders again, told which world they are in
	DirAccess.make_dir_recursive_absolute("res://lite/shaders/w%d" % wn)
	for f in DirAccess.get_files_at("res://lite/shaders"):
		if not f.ends_with(".gdshader") or f.begins_with("depth") or f in ["blob.gdshader", "halo.gdshader"]: continue
		var s := FileAccess.get_file_as_string("res://lite/shaders/" + f); if not s.contains("common.gdshaderinc") and not s.contains("character.gdshaderinc") and not s.contains("world.gdshaderinc"): continue
		var i := s.find("shader_type spatial;") + 20; var o := FileAccess.open("res://lite/shaders/w%d/%s" % [wn, f], FileAccess.WRITE); o.store_string("// written by tools/build_dunia.gd from ../%s\n" % f + s.substr(0, i) + "\n#define WORLD %d" % wn + s.substr(i)); o.close()
func caller(crowd: Dictionary, neck: Array) -> void:      # he stands where the station master stands: same node, same head that turns, other clothes, other mind
	var was := top; var m: Node3D = (load("res://lite/master.tscn") as PackedScene).instantiate(); var head: Node3D = m.get_node("Head"); for c in m.get_children() + head.get_children(): if c is MeshInstance3D: c.get_parent().remove_child(c); c.free()
	m.name = "StationMaster"; m.set_script(load("res://master/penelepon.gd")); top = m; head.position = pos(neck); var p := {"noise_tex": tex("noise"), "cookie": tex("torch_cookie"), "tex_a": tex("denim_fabric_04_a"), "tex_b": tex("denim_fabric_04_b"), "soaked": 1.0}; p.merge(place(D.udara.keys()[0], D.udara.keys()[0], 0.0))
	for k in [["badan", m], ["kepala", head]]:
		for d in ["badan", "bayang"]:
			var mi := MeshInstance3D.new(); mi.mesh = (load(crowd["penelepon." + k[0]][d]) as ArrayMesh).duplicate(); if d == "badan": mi.mesh.surface_set_material(0, mat("chr_alone", p, "penelepon"))
			else: mi.layers = DEPTH
			keep(mi.mesh, dir() + "meshes/penelepon_%s_%s.res" % [k[0], d]); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.name = d.capitalize() + k[0].capitalize(); own(mi, k[1])
	for x in m.find_children("*", "", true, false): x.owner = m
	save(m, "res://lite/penelepon.tscn"); top = was; crowd.erase("penelepon.badan"); crowd.erase("penelepon.kepala")
func _init() -> void:
	var a := OS.get_cmdline_user_args(); world = a[1]; wn = int(a[3]); if a[0] == "varian": variants(); quit(); return
	J = JSON.parse_string(FileAccess.get_file_as_string(a[0] + "/build.json")); bin = FileAccess.get_file_as_bytes(a[0] + "/geo.bin"); D = J.dunia; order = D.urutan
	for d in ["materials", "meshes", "data"]: DirAccess.make_dir_recursive_absolute(dir() + d)
	for z in D.udara:
		if J.has("map_" + z): var m = J["map_" + z]; look["map_" + z] = keep(ImageTexture.create_from_image(Image.create_from_data(int(m.w), int(m.h), false, Image.FORMAT_RGBA8, by(m.d))), dir() + "data/light_%s.res" % z)
		var v = J["vol_" + z]; var d := by(v.d); var sl := int(v.n[0]) * int(v.n[1]) * 8; var im: Array[Image] = []
		for k in int(v.n[2]) * 4: im.append(Image.create_from_data(int(v.n[0]), int(v.n[1]), false, Image.FORMAT_RGBAH, d.slice(k * sl, (k + 1) * sl)))
		var t := ImageTexture3D.new(); t.create(Image.FORMAT_RGBAH, int(v.n[0]), int(v.n[1]), int(v.n[2]) * 4, false, im); look["vol_" + z] = keep(t, dir() + "data/air_%s.res" % z); look["box_" + z] = [v3(v.box[0]), v3(v.box[1])]
	var noise := tex("noise"); var cookie := tex("torch_cookie"); var channels := {}
	for z in order:
		var c: Array = []
		for g in 3: var e = D.zona[z][g]; c.append("" if e == null else String(e[0]) if e[0] is String else String(e[0][0]))
		c.append(float(D.get("langit_zona", {}).get(z, 1.0))); channels[z] = c
	var spots := func(z: String, g: int) -> PackedVector3Array: var n: String = channels[z][g]; var L: Array = D.lamps[n] if n != "" else [[0, 0, -90]]; return PackedVector3Array([pos(L[0]), pos(L[-1])])
	var station := func(m: Dictionary) -> ShaderMaterial:
		var z: String = m.group; var p := {"noise_tex": noise, "cookie": cookie, "zone": zi(z)}
		if m.shader == "leaf": return mat("leaf", {}, "leaf")
		if m.shader == "kaca": return mat("kaca", p, "kaca_" + z)
		if m.shader != "flat": p.merge({"tex_a": tex(m.mat + "_a"), "tex_b": tex(m.mat + "_b")})
		if m.shader in ["wall_map", "solid_map"]: p["light_tex"] = look["map_" + z]
		p["wet_all"] = float(D.get("basah_zona", {}).get(z, 0.12)); p.merge({"lamp_a": spots.call(z, 0), "lamp_b": spots.call(z, 1), "lamp_c": spots.call(z, 2)}); return mat(m.shader, p, String(m.name))
	var root3 := Node3D.new(); root3.name = "Station"; root3.set_script(load("res://lite/%s.gd" % world)); top = root3; var st := own(Node3D.new(), root3, "Station"); var zone := {}
	for z in order + D.get("tambahan", []) + ["depth"]: zone[z] = own(Node3D.new(), st, String(z).capitalize())
	var props := own(Node3D.new(), root3, "Props"); for n in D.props: var q = D.props[n]; var h: Node3D = own(Node3D.new(), props, n); h.position = pos(q.at); h.rotation_degrees.y = q.rz; h.visible = not q.has("hidden"); zone["prop." + n] = h
	var home := func(n: String) -> String:      # whose air lights a thing that moves
		if D.get("rumah", {}).has(n): return D.rumah[n]
		var p := pos(D.props[n].at); var best := ""; var bd := 1e9
		for z in D.udara: var lo: Vector3 = look["box_" + z][0]; var hi: Vector3 = look["box_" + z][1]; var q := Vector3(p.x, -p.z, p.y); var dd := (q - q.clamp(lo, hi)).length(); if dd < bd: bd = dd; best = z
		return best
	var crowd := {}
	for m in J.meshes:
		var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = by(m.v).to_vector3_array(); ar[Mesh.ARRAY_NORMAL] = by(m.n).to_vector3_array(); ar[Mesh.ARRAY_INDEX] = by(m.i).to_int32_array(); var depth: bool = String(m.shader).begins_with("depth"); var fl := 0
		if not depth:
			ar[Mesh.ARRAY_TEX_UV] = by(m.uv).to_vector2_array(); ar[Mesh.ARRAY_TEX_UV2] = by(m.uv2).to_vector2_array(); ar[Mesh.ARRAY_TANGENT] = by(m.t).to_float32_array(); ar[Mesh.ARRAY_CUSTOM0] = by(m.c0).to_float32_array(); fl = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
			if m.has("col"): ar[Mesh.ARRAY_COLOR] = by(m.col).to_color_array()
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], far(m), fl); var who: String = m.group; var f := dir() + "meshes/%s_%s.res" % [who.replace(".", "_"), String(m.name).replace("-", "m").replace(".", "_")]
		if who.begins_with("orang."):
			if depth: am.surface_set_material(0, mat("depth_skin", {}, "depth_orang"))
			keep(am, f); var k := who.substr(6); if not crowd.has(k): crowd[k] = {}
			crowd[k]["bayang" if depth else "badan"] = f; continue
		var x: ShaderMaterial
		if depth: x = mat("depth", {}, "depth")
		elif m.shader == "glow": x = mat("glow", {"colour": Color(1.0, 0.70, 0.38), "energy": 0.0}, "glow_" + m.mat)
		elif who.begins_with("prop."):
			var z: String = home.call(who.substr(5)); var p := {"noise_tex": noise, "cookie": cookie, "skinned": false}; p.merge(place(z, z, 0.0)); if m.mat != "": p.merge({"tex_a": tex(m.mat + "_a"), "tex_b": tex(m.mat + "_b")})
			x = mat(m.shader, p, "benda_%s_%s_%s" % [z, m.shader, m.mat])
		else: x = station.call(m)
		am.surface_set_material(0, x); keep(am, f); var mi := MeshInstance3D.new(); mi.mesh = am; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.name = (String(m.mat) if m.shader == "glow" else String(m.name)).replace(".", "_"); if depth: mi.layers = DEPTH
		own(mi, zone[who]); if who.begins_with("prop.") and am.get_aabb().size.length() < 0.35: mi.visibility_range_end = 14.0; mi.visibility_range_end_margin = 0.5      # three pixels at most
	# ---- people who sit and stand there: every kind drawn once, body and head apart so that heads can turn
	root3.set("crowd", crowd); var who_mat := {}; for z in D.udara: var p := {"noise_tex": noise, "cookie": cookie, "skinned": false}; p.merge(place(z, z, 0.0)); p.merge({"tex_a": tex("denim_fabric_04_a"), "tex_b": tex("denim_fabric_04_b")}); who_mat[z] = mat("chr_crowd", p, "orang_" + z)
	root3.set("crowd_mats", who_mat); root3.set("necks", J.get("leher", {}))
	if crowd.has("penelepon.badan"): caller(crowd, J.leher.penelepon)
	var quad := QuadMesh.new(); quad.size = Vector2(1, 1); var halos := own(Node3D.new(), root3, "Halos")
	for n in D.lamps:
		if n in D.get("tanpa_halo", []): continue
		for i in D.lamps[n].size(): var h := MeshInstance3D.new(); var sz: float = D.get("halo", {}).get(n, 1.5); h.mesh = quad; h.position = pos(D.lamps[n][i]); h.material_override = mat("halo", {"colour": Vector3(1.0, 0.66, 0.34), "energy": 0.0, "size": sz}, "halo_%s_%d" % [n, i]); h.custom_aabb = AABB(Vector3.ONE * -sz * 0.5, Vector3.ONE * sz); h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own(h, halos, "L_%s_%d" % [n, i])
	var bq := QuadMesh.new(); bq.size = Vector2(2, 2); var sky := MeshInstance3D.new(); sky.mesh = bq; sky.material_override = mat("sky", {}, "sky"); sky.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400)); sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own(sky, root3, "Sky")
	# ---- rain
	var R = J.rain_top; var roofs := keep(ImageTexture.create_from_image(Image.create_from_data(int(R.w), int(R.h), false, Image.FORMAT_RH, by(R.d))), dir() + "data/roofs.res"); var rng := RandomNumberGenerator.new(); rng.seed = 5
	var rq := quad.duplicate(); rq.material = mat("rain", {"roof_tex": roofs, "LO": Vector2(R.box[0][0], R.box[0][1]), "HI": Vector2(R.box[1][0], R.box[1][1])}, "rain"); var u := MultiMesh.new(); u.transform_format = MultiMesh.TRANSFORM_3D; u.use_custom_data = true; u.mesh = rq; u.instance_count = int(D.get("hujan", 6000))
	for i in u.instance_count: u.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())); u.set_instance_transform(i, Transform3D())
	keep(u, dir() + "data/rain.res"); var rm := MultiMeshInstance3D.new(); rm.multimesh = u; rm.custom_aabb = AABB(Vector3(-60, -20, -120), Vector3(120, 60, 180)); rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own(rm, root3, "Rain")
	var pl := PlaneMesh.new(); pl.size = Vector2(1.5, 1.5)
	for n in ["Blob", "BlobMaster"]: var b := MeshInstance3D.new(); b.mesh = pl; b.material_override = mat("blob", {}, "blob"); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own(b, root3, n)
	var sv := SubViewport.new(); sv.size = Vector2i(512, 512); sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sv.positional_shadow_atlas_size = 0; own(sv, root3, "TorchMap"); var ec := Camera3D.new(); ec.fov = 54.6; ec.near = 0.12; ec.far = 24.0; ec.cull_mask = DEPTH; var ee := Environment.new(); ee.background_mode = Environment.BG_COLOR; ee.background_color = Color(1, 1, 1); ec.environment = ee; own(ec, sv, "TorchEye")
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.0, 0.0, 0.0); e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0, 0, 0); e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; we.environment = e; own(we, root3, "WorldEnvironment")
	# ---- the land outside
	for x in D.get("luar", []):
		var mi := MeshInstance3D.new(); if x.jenis == "tanah": var g := PlaneMesh.new(); g.size = Vector2(x.ukuran[0], x.ukuran[1]); mi.mesh = g; mi.material_override = mat("lewat_tanah", {"noise_tex": noise}, "lewat_tanah")
		elif x.jenis == "sungai": var g := PlaneMesh.new(); g.size = Vector2(x.ukuran[0], x.ukuran[1]); mi.mesh = g; mi.material_override = mat("sungai", {"noise_tex": noise}, "sungai")
		else: var g := QuadMesh.new(); g.size = Vector2(x.ukuran[0], x.ukuran[1]); g.subdivide_width = 35; g.subdivide_depth = 3; mi.mesh = g; mi.rotation_degrees.y = x.get("putar", 90.0); mi.material_override = mat("lewat_pohon", {"noise_tex": noise, "tall": float(x.tinggi), "seed": float(x.benih)}, "lewat_pohon_%d" % int(x.benih * 10)); mi.material_override.render_priority = clampi(20 + int(Vector2(x.di[0], minf(x.di[1], 0.0) if float(x.di[1]) < 40.0 else x.di[1] - 40.0).length()), 20, 110)      # after everything near, the closest row first
		mi.position = pos(x.di); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own(mi, zone[order[0]], "%s_%d" % [x.jenis, zone[order[0]].get_child_count()])
	# ---- what the station borrows for the last scenes: the train from close by, and a cap
	for n in ["loko", "gerbong", "topi"]:
		if not D.props.has(n) or world != "kali": continue
		var from: Node = root3.get_node("Props/" + n); var r := Node3D.new(); r.name = n.capitalize() + "63"; top = r
		for m in from.get_children(): if m is MeshInstance3D: var c: MeshInstance3D = m.duplicate(); r.add_child(c); c.owner = r
		save(r, "res://lite/%s63.tscn" % n); top = root3
	# ---- walls
	var solid := func(p: Node, nm: String, list: Array) -> StaticBody3D:
		var body: StaticBody3D = own(StaticBody3D.new(), p, nm); body.collision_layer = 1; body.collision_mask = 0
		for b in list: var lo := Vector3(b[0], b[2], -b[4]); var hi := Vector3(b[3], b[5], -b[1]); var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = hi - lo; c.shape = bs; c.position = (lo + hi) * 0.5; own(c, body, "Wall%d" % body.get_child_count())
		return body
	solid.call(root3, "Collision", D.box); var under: StaticBody3D = solid.call(root3, "Floors", D.floor); under.collision_layer = 8
	for n in D.props: if D.props[n].has("size"): solid.call(zone["prop." + n], "Leaf", [D.props[n].size])
	var edge: StaticBody3D = solid.call(root3, "Edge", D.edge); edge.collision_layer = 4; if D.has("tirai"): (solid.call(root3, "Tirai", D.tirai) as StaticBody3D).collision_layer = 16      # felt by the camera only
	for n in D.bars: var bar: StaticBody3D = solid.call(root3, "Bar_" + n, D.bars[n]); bar.collision_layer = 4
	root3.set("world", wn); root3.set("ground", D.height); root3.set("lamps_at", D.lamps); root3.set("channels", channels); root3.set("zones", order); root3.set("people", D.get("orang", []))
	root3.set("doors", D.props.keys().filter(func(n: String) -> bool: return D.props[n].has("open")).reduce(func(d: Dictionary, n: String) -> Dictionary: d[n] = Vector2(D.props[n].rz, D.props[n].open); return d, {})); var boxes := {}; for z in D.udara: boxes[z] = place(z, z, 0.0)
	root3.set("places", boxes); save(root3, "res://lite/%s.tscn" % world)
	# ---- the game
	var main := Node3D.new(); main.name = "Main"; main.set_script(load("res://core/game.gd")); main.set("part", int(a[2])); top = main; var was: Node = (load("res://lite/main.tscn") as PackedScene).instantiate()
	for x in [["Station", "res://lite/%s.tscn" % world], ["StationMaster", "res://lite/%s.tscn" % ("penelepon" if ResourceLoader.exists("res://lite/penelepon.tscn") else "master")], ["Player", "res://lite/player.tscn"]]: var n: Node3D = (load(x[1]) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE); own(n, main, x[0])
	var c0: Camera3D = was.get_node("Camera3D"); var cam := Camera3D.new(); cam.set_script(c0.get_script()); cam.near = c0.near; cam.far = maxf(c0.far, 160.0); cam.fov = c0.fov; cam.current = true; cam.cull_mask = c0.cull_mask; own(cam, main, "Camera3D")
	var snd := Node.new(); snd.set_script(load("res://audio/sound.gd")); own(snd, main, "Sound"); var hud := CanvasLayer.new(); hud.layer = 5; hud.set_script(load("res://ui/hud.gd")); own(hud, main, "Hud"); save(main, "res://lite/bab%s.tscn" % a[2]); quit()
