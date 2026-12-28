extends "res://core/bab.gd"
## Chapter three, "Kali Lawang": the hut, the key at the broken end of the bridge, the way back in the dark, and the switch.
const WARM_AT := [[Vector3(2.2, 1.6, 3.0), 0.0], [Vector3(0.8, 1.6, -9.0), 3.0], [Vector3(3.2, 1.6, -11.0), -0.6], [Vector3(4.8, 1.5, -14.4), -1.6], [Vector3(4.8, 1.5, -14.6), 0.4], [Vector3(0, 1.6, -26.0), 0.0], [Vector3(0, 1.6, -52.0), 0.0], [Vector3(5.6, 1.7, -12.0), 2.2]]
const SPOTS := {"r0": [2.0, 1.6], "r1": [0.0, -5.5], "r2": [0.0, -12.0], "r3": [0.0, -18.0], "r4": [0.0, -24.0], "j0": [0.0, -28.5], "j1": [0.0, -34.0], "c1": [0.0, -40.0], "b1": [1.95, -40.0], "j2": [0.0, -45.0], "c0": [0.0, -49.8], "b0": [-1.95, -49.8], "j3": [0.0, -53.6], "ujung": [-0.35, -55.6], "wesel": [2.9, -9.0], "h0": [2.7, -14.4], "h1": [3.75, -14.41], "h2": [5.0, -14.5]}
const LINKS := [["r0", "r1"], ["r1", "r2"], ["r2", "r3"], ["r3", "r4"], ["r4", "j0"], ["j0", "j1"], ["j1", "c1"], ["c1", "b1"], ["c1", "j2"], ["j2", "c0"], ["c0", "b0"], ["c0", "j3"], ["j3", "ujung"], ["r1", "wesel"], ["wesel", "r2"], ["wesel", "h0"], ["r2", "h0"], ["r3", "h0"], ["h0", "h1"], ["h1", "h2"]]
const TRAIL := [[-2.8, -9.4], [2.9, -12.3], [2.5, -18.4], [1.8, -23.6], [0.0, -30.5]]      # where the station master waits; the third one only once the book is read
const STRAIGHT := -38.0; const TURNED := 38.0; const FROZEN := Vector3(0, 0, -5.5); const COLLIDE := 5
var him: Node3D; var step := 0; var unseen := 0.0; var rest := Transform3D(); var pulling := -1.0; var last := -1.0
func _init() -> void: Words = preload("res://core/words3.gd"); part = 3; spots = SPOTS
func links() -> Array: return LINKS
func layout() -> void:
	him = load("res://lite/master.tscn").instantiate(); him.name = "Suroyo"; game.add_child(him); him.height = station.height; him.visible = false; station.third_man(him); rest = station.prop("gagang").transform
	master.beacons = beacons; master.lit_here = lit_here; master.blinked.connect(blink); master.reached.connect(reached); station.thunder.connect(func(far: float) -> void: after(0.3 + far * 1.8, func() -> void: sound.flat("petir", -3.0 - far * 9.0)))
	thing("catatan_1", station.prop("catatan_1").position + Vector3.UP * 0.02, func() -> String: return "Baca buku jaga", func() -> void: read("catatan_1"))
	thing("baterai_1", station.prop("baterai_1").position, func() -> String: return "" if has("baterai_1") else "Ambil baterai", func() -> void: battery(1))
	thing("telepon", Vector3(5.95, 1.35, -13.55), func() -> String: return "" if has("belok") else "Angkat telepon" if has("gembok") else "Cek telepon", phone)
	thing("kunci", Vector3(-1.02, 1.55, -56.31), func() -> String: return "" if has("kunci") else "Ambil kunci wesel", key)
	thing("wesel", Vector3(2.05, 1.0, -10.0), func() -> String: return "" if has("belok") else "Tarik tuas ke WARINGIN TUA" if has("gembok") else "Buka gembok wesel" if has("kunci") else "Cek tuas wesel", switch, 1.5)
	thing("tanda", Vector3(2.05, 1.0, -9.4), func() -> String: return "Berangkatkan kereta" if has("belok") and not has("kirim") else "", send, 1.7)

