extends "res://core/bab.gd"
## Chapter two, "Penumpang ke-63": KA 63, from the last seat to the brake. Here the rule is the other way round: he comes to the light.
const WARM_AT := [[Vector3(0, 1.5, -1.0), 0.0], [Vector3(0, 1.5, -12.5), PI], [Vector3(0, 1.5, -16.0), 0.0], [Vector3(-0.617, 1.6, -27.2), 0.0], [Vector3(1.13, 1.6, -33.0), 0.0], [Vector3(-0.409, 1.6, -35.6), 1.2], [Vector3(-0.409, 1.6, -38.9), 1.2], [Vector3(0, 1.6, -54.2), 0.0], [Vector3(0, 1.6, -50.0), 0.0]]
const SPOTS := {
	"t0": [0.0, -0.75], "t1": [0.0, -3.2], "t2": [0.0, -6.0], "t3": [0.0, -9.0], "t4": [0.0, -11.6], "t5": [0.0, -13.35], "g1": [0.0, -14.5],
	"m0": [0.0, -15.5], "m1": [0.0, -18.0], "m2": [0.0, -21.8], "l1": [-1.12, -23.2], "l2": [-1.12, -25.4], "l3": [-0.835, -26.30], "r1": [1.12, -23.2], "r2": [1.12, -25.9], "r3": [1.12, -29.2], "d0": [-0.603, -27.0], "d1": [-0.574, -28.15], "d2": [-0.399, -29.0], "m9": [0.12, -30.25], "g2": [0.0, -31.5],
	"s0": [0.0, -32.55], "s1": [1.11, -33.1], "s2": [1.11, -35.7], "s3": [1.11, -38.86], "s4": [1.11, -42.0], "s5": [1.11, -45.16], "s6": [1.08, -46.6], "s7": [0.0, -47.3], "k1": [-0.264, -35.72], "k1m": [-0.66, -34.75], "k2": [-0.207, -38.86], "k3": [-0.207, -42.0], "k4": [-0.264, -45.16], "k4m": [-0.7, -44.2], "g3": [0.0, -48.5], "e0": [0.0, -51.4], "e1": [0.0, -54.6], "e2": [0.139, -55.95]}
const LINKS := [["t0", "t1"], ["t1", "t2"], ["t2", "t3"], ["t3", "t4"], ["t4", "t5"], ["t5", "g1", "pintu_tiga"], ["g1", "m0"], ["m0", "m1"], ["m1", "m2"], ["m2", "l1"], ["m2", "r1"], ["l1", "l2"], ["l2", "l3"], ["r1", "r2"], ["r2", "l3"], ["r2", "r3"], ["l3", "d0"], ["d0", "d1"], ["d1", "d2"], ["r3", "m9"], ["m9", "g2", "pintu_makan"],
	["g2", "s0"], ["s0", "s1"], ["s1", "s2"], ["s2", "s3"], ["s3", "s4"], ["s4", "s5"], ["s5", "s6"], ["s6", "s7"], ["s2", "k1"], ["k1", "k1m"], ["s3", "k2"], ["s4", "k3"], ["s5", "k4", "pintu_kamar_4"], ["k4", "k4m"], ["s7", "g3", "pintu_satu"], ["g3", "e0"], ["e0", "e1"], ["e1", "e2"]]
