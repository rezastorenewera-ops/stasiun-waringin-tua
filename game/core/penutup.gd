extends "res://core/bab.gd"
## The last scene, "04.12": the rain is over, KA 63 stands at track one, and everybody has gone home.
const Book = preload("res://core/warisan.gd")
const One = preload("res://core/chapter.gd"); const WARM_AT := [[Vector3(0.6, 1.5, 9.0), 0.0], [Vector3(0.6, 1.5, 6.0), 1.4], [Vector3(0.6, 1.5, 5.0), 3.1], [Vector3(5.2, 1.5, 11.0), 0.6], [Vector3(7.4, 1.5, 4.0), 0.0]]
const DOORS := ["pintu_hall", "pintu_loket", "pintu_kantor", "pintu_peron", "gerbang"]; const COLLIDE := 5
var prints: MultiMeshInstance3D = null; var cap: Node3D = null; var shot := -1
func _init() -> void: Words = preload("res://core/words4.gd"); part = 4; spots = One.SPOTS
func links() -> Array: return One.LINKS
func layout() -> void:
	thing("kereta", station.DOOR63 + Vector3(-0.25, 1.3, 0), func() -> String: return "Lihat ke dalam", look_in, 2.1)
	thing("topi", Vector3(5.62, 0.86, 9.30), func() -> String: return "" if has("topi") else "Lihat topi merah", func() -> void: work(find("topi").at, 1.4, func() -> void: f.topi = true; hud.tell("Topi Pak Suroyo. Kayak baru aja dilepas.", 3.8)))
	thing("buku", Vector3(6.12, 0.82, 9.22), func() -> String: return "" if has("tulis") else "Tulis baris terakhir" if has("buku") else "Baca buku dinas", book)
	thing("kamera", Vector3(0.55, 1.2, 14.3), func() -> String: return "Keluarkan kamera" if has("tulis") and not has("rekam") else "", record, 2.2)
	var bar := StaticBody3D.new(); bar.collision_layer = 4; bar.collision_mask = 0; station.add_child(bar); var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(4.0, 3.0, 0.2); cs.shape = bs; cs.position = Vector3(0.55, 1.5, 15.45); bar.add_child(cs)      # the way home is the end of the story, not a walk in the fields
	lay_prints(); cap = (load("res://lite/topi63.tscn") as PackedScene).instantiate(); station.get_node("Props").add_child(cap); cap.position = Vector3(5.62, 0.79, 9.30); cap.rotation.y = 0.5; var a: Dictionary = station.places["wing"]
	for m in cap.get_children(): if m is MeshInstance3D: var x: ShaderMaterial = m.mesh.surface_get_material(0).duplicate(); m.material_override = x; station.dress(x); station.map_into(x); for k in ["air_", "lo_", "hi_", "zone_"]: x.set_shader_parameter(k + "a", a[k + "a"]); x.set_shader_parameter(k + "b", a[k + "a"])
func rebuild() -> void:
	station.morning = 1.0 if has("tulis") else 0.62; station.park(true); master.call_off(); master.visible = false; station.darken(has("tulis")); station.yard_level = 0.0; station.door_level = 0.0; station.door_t = -1.0; station.signal_green(true); station.engine_to = 0.0; station.engine = 0.0
	for d in DOORS: station.set_open(d, 1.0); master.unlock(d)
	for n in station.house: station.lamp(n, n == "kantor" and not has("tulis"), true)
	for n in ["sekring", "papan", "peluit", "rantai", "papan_tangan"]: station.prop(n).visible = false
	for i in [1, 2, 3, 4]: station.prop("baterai_%d" % i).visible = false
	station.prop("tuas").rotation_degrees.x = -28.0; sound.wetness = 0.0; sound.loop("jangkrik", null, true, 1.0, -15.0)
func begin() -> void:
	fresh()
	if carried.get("ending",0) > 0: opening()
	else: pages(Told.BEFORE[4],opening)

func ending() -> int: return clampi(int(f.get("ending",0)),0,3)
func opening() -> void:
	f.ending = carried.get("ending",0)
	f.letters = carried.get("letters",{}).duplicate()
	player.draining = false; player.charge = maxf(float(carried.get("charge", 0.7)), 0.5); player.torch_up = false; player.lit = false; player.arm = 0.0; player.power = 0.0; player.collision_mask = COLLIDE; player.global_position = Vector3(1.2, 0, 2.4); player.yaw = 1.62; player.rotation.y = 1.62; cam.snap(player.global_position, 1.62); locked = true; player.control = false; hud.fade = 1.0; hud.fade_to = 1.0; aim("", false); keep("Peron", true)
	after(1.8, func() -> void: hud.card("Jam 04.12", 3.6, true)); after(6.6, func() -> void: hud.veil(0.0, 4.0)); after(9.6, free_hands); after(9.8, func() -> void: hud.tell("Hujannya udah berhenti.", 3.4)); after(14.0, func() -> void: hud.tell("KA 63 udah sampai. Pintunya kebuka.", 4.0)); after(18.8, func() -> void: hud.tell("Jejak kakinya semua ke arah gerbang. Mereka udah pulang.", 4.8); aim("Cek kantor kepala stasiun"))