# ---- the night so far
func rebuild() -> void:
	pulling = -1.0; last = -1.0; unseen = 0.0; station.thrown = has("belok"); station.speed = 0.0; station.speed_to = 0.0; station.windows = 0.0; station.windows_to = 0.0; station.put_train(0.0)
	station.lamp("sorot", has("sorot") and not has("kunci"), true); station.lamp("gardu", not has("kunci"), true); station.lamp("lentera", not has("gembok"), true)
	station.prop("tuas").rotation_degrees.x = TURNED if has("belok") else STRAIGHT; station.prop("gembok").visible = not has("gembok"); station.prop("kunci_wesel").visible = not has("kunci"); station.prop("baterai_1").visible = not has("baterai_1"); station.prop("gagang").transform = rest; station.prop("papan_tangan").visible = false
	sound.wetness = 1.0; sound.loop("sungai", Vector3(0, -6.0, -44.0), true, 14.0, -4.0); sound.loop("telepon", Vector3(5.95, 1.4, -13.6), has("gembok") and not has("belok"), 5.0, -3.0)
	him.visible = false; step = 0 if not has("log") else 2; if has("sorot") and not has("kunci"): show_him()
	if has("sorot") and not has("kunci"): freeze()
func freeze() -> void: master.hunting = false; master.deaf = true; master.visible = true; master.stand(FROZEN, Vector3(0, 0, 4.0)); master.aimed = ""
func show_him() -> void: him.visible = true; him.stand(Vector3(TRAIL[step][0], 0, TRAIL[step][1]), player.global_position)
func opening() -> void:
	player.draining = true; player.charge = maxf(float(carried.get("charge", 0.7)), 0.5); player.torch_up = false; player.lit = false; player.arm = 0.0; player.power = 0.0; player.collision_mask = COLLIDE
	player.global_position = Vector3(2.35, 0, 1.6); player.yaw = 0.0; player.rotation.y = 0.0; cam.snap(player.global_position, 0.0); locked = true; player.control = false; hud.fade = 1.0; hud.fade_to = 1.0; aim("", false)
	after(1.6, func() -> void: hud.card("Bab 3: Kali Lawang", 3.4, true)); after(6.0, func() -> void: hud.veil(0.0, 3.0)); after(8.0, func() -> void: hud.tell("Itu jembatannya. Tengahnya udah nggak ada.", 3.6)); after(9.2, free_hands)
	after(11.6, func() -> void: f.sorot = true; station.lamp("sorot", true); sound.at("saklar", Vector3(0, 1.5, 0), 2.0); sound.flat("padam", -10.0); step = 0; show_him(); freeze(); keep("Kali Lawang", true))
	after(13.4, func() -> void: hud.tell("Lampu depan keretanya nyala sendiri.", 4.0)); after(18.0, func() -> void: hud.tell("Yang nelepon itu diam aja. Dia bengong lihat lampunya.", 4.2)); after(22.6, func() -> void: hud.tell("Ada orang di samping rel. Topinya merah. Itu Pak Suroyo!", 4.6); aim("Ikutin Pak Suroyo"))
func after_restore() -> void:
	player.collision_mask = COLLIDE
	if not has("sorot"): begin()