const UNDER := {"tiga1": "t1", "tiga2": "t4", "depan": "m9", "dapur": "d1", "kondektur": "k1m", "kamar4": "k4m"}      # where he stands when a lamp has drawn him
var reveal_time := -1.0
var turn := -1.0; var rounds := 0.0; var brake := Transform3D(); var time_left := -1.0
func _init() -> void: Words = preload("res://core/words2.gd"); part = 2; spots = SPOTS
func links() -> Array: return LINKS
func layout() -> void:
	master.beacons = beacons; master.lit_here = lit_here; master.blinked.connect(blink); master.reached.connect(reached); brake = station.prop("engkol_rem").transform
	thing("surat", Vector3(0, 1.0, -2.6), func() -> String: return "Baca kertas di saku" if has("bangun") and not has("surat") else "", func() -> void: read("surat"))
	thing("daftar", Vector3(-1.21, 1.45, -13.90), func() -> String: return "Baca daftar penumpang" if has("surat") else "", func() -> void: read("daftar"), 1.6)
	thing("karcis", station.prop("karcis").position + Vector3.UP * 0.02, func() -> String: return "" if has("karcis") or not has("daftar") else "Ambil karcis", ticket)
	thing("tang", Vector3(-0.9, 1.06, -13.80), func() -> String: return "" if has("lubang") or not has("daftar") else "Lubangin karcis" if has("karcis") else "Lihat tang karcis", punch)
	thing("pintu_tiga", Vector3(0.122, 1.1, -14.0), func() -> String: return "" if has("pintu_tiga") else "Buka pintu", front_door)
	thing("baterai_1", station.prop("baterai_1").position, func() -> String: return "" if has("baterai_1") else "Ambil baterai", func() -> void: battery(1))
	thing("baterai_2", station.prop("baterai_2").position, func() -> String: return "" if has("baterai_2") else "Ambil baterai", func() -> void: battery(2))
	for i in [1, 2, 3]: thing("catatan_%d" % i, station.prop("catatan_%d" % i).position + Vector3.UP * 0.02, func() -> String: return "Baca catatan" if i != 2 else "Baca surat", func() -> void: read("catatan_%d" % i))
	thing("saklar_depan", Vector3(-0.075, 1.40, -22.46), func() -> String: return "Matiin lampu depan" if station.lit("depan") else "Nyalain lampu depan", func() -> void: switch("depan"))
	thing("saklar_dapur", Vector3(0.075, 1.40, -22.46), func() -> String: return "Matiin lampu dapur" if station.lit("dapur") else "Nyalain lampu dapur", func() -> void: switch("dapur"))
	thing("kunci", Vector3(-0.341, 1.46, -29.50), func() -> String: return "" if has("kunci") else "Ambil kunci gerbong", key)
	thing("pintu_makan", Vector3(0.122, 1.1, -31.0), func() -> String: return "" if has("pintu_makan") else "Buka pintu", second_door)
	thing("telepon", Vector3(-0.945, 1.28, -36.16), func() -> String: return "Angkat telepon" if has("berdering") and not has("telepon") else "", phone)
	thing("engkol", Vector3(-0.149, 1.25, -36.16), func() -> String: return "" if has("engkol") else "Ambil engkol rem", take_crank)
	thing("saklar_kamar", Vector3(0.4, 1.26, -44.645), func() -> String: return "" if has("terkunci") else "Matiin lampu kamar" if station.lit("kamar4") else "Nyalain lampu kamar", func() -> void: switch("kamar4"))
	thing("pintu_kamar_4", Vector3(0.4, 1.1, -45.16), func() -> String: return "Kunci pintunya" if caged() else "", lock_in)
	thing("pintu_satu", Vector3(0.122, 1.1, -48.0), func() -> String: return "" if has("pintu_satu") else "Buka pintu", third_door)
	thing("rem", Vector3(1.14, 1.08, -56.35), func() -> String: return "" if has("rem") else "Putar rem" if has("pasang") else "Pasang engkol rem", wheel)
func switch_at(n: String) -> Vector3: return find("saklar_kamar" if n == "kamar4" else "saklar_" + n).at

# ---- the night so far
func rebuild() -> void:
	turn = -1.0; rounds = float(f.get("putar", 0)); time_left = -1.0
	station.set_open("pintu_tiga", 1.0 if has("pintu_tiga") and not has("makan") else 0.0); station.set_open("pintu_makan", 1.0 if has("pintu_makan") and not has("satu") else 0.0); station.set_open("pintu_satu", 1.0 if has("pintu_satu") and not has("loko") else 0.0)
	for i in [1, 2, 3, 4]: station.set_open("pintu_kamar_%d" % i, 0.0 if i == 4 and has("terkunci") else 1.0)
	for d in ["pintu_tiga", "pintu_makan", "pintu_satu"]: master.unlock(d, has(d))
	master.unlock("pintu_kamar_4", not has("terkunci"))
	for i in [1, 2]: station.prop("baterai_%d" % i).visible = not has("baterai_%d" % i)
	station.prop("karcis").visible = has("bangun") and not has("karcis"); station.prop("kunci_gerbong").visible = not has("kunci"); station.prop("engkol").visible = not has("engkol"); station.prop("engkol_rem").visible = has("pasang"); station.prop("engkol_rem").transform = brake.rotated_local(Vector3.UP, -rounds * TAU); station.prop("gagang").position = Vector3(-0.945, 1.28, -36.2); station.prop("gagang").rotation = Vector3.ZERO
	for n in ["tiga1", "tiga2", "kondektur", "kabin", "mesin", "sorot"]: station.lamp(n, true, true)
	station.lamp("depan", not has("depan_mati"), true); station.lamp("dapur", has("dapur"), true); station.lamp("kamar4", has("kamar4"), true)
	station.speed = 14.0; station.speed_to = 14.0; station.bridge = 0.0; station.prop("jembatan").visible = false; station.black = -1.0; station.dim = 1.0; station.turn_heads(Vector3(0, 0, -13.4), 1.0 if has("lubang") else 0.0, "tiga")
	sound.loop("kereta_dalam", null, true, 1.0, -7.0); sound.loop("telepon", Vector3(-0.78, 1.4, -36.2), has("berdering") and not has("telepon"), 4.0, -5.0); sound.wetness = 0.55
	if has("lampu_mati"): master.visible = false