func after_restore() -> void: player.collision_mask = COLLIDE; if not has("tulis"): aim("Tulis baris terakhir di buku dinas" if has("buku") else "Cek kantor kepala stasiun")
func events(dt: float) -> void:
	if has("tulis") and station.morning < 1.0: station.morning = minf(station.morning + dt * 0.05, 1.0)
	if player.global_position.z > 14.2 and absf(player.global_position.x - 0.55) < 1.4 and not has("tulis") and once("gerbang_%d" % int(clock / 14.0)): hud.tell("Nanti dulu. Masih ada yang harus kuberesin di kantornya.", 4.0)
func look_in() -> void: work(find("kereta").at, 1.2, func() -> void: hud.tell("Kosong. Bangkunya masih basah." if once("lihat") else "Udah nggak ada siapa-siapa.", 3.8))
func book() -> void:
	if not has("buku"): read("buku"); return
	var at: Vector3 = find("buku").at; locked = true; player.control = false; var d: Vector3 = at - player.global_position; player.face_to = clamp_yaw(atan2(-d.x, -d.z)); player.reach(at, true, 3.0)
	for t in [0.8, 1.6, 2.3]: after(t, func() -> void: sound.at("pensil", at, -11.0, randf_range(0.92,1.12)))
	after(3.2,finish_book)

func finish_book() -> void:
	free_hands()
	f.tulis = true
	read("tulis")
	if ending() > 0:
		var signature: String = ["","Penanggung jawab malam itu, Karsa.","Petugas jaga berikutnya, saya.","Tidak ada pewaris. Tiga bukti dilampirkan."][ending()]
		hud.note(Words.NOTES.tulis[0],Words.PAGE+"\n\n04.12   Enam puluh dua penumpang turun.\n"+signature)
func read_now(id: String) -> void:
	if id == "buku": f.buku = true; aim("Tulis baris terakhir di buku dinas", false)
func close() -> void:
	super.close(); if not has("tulis") or not once("selesai"): return
	after(0.8, func() -> void: station.lamp("kantor", false); sound.at("saklar", Vector3(5.6, 2.2, 9.0), -10.0)); after(1.6, func() -> void: station.darken(true); sound.at("saklar", Vector3(0.6, 2.8, 8.0), -8.0)); after(2.4, func() -> void: hud.tell(["Dinas selesai, Pak. Besok aku bawa buku ini ke koran.","Maaf, Mbah. Besok semua orang akan tahu.","Pak, pulanglah. Aku yang jaga mulai malam ini.","Ibu akan membawa ketiga bukti ini ke koran."][ending()], 4.5, "Nayla")); after(3.0, func() -> void: aim("Tinggalkan kamera di gerbang" if ending() == 2 else "Pulang lewat gerbang"); keep("Kantor", true))

# ---- the only film he takes himself
const SHOTS := [[Vector3(0.55, 1.62, 14.3), Vector3(0.1, 1.15, 2.0), 58.0, 7.0], [Vector3(0.55, 1.62, 13.9), Vector3(-3.6, 1.2, 4.0), 52.0, 5.5], [Vector3(0.55, 1.62, 12.6), Vector3(0.55, 1.35, 20.0), 56.0, 5.0]]
func record() -> void:
	f.rekam = true; aim("", false); hud.offer(""); locked = true; player.control = false; due.clear(); hud.tell("Bu, tolong simpan ini." if ending() == 2 else "Kameranya. Akhirnya kepakai juga.", 3.2,"Nayla"); after(3.4, func() -> void: hud.veil(1.0, 0.5)); after(4.4, func() -> void: film = 0.0; shot = -1)
# Hold the final composition on the consequences of the signature.
const FINAL_SHOT := {
	1:[Vector3(6.9,1.5,7.55),Vector3(5.67,0.91,9.28),46.0,5.0],
	2:[Vector3(0.56,1.51,12.8),Vector3(0.40,1.20,7.2),43.0,5.0],
	3:[Vector3(1.0,1.38,10.2),Vector3(0.55,1.1,16.0),54.0,5.0]}
const LAST_LINE := [
	"Peronnya kosong.\nKali ini nggak ada siapa-siapa di belakangmu.",
	"Di balik telepon yang sudah putus, Mbah mengetuk.",
	"Di rekaman terakhir, kamu masih berdiri di peron.",
	"Gerbang terbuka. Dari rumah, Ibu memanggil namamu."]