func danger() -> Vector2: return Vector2(0.10 if has("belok") else 0.34 if has("kunci") else 0.18, 0.0)
func events(dt: float) -> void:
	if last >= 0.0:
		last += dt
		# Keep the gap between the two figures visible as the train clears.
		var close := smoothstep(0.0,7.5,last)
		var leave := smoothstep(11.4,19.0,last)
		cam.post = [Vector3(6.7 - close * 0.54,1.75 - close * 0.18 + leave * 0.42,-12.0 + close * 0.38),
			Vector3(2.4 - close * 0.25,1.30 + close * 0.12,-8.9 - close * 0.65 + leave * 1.8),
			46.0 - close * 6.0 + leave * 12.0]
		return
	var p: Vector3 = player.global_position; if pulling >= 0.0: lever(dt)
	if master.deaf and master.visible and has("sorot") and not has("kunci") and master.global_position.distance_to(p) < 0.85: master.deaf = false; fall(); return
	if him.visible and not has("kunci"): guide(dt)
	if not has("gardu") and station.place_of(p) == "gardu": f.gardu = true; keep("Gardu"); after(0.8, func() -> void: hud.tell("Ini gardu jaganya. Ada buku di meja.", 3.4)); aim("Baca buku jaga")
	if has("log") and not has("jembatan") and p.z < -29.0: f.jembatan = true; hud.tell("Papannya licin. Di ujung sana lenteranya masih nyala.", 4.4)
	if has("jembatan") and not has("kunci") and p.z < -47.0 and once("ceruk"): hud.tell("Di pinggir jembatan ada tempat minggir, buat kalau kereta lewat.", 4.6)
	if has("kunci") and not has("darat") and p.z > -26.5: f.darat = true; aim("Buka gembok tuas wesel"); keep("Tepi kali")
	if player.lit and master.hunting and master.visible and master.aimed == "senter" and once("padamkan"): hud.say("Dia ngikutin sentermu. " + ("Ketuk tombol senter buat matiin" if Settings.touch else "%s buat matiin" % Settings.key_name("senter")), 6.0, "senter")
	if not player.torch_up: hud.unsay("senter")

# ---- the one who shows the way: never seen walking, always a little further on
func guide(dt: float) -> void:
	var goal_step := 4 if has("log") else 1; if step >= goal_step: if step == 4 and him.global_position.distance_to(player.global_position) < 9.0 and not him.on_screen(cam): him.visible = false
	if step >= goal_step: return
	var near: float = him.global_position.distance_to(player.global_position); unseen = unseen + dt if not him.on_screen(cam) else 0.0
	if near < 9.5 and unseen > 0.5: step += 1; show_him(); unseen = 0.0
	elif near < 3.4: step += 1; blink(0.17); after(0.11, show_him)

# ---- the one who comes to the light
func beacons() -> Array:
	var o := []; if station.lit("lentera"): o.append(["lentera", master.spot("ujung"), 1.0])
	if has("gembok") and not has("belok"): o.append(["telepon", master.spot("h1"), 0.5])
	return o
func lit_here(p: Vector3) -> bool: return station.lit("lentera") and p.distance_to(Vector3(-1.02, 0, -56.4)) < 5.0 or station.flash > 0.25
func blink(sec: float) -> void:
	station.blink(sec); if player.lit: player.fail([[0.0, 1.0], [0.03, 0.0], [sec + 0.05, 0.0], [sec + 0.12, 1.0]]); sound.at("crackle_%d" % (randi() % 4), player.global_position + Vector3.UP * 1.3, -14.0)
func reached(what: String) -> void: if what == "lentera" and once("sampai"): hud.tell("Dia udah sampai di lentera. Dia nggak nengok.", 3.8)
func follow_up(wait := 3.0) -> void:
	if has("belok") or not has("kunci"): return
	master.deaf = false; if has("gembok"): master.hunt_from("r4", player, 0.42, wait)
	elif has("darat"): master.hunt_from("ujung", player, 0.9, 0.0)
	else: master.hunt_from("r1", player, 1.2, minf(wait, 1.0))

# ---- hands
func read_now(id: String) -> void: if id == "catatan_1" and not has("log"): f.log = true; step = maxi(step, 1); aim("Ambil kunci wesel di ujung jembatan", false)
func close() -> void:
	super.close(); if has("log") and not has("kunci"): keep("Gardu", true)
	if has("log") and not has("kunci") and once("jelas_log"): after(0.6, func() -> void: hud.tell("Suara Darmin. Ketukan Mbah. Dia bisa niru siapa aja.", 4.8))