func opening() -> void:
	player.draining = true; player.charge = maxf(float(carried.get("charge", 0.7)), 0.5); player.torch_up = false; player.lit = false; player.arm = 0.0; player.power = 0.0
	seat(true); cam.post = [Vector3(-0.267, 1.80, -1.10), Vector3(0.86, 1.06, -2.9), 50.0]; hud.fade = 1.0; hud.fade_to = 1.0; aim("", false)
	after(1.6, func() -> void: hud.card("Bab 2: Penumpang ke-63", 3.4, true)); after(6.0, func() -> void: hud.veil(0.0, 3.4)); after(9.6, func() -> void: hud.tell("Nomor kursiku... enam puluh tiga.", 4.0))
	after(14.2, func() -> void: hud.tell("Di sini nggak hujan. Kenapa baju mereka basah?", 4.6)); after(18.6, func() -> void: hud.veil(1.0, 0.5)); after(19.2, stand_up)
func seat(on: bool) -> void: 
	player.sit = 1.0 if on else 0.0; player.collision_mask = 0 if on else 1; locked = on; player.control = not on
	if on: player.global_position = Vector3(0.935, 0, -2.42); player.yaw = 0.0; player.rotation.y = 0.0; player.cam_yaw = 0.0; cam.yaw = 0.0; player.walk = 0.0; player.pace = 0.0
func stand_up() -> void:
	seat(false); player.collision_mask = COLLIDE; cam.post = []; player.global_position = Vector3(0.0, 0, -2.6); player.yaw = 0.0; cam.snap(player.global_position, 0.0); f.bangun = true; station.prop("karcis").visible = true; hud.veil(0.0, 1.0); aim("Baca kertas di saku"); keep("Kereta", true)
const COLLIDE := 5
func carriage(p: Vector3) -> String: return station.place_of(p)
func events(dt: float) -> void:
	var p: Vector3 = player.global_position; find("surat").at = p + Basis(Vector3.UP, cam.yaw) * Vector3(0, 1.0, -0.35); cam.rock = station.sway
	if part == 2 and not has("bangun") and player.sit > 0.0:
		var u := smoothstep(6.0,18.6,clock)
		cam.post = [Vector3(-0.267 + u * 0.17,1.80 - u * 0.17,-1.10 - u * 0.18),
			Vector3(0.86 - u * 0.44,1.06 + u * 0.29,-2.9 - u * 1.25),50.0 + 5.0 * u]
	if reveal_time >= 0.0:
		reveal_time += dt
		var u := smoothstep(0.0, 0.48, reveal_time)
		var target: Vector3 = master.head.global_position + Vector3.UP * 0.10
		var eye := target + Vector3(0.06 * (1.0 - u), 0.02 + 0.04 * u, -0.49 - 0.40 * u)
		cam.post = [eye, target, lerpf(45.0, 52.0, u)]
	if has("pintu_tiga") and not has("makan") and p.z < -15.35: f.makan = true; shut("pintu_tiga"); master.call_off(); follow_up(1.2); aim("Cari jalan ke gerbong depan"); keep("Gerbong makan"); after(1.6, func() -> void: hud.tell("Itu dia. Pas di bawah lampu.", 4.0)); after(6.4, func() -> void: hud.tell("Dia kan datang ke cahaya. Berarti lampunya bisa kupakai buat mancing.", 4.4))
	if has("pintu_makan") and not has("satu") and p.z < -32.35: f.satu = true; shut("pintu_makan"); master.call_off(); aim("Cari jalan ke lokomotif"); keep("Kelas satu"); after(1.4, func() -> void: hud.tell("Mereka semua ngadep kaca.", 3.6))
	if has("pintu_satu") and not has("loko") and p.z < -49.6: f.loko = true; shut("pintu_satu"); aim("Pasang engkol di rem tangan"); keep("Lokomotif"); cab()
	if has("satu") and not has("kamar_satu") and p.z < -35.0 and p.x < 0.15 and p.z > -36.4: f.kamar_satu = true; hud.tell("Ini kamar kondektur.", 3.0)
	if player.lit and master.hunting and master.visible and not has("terkunci") and master.aimed == "senter" and once("padamkan"): hud.say("Dia ngikutin sentermu. " + ("Ketuk tombol senter buat matiin" if Settings.touch else "%s buat matiin" % Settings.key_name("senter")), 6.0, "senter")
	if not player.torch_up: hud.unsay("senter")
	if turn >= 0.0: turning(dt)
	if time_left > 0.0 and not has("rem") and falling < 0.0:
		time_left -= dt; if time_left <= 0.0: too_late()