func cut_to(index: int) -> void:
	shot = index
	player.visible = false
	station.blobs[0].visible = false
	hud.veil(0.0,0.01)
	hud.fade = 0.0
	if index == 0:
		hud.rec(true,"04:26:10")
		sound.flat("rec",-8.0)
		sound.loop("pita",null,true,1.0,-18.0)
	elif index == 2:
		match ending():
			1:
				station.lamp("kantor",true,true)
				after(1.7,func() -> void: sound.at("ketuk",station.prop("gagang").global_position,-5.0))
			2:
				player.global_position = Vector3(0.4,0.0,7.2)
				player.yaw = 0.0
				player.rotation.y = 0.0
				player.face_to = 0.0
				player.reset_motion()
				player.visible = true
				station.blobs[0].visible = true
				after(2.2,func() -> void: sound.at("peluit",player.global_position+Vector3.UP,-12.0))
			3:
				sound.loop("jangkrik",null,true,1.0,-6.0)
				sound.at("gerbang_buka",Vector3(0.55,1.2,15.2),-10.0)

func replay(dt: float) -> void:
	film += dt; var t := film; var i := 0
	while i < SHOTS.size() and t > SHOTS[i][3]: t -= SHOTS[i][3]; i += 1
	if i < SHOTS.size():
		var q: Array = FINAL_SHOT.get(ending(),SHOTS[i]) if i == 2 else SHOTS[i]
		if i != shot: cut_to(i)
		var w := Vector3(sin(film * 1.1) * 0.012, sin(film * 1.7) * 0.009, 0.0); var push := smoothstep(0.0, q[3], t)
		var dolly: Vector3 = (q[1] - q[0]).normalized() * (0.14 if i == 1 else 0.22) * push
		cam.post = [q[0] + w + dolly, q[1] + w * 1.5, q[2]]; hud.rec_time("04:26:10", film)
	elif shot < 99:
		shot = 99
		hud.rec(false,"")
		hud.fade = 1.0
		hud.veil(1.0,0.01)
		sound.loop("pita",null,false)
		sound.flat("padam",-12.0)
		after(1.8,func() -> void: hud.card(LAST_LINE[ending()],5.0,true))
		after(8.0,func() -> void: pages(final_pages(),the_end))

func final_pages() -> Array:
	if not ending(): return Told.AFTER
	var result: Array = Book.EPILOG[ending()].duplicate()
	if f.get("letters",{}).size() == Book.LETTERS.size(): result.append(Book.POSTSCRIPT[ending()])
	return result

func the_end() -> void:
	locked = true
	player.control = false
	var rows: Array = Words.END.duplicate(true)
	if ending(): rows[1][0] = Book.ENDINGS[ending()]
	var minutes := floori(game.elapsed/60.0)
	if minutes > 0: rows.append(["Waktu bermain   %d j   %02d m" % [floori(minutes/60.0),minutes%60],19])
	hud.credits(rows)
	forget()
	Settings.remember("tamat",true)
	game.pointer(true)
	finished.emit()
func lay_prints() -> void:      # two dozen people, from the train to the gate
	var rng := RandomNumberGenerator.new(); rng.seed = 62; var all: Array = []
	for i in 24:
		var way := [station.DOOR63 + Vector3(0.1, 0, rng.randf_range(-0.22, 0.22)), Vector3(rng.randf_range(-1.5, -0.7), 0, rng.randf_range(5.4, 7.0)), Vector3(rng.randf_range(-0.7, 1.2), 0, rng.randf_range(8.8, 10.4)), Vector3(rng.randf_range(0.0, 1.1), 0, 14.2), Vector3(rng.randf_range(-0.2, 1.3), 0, 18.0)]; var curve := Curve3D.new()
		for k in way.size(): var tan: Vector3 = ((way[mini(k + 1, 4)] - way[maxi(k - 1, 0)]) as Vector3) * 0.17; curve.add_point(way[k], -tan, tan)
		var stride := rng.randf_range(0.50, 0.68); var small := rng.randf_range(0.72, 1.0); var n := int(curve.get_baked_length() / stride)
		for k in n: var a := curve.sample_baked(k * stride); var d := (curve.sample_baked(k * stride + 0.05) - a).normalized(); var s := -1.0 if k % 2 == 0 else 1.0; all.append([Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z) - s * 0.10).scaled(Vector3(-s, 1, 1) * small), a + d.cross(Vector3.UP) * s * 0.095 + Vector3.UP * (0.006 + rng.randf() * 0.002)), rng.randf_range(0.35, 0.8) * (1.0 - 0.45 * float(k) / n)])
	var q := PlaneMesh.new(); q.size = Vector2(0.115, 0.265); var x := ShaderMaterial.new(); x.shader = load("res://lite/shaders/jejak.gdshader"); q.material = x; var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.mesh = q; m.instance_count = all.size()
	for i in all.size(): m.set_instance_transform(i, all[i][0]); m.set_instance_custom_data(i, Color(all[i][1], 0, 0, 0))
	prints = MultiMeshInstance3D.new(); prints.multimesh = m; prints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; station.add_child(prints)