func key() -> void:
	work(find("kunci").at, 1.2, func() -> void: f.log = true; f.jembatan = true; f.kunci = true; station.prop("kunci_wesel").visible = false; sound.at("dia_kunci_1", player.global_position + Vector3.UP, -6.0); him.visible = false; aim("Balik ke darat"))
	after(2.4, func() -> void: station.lamp("sorot", false); station.lamp("gardu", false); sound.flat("padam", -3.0); if player.torch_up: player.fail([[0.0, 1.0], [0.05, 0.2], [0.10, 0.9], [0.2, 0.3], [0.45, 1.0]]))
	after(3.2, func() -> void: keep("Ujung jembatan", true); master.call_off(); follow_up(0.6)); after(3.8, func() -> void: hud.tell("Lampu lokomotifnya mati!", 3.0)); after(7.2, func() -> void: hud.tell("Tinggal lentera ini yang nyala. Dia pasti ke sini.", 4.2)); after(12.0, func() -> void: if not has("darat"): hud.tell("Kalau nggak bawa lampu, dia cuma lewat.", 4.0))
func switch() -> void:
	var at: Vector3 = find("wesel").at
	if not has("kunci"): work(at, 0.9, func() -> void: sound.at("terkunci", at, -5.0); hud.tell("Digembok. Kiri lurus ke jembatan, kanan belok ke Waringin Tua.", 4.6)); return
	if not has("gembok"):
		work(Vector3(2.05, 0.5, -9.8), 1.4, func() -> void: f.gembok = true; station.prop("gembok").visible = false; sound.at("dia_kunci_0", at, 0.0); sound.at("besi_0", at, -8.0)); after(2.0, func() -> void: station.lamp("lentera", false); keep("Wesel"); sound.loop("telepon", Vector3(5.95, 1.4, -13.6), true, 5.0, -3.0); aim("Tarik tuasnya, atau angkat teleponnya"); master.call_off(); follow_up(5.0))
		after(3.6, func() -> void: hud.tell("Telepon di gardu. Dia nelepon lagi.", 4.0)); after(8.4, func() -> void: if not has("belok"): hud.tell("Lentera di ujung jembatan mati.", 3.4)); return
	f.belok = true; locked = true; player.control = false; master.call_off(); due.clear(); hud.offer(""); player.face_to = clamp_yaw(PI * 0.5); pulling = 0.0; sound.at("besi_0", at, 2.0); aim("", false)
func lever(dt: float) -> void:
	pulling += dt; var q: Node3D = station.prop("tuas"); q.rotation_degrees.x = lerpf(STRAIGHT, TURNED, smoothstep(0.7, 2.3, pulling)); player.reach(q.to_global(Vector3(0, 0.98, 0)), true, 6.0)
	if pulling < 2.6: return
	pulling = -1.0; station.thrown = true; sound.at("besi_1", Vector3(1.0, 0.1, -10.0), 5.0); sound.loop("telepon", Vector3.ZERO, false); cam.kick = 0.008; free_hands(); after(1.2, func() -> void: hud.tell("Teleponnya berhenti.", 2.6)); after(4.4, func() -> void: hud.tell("Relnya udah belok. Keretanya nggak bakal lewat jembatan.", 4.4); aim("Berangkatkan KA 63"); keep("Wesel", true))