func shut(d: String) -> void: station.open(d, 0.5, 0.0); master.unlock(d, false); after(0.35, func() -> void: sound.at("terkunci", find(d).at, -4.0, 0.85))
func danger() -> Vector2: return Vector2(0.30 if has("lubang") and not has("makan") or has("loko") and not has("rem") else 0.12, 0.0)

# ---- him
func beacons() -> Array:
	var o := []; var here := carriage(master.global_position)
	for n in UNDER: if station.lit(n) and station.dim > 0.4 and carriage(master.spot(UNDER[n])) == here: o.append([n, master.spot(UNDER[n]), station.house[n][2]])
	return o
func lit_here(p: Vector3) -> bool:
	for n in UNDER: if station.lit(n) and station.dim > 0.4: var b: Vector3 = station.bulb_near(n, p); if b.distance_to(p) < 6.5 and master.open_line(b, p + Vector3.UP * 1.2): return true
	return false
func blink(sec: float) -> void:
	station.blink(sec); sound.at("crackle_%d" % (randi() % 4), player.global_position + Vector3(0, 2.0, 0), -14.0)
	if player.lit: player.fail([[0.0, 1.0], [0.03, 0.0], [sec + 0.05, 0.0], [sec + 0.12, 1.0]])
	if carriage(player.global_position) == "tiga": station.turn_heads(player.global_position, 1.0, "tiga")
func reached(what: String) -> void: if what == "kamar4" and once("masuk"): hud.tell("Dia masuk ke kamarnya.", 3.5)
func follow_up(wait := 3.0) -> void:
	if has("terkunci") or has("loko"): return
	if has("satu"):
		if has("engkol"): master.hunt_from("s0", player, 0.95, wait)
	elif has("makan"): master.hunt_from("m9" if station.lit("depan") or not has("dapur") else "d1", player, 0.95, minf(wait, 1.0)); master.turn_t = -1.0
	elif has("lubang") and not has("pintu_tiga"): master.hunt_from("t0", player, 0.72, 0.0)

# ---- third class
func read_now(id: String) -> void:
	match id:
		"surat": if not has("surat"): f.surat = true; aim("Pergi ke lokomotif, tarik remnya", false)
		"daftar": if not has("daftar"): f.daftar = true; aim("Cari karcismu di kursi 63", false)
		"catatan_2": if not has("karsa"): f.karsa = true; after(5.4, func() -> void: f.berdering = true; sound.loop("telepon", Vector3(-0.78, 1.4, -36.2), true, 4.0, -5.0); keep("Kelas satu", true))
		"catatan_3": pass
func close() -> void:
	super.close()
	if has("surat") and not has("daftar") and once("jelas_surat"): after(0.6, func() -> void: hud.tell("Jadi Pak Suroyo yang nahan kereta ini. Dan malah aku yang ngelepasin.", 5.4))
	elif has("daftar") and not has("karcis") and once("jelas_daftar"): after(0.6, func() -> void: hud.tell("Karsa itu Mbah. Cucunya... ya aku.", 4.2))
	elif has("karsa") and not has("telepon") and once("jelas_karsa"): after(0.4, func() -> void: hud.tell("Jadi Mbah kabur. Terus Pak Suroyo yang disalahin.", 4.6))
func ticket() -> void: work(find("karcis").at, 1.0, func() -> void: f.karcis = true; station.prop("karcis").visible = false; sound.at("kertas", player.global_position + Vector3.UP, -8.0); hud.tell("Kursi 63. Yang tadi kududuki.", 4.0); aim("Lubangin karcisnya di papan kondektur"); keep("Kereta"))
func front_door() -> void:
	if not has("lubang"): refuse(Vector3(0.122, 1.1, -13.98), "Dikunci. Ada celah kecil buat karcis." if not has("karcis") else "Karcisnya belum dilubangin."); return
	open_door("pintu_tiga")
func punch() -> void:
	if not has("karcis"): work(find("tang").at, 0.8, func() -> void: sound.at("lubang", find("tang").at, -8.0); hud.tell("Ini tang karcis. Tapi karcisku mana?", 3.5)); return
	locked = true; player.control = false; player.face_to = clamp_yaw(0.35); player.reach(find("tang").at, true, 3.6)
	after(0.9, func() -> void: f.lubang = true; sound.at("lubang", find("tang").at, 0.0); sound.at("baterai", find("tang").at, -14.0))
	after(1.5, func() -> void: station.dark(2.7); sound.flat("padam", -5.0); if player.torch_up: player.fail([[0.0, 1.0], [0.05, 0.1], [0.08, 0.0], [2.6, 0.0], [2.7, 0.6], [2.8, 0.2], [2.95, 1.0]]))
	after(2.0, func() -> void:
		player.reach(Vector3.ZERO, false, 3.0)
		player.face_to = NAN
		sound.at("ketuk", Vector3(-1.26, 1.42, -12.6), -5.0, 1.0, 5.0))
	after(2.7, func() -> void: station.turn_heads(player.global_position, 1.0, "tiga"); sound.at("creak_1", Vector3(0.88, 1.0, -9.0), -8.0, 0.8); sound.at("dia_basah_0", Vector3(0, 0.1, -0.8), 2.0))
	after(3.6, func() -> void: look_to = PI * 0.985; sound.at("dia_basah_1", Vector3(0, 0.1, -0.8), 3.0)); after(4.15, func() -> void: station.lamp("tiga1", true, true); station.house.tiga1[2] = 1.4; station.house.tiga2[2] = 0.9; sound.flat("breath_4", -9.0); follow_up(0.0); master.deaf = true)
	# Cut to the other end of the aisle. He never moves while lit, and
	# cannot hunt until the over-the-shoulder camera is back in place.
	after(4.28, func() -> void: sound.hush(1.2))
	after(5.24, func() -> void:
		reveal_time = 0.0
		sound.flat("gebrak", -6.0)
		Settings.hum(100, 0.45))
	after(5.90, func() -> void:
		end_reveal()
		player.flinch()
		cam.kick = 0.015)
	after(6.6, func() -> void: hud.tell("Yang ngetuk tadi... dia.", 4.0))
	after(7.4, func() -> void:
		look_to = NAN
		free_hands()
		master.deaf = false
		aim("Buka pintu depan")
		master.wink_in = 1.0)

func end_reveal() -> void:
	reveal_time = -1.0
	cam.post = []

func after_restore() -> void:
	end_reveal()
	player.collision_mask = COLLIDE; cam.rock = Vector3.ZERO; master.deaf = false
	if not has("bangun"): begin()      # closed the game before he had stood up
	if has("karsa") and not has("berdering"): after(2.0, func() -> void: f.berdering = true; sound.loop("telepon", Vector3(-0.78, 1.4, -36.2), true, 4.0, -5.0))
	if has("loko") and not has("rem"): cab()

# ---- dining car
func switch(n: String) -> void:
	var on: bool = not station.lit(n); var at := switch_at(n)
	work(at, 0.75, func() -> void: station.lamp(n, on); sound.at("saklar", at, -6.0); f["depan_mati" if n == "depan" else n] = on != (n == "depan"))