func phone() -> void:
	var at := Vector3(5.80, 0.95, -13.6)
	if not has("gembok"): work(at, 1.0, func() -> void: hud.tell("Gagangnya ngegantung. Masih ada suara napas..." if has("log") else "Gagangnya ngegantung. Kabelnya putus di luar.", 3.8); sound.at("dia_napas", at, -12.0)); return
	f.angkat = true; due.clear(); master.call_off(); aim("", false); answer_phone()
	after(0.8, func() -> void: sound.loop("telepon", Vector3.ZERO, false); sound.at("telepon_angkat", at, -4.0); lift_phone()); after(2.0, func() -> void: sound.at("telepon_suara", player.global_position + Vector3.UP * 1.6, -5.0, 0.9, 2.0)); after(2.4, func() -> void: hud.tell(Words.PHONE[0], 3.2, "Penelepon")); after(6.2, func() -> void: hud.tell(Words.PHONE[1], 3.6, "Penelepon"))
	after(9.4, func() -> void: sound.at("besi_0", Vector3(2.05, 1.0, -10.0), 8.0, 0.9, 8.0)); after(11.0, func() -> void: sound.at("besi_1", Vector3(2.05, 1.0, -10.0), 8.0, 0.9, 8.0); hud.tell("Tuas weselnya gerak sendiri!", 3.4)); after(14.0, func() -> void: hud.veil(1.0, 0.4); sound.flat("dia_tangkap", 0.0)); after(17.4, func() -> void: next_chapter(5))

# ---- the train goes home
func send() -> void:
	f.kirim = true; aim("", false); due.clear(); locked = true; player.control = false; player.collision_mask = 0; hud.offer(""); look_to = 2.75; player.face_to = 2.75; sound.dread = 0.0
	player.torch_up = false
	player.raise_t = -1.0
	player.lit = false
	player.torch_soon = 0.0
	after(1.0, func() -> void: hold = "peluit"); after(2.0, func() -> void: sound.at("peluit", player.global_position + Vector3.UP * 1.6, 0.0)); after(4.0, func() -> void: hold = "papan"; station.prop("papan_tangan").visible = true)
	after(6.4, func() -> void: sound.at("klakson", Vector3(0, 2.5, 1.0), 6.0, 1.0, 14.0)); after(7.6, func() -> void: station.roll(true); sound.flat("saklar", -8.0))
	after(8.2, func() -> void: hud.veil(1.0, 0.25)); after(8.6, scene)
func behind(back: float, side := 0.0) -> Vector3: var b := Basis(Vector3.UP, 2.75); return Vector3(2.95, 0, -8.9) + b * Vector3(side, 0, back)
func scene() -> void:      # from behind and to the side: three people and a train
	last = 0.0
	look_to = NAN; player.global_position = behind(0.0); player.yaw = 2.75; player.rotation.y = 2.75; cam.post = [Vector3(6.7, 1.75, -12.0), Vector3(2.4, 1.30, -8.9), 46.0]; hud.veil(0.0, 0.3)
	sound.hush(3.2)
	after(1.6, func() -> void: sound.at("dia_basah_0", behind(1.8), 4.0)); after(2.6, func() -> void: sound.at("dia_basah_1", behind(1.4), 5.0)); after(3.2, func() -> void: strike(); master.deaf = true; master.hunting = false; master.visible = true; master.stand(behind(1.15, 0.10), behind(-2.0)))
	after(5.8, func() -> void: strike(); him.visible = true; him.stand(behind(1.95, 0.38), behind(-2.0))); after(6.6, func() -> void: hud.tell("\"Peron ditutup.\"", 3.6, "Pak Suroyo"))
	after(11.4, func() -> void: strike(); master.visible = false; him.visible = false); after(13.0, func() -> void: hold = ""; station.prop("papan_tangan").visible = false; player.reach(Vector3.ZERO, false, 1.6))
	after(14.4, func() -> void: hud.tell("Lewat rel sebelah. Mereka pulang, Mbah.", 4.4)); after(19.0, func() -> void: hud.veil(1.0, 2.4); sound.at("klakson", Vector3(-24, 2.5, -27.0), -2.0, 0.96, 14.0)); after(23.0, func() -> void: finished.emit(); next_chapter(6, {"charge": player.charge}))
func strike() -> void: station.blink(0.12); after(0.10, func() -> void: station.flash = 1.0; sound.flat("petir", -4.0))