func key() -> void: work(find("kunci").at, 1.0, func() -> void: f.kunci = true; station.prop("kunci_gerbong").visible = false; sound.at("dia_kunci_1", player.global_position + Vector3.UP, -8.0); hud.tell("Dapat kunci gerbongnya.", 2.6); aim("Pancing dia biar pergi dari pintu"); keep("Gerbong makan"))
func second_door() -> void:
	if master.visible and master.global_position.distance_to(find("pintu_makan").at) < 1.9: hud.tell("Dia berdiri pas di depan pintunya.", 3.0); return
	if not has("kunci"): refuse(Vector3(0.122, 1.1, -30.98), "Dikunci. Kuncinya pasti ada di gerbong ini."); return
	open_door("pintu_makan")

# ---- first class
func phone() -> void:
	answer_phone()
	after(0.7, func() -> void: sound.loop("telepon", Vector3.ZERO, false); sound.at("telepon_angkat", find("telepon").at, -5.0); lift_phone())
	after(1.6, func() -> void: sound.at("telepon_suara", player.global_position + Vector3.UP * 1.6, -5.0, 1.12, 2.0)); var t := 2.0
	for l in Words.PHONE: after(t, func() -> void: hud.tell(l, 3.0, "Suara Mbah Karsa")); t += 3.4
	after(t + 0.2, func() -> void: hud.tell("Mbah sudah ngingetin aku. Jangan jawab.", 3.4); sound.at("telepon_putus", player.global_position + Vector3.UP * 1.6, -14.0, 1.0, 1.5))
	after(t + 2.8 - 0.84, lower_phone)
	after(t + 2.8, func() -> void: hang_up(); aim("Ambil engkol rem di dinding" if not has("engkol") else goal); keep("Kelas satu"))
func take_crank() -> void:
	if not has("telepon"): hud.tell("Itu engkol remnya." if not has("berdering") else "Teleponnya bunyi.", 2.5); return
	work(find("engkol").at, 1.0, func() -> void: f.engkol = true; station.prop("engkol").visible = false; sound.at("sekring_masuk", player.global_position + Vector3.UP, -6.0, 0.7); hud.tell("Dapat engkolnya. Sekarang ke lokomotif.", 3.4); aim("Pergi ke lokomotif"); keep("Kelas satu"); follow_up(3.4); after(2.2, func() -> void: sound.at("pintu_1", Vector3(0, 1.0, -31.2), 2.0, 0.9)); after(4.4, func() -> void: hud.tell("Dia nyusul ke sini.", 3.0)))
func third_door() -> void:
	if has("terkunci"): open_door("pintu_satu"); return
	refuse(Vector3(0.122, 1.1, -47.98), "Di lokomotif lampunya nyala semua. Kalau dia ikut masuk, tamat aku.")
	if has("engkol"): after(3.2, func() -> void: aim("Kurung dia di kamar kosong, pancing pakai lampu"))
func caged() -> bool: return not has("terkunci") and master.hunting and master.visible and master.global_position.x < 0.12 and master.global_position.z < -42.8 and master.global_position.z > -45.7 and player.global_position.x > 0.36
func lock_in() -> void:
	master.deaf = true; f.terkunci = true; station.open("pintu_kamar_4", 0.55, 0.0); sound.at("pintu_2", Vector3(0.3, 1.1, -45.1), 0.0, 1.25)
	work(find("pintu_kamar_4").at, 1.5, func() -> void: master.unlock("pintu_kamar_4", false); master.call_off(); sound.at("terkunci", Vector3(0.3, 1.1, -45.1), 0.0); hud.tell("Kekunci.", 2.4); aim("Masuk ke lokomotif"); keep("Kelas satu"))
	for t in [3.0, 3.7, 4.2, 7.6, 8.1]: after(t, func() -> void: sound.at("thud", Vector3(0.169, 1.2, -45.1), 0.0, 1.3, 4.0))

# ---- locomotive
func cab() -> void:
	station.prop("jembatan").visible = true; station.bridge = 1120.0; time_left = 78.0
	after(1.8, func() -> void: hud.tell("Masinisnya masih megang tuas.", 3.6)); after(6.6, func() -> void: hud.tell("Semua jam di sini berhenti di 23.47.", 3.8))
	after(40.0, func() -> void: if not has("rem"): hud.tell("Jembatannya udah dekat!", 3.0)); after(60.0, func() -> void: if not has("rem"): sound.flat("klakson", -10.0))
func wheel() -> void:
	var at: Vector3 = find("rem").at
	if not has("pasang"): work(at, 1.3, func() -> void: f.pasang = true; station.prop("engkol_rem").visible = true; sound.at("sekring_masuk", at, -2.0, 0.6); aim("Putar remnya tiga kali")); return
	locked = true; player.control = false; player.face_to = clamp_yaw(-0.7); player.reach(at, true, 5.0); after(0.25, func() -> void: turn = 0.0; sound.at("creak_0", at, 2.0, 0.8 + 0.15 * rounds))
func turning(dt: float) -> void:
	turn += dt; var k := smoothstep(0.0, 1.35, turn); var q: Node3D = station.prop("engkol_rem"); q.transform = brake.rotated_local(Vector3.UP, -(rounds + k) * TAU); player.reach(q.to_global(Vector3(0, 0.10, 0.22)), true, 8.0)
	if turn >= 1.45:
		turn = -1.0; rounds += 1.0; f.putar = int(rounds); free_hands(); station.speed_to = 14.0 - rounds * 1.2; station.pull = 0.8; sound.at("rem", Vector3(0, 0.2, -52.0), -10.0 + rounds * 3.0, 0.9, 8.0)
		if rounds < 3.0: hud.goal("Putar rem: %d dari 3" % int(rounds), true)
		else: stopping()
func stopping() -> void:
	f.rem = true; aim("", false); locked = true; player.control = false; time_left = -1.0; station.bridge = clampf(station.bridge, 70.0, 104.0); station.speed_to = 0.0; station.pull = station.speed * station.speed / (2.0 * (station.bridge - 6.5)); look_to = 0.0; sound.flat("rem", 0.0); sound.at("klakson", Vector3(0, 2.0, -58.0), -4.0)
	var stop: float = station.speed / station.pull; after(stop * 0.45, func() -> void: sound.flat("rem", 2.0)); after(stop - 0.4, func() -> void: sound.loop("kereta_dalam", null, false); sound.flat("thud", 2.0); cam.kick = 0.02)
	after(stop + 0.12, func() -> void:
		sound.at("kopling",Vector3(0.0,0.45,-48.4),-4.0,0.86,6.0)
		player.flinch())
	after(stop + 1.4, func() -> void: hud.tell("Berhenti...", 2.4)); after(stop + 4.6, func() -> void: hud.tell("Tengah jembatannya nggak ada.", 3.4))
	after(stop + 8.6, func() -> void: station.lamp("sorot", false); sound.flat("saklar", -8.0)); after(stop + 9.5, func() -> void: station.lamp("kabin", false); station.lamp("mesin", false); sound.flat("padam", -3.0))
	after(stop + 12.2, func() -> void: sound.at("terkunci", Vector3(0.3, 1.1, -45.1), 4.0, 0.9, 8.0)); after(stop + 13.6, func() -> void: sound.at("pintu_0", Vector3(0.3, 1.1, -45.1), 6.0, 0.8, 9.0); hud.tell("Itu pintu yang tadi kukunci...", 3.0))
	after(stop + 17.0, func() -> void: hud.veil(1.0, 1.6); sound.at("dia_basah_2", Vector3(0, 0.1, -49.0), 6.0, 1.0, 9.0)); after(stop + 20.0, func() -> void: finished.emit(); next_chapter(3, {"charge": player.charge}))
func too_late() -> void:
	due.clear(); locked = true; player.control = false; hud.offer(""); hud.veil(1.0, 0.5); sound.flat("dia_tangkap", 0.0); f.jatuh = int(f.get("jatuh", 0)) + 1; falling = 100.0
	after_fail = 0.0
var after_fail := -1.0
func grip(dt: float) -> void:
	if after_fail < 0.0: super.grip(dt); return
	var was := after_fail; after_fail += dt
	if was < 1.2 and after_fail >= 1.2: hud.card("Nggak keburu.", 2.6, true)
	if after_fail >= 4.6: after_fail = -1.0; falling = -1.0; restore(); hud.veil(0.0, 1.8)
