extends "res://tests/tamat.gd"
## godot --headless --path game --rendering-method gl_compatibility res://lite/main.tscn -- ruang
## Check the actual shipped meshes, without relying on the depth precision of this GPU.
func hits(mesh: Mesh, z: float) -> PackedFloat32Array:
	var faces := mesh.get_faces()
	var out := PackedFloat32Array()
	for i in range(0, faces.size(), 3):
		var pt = Geometry3D.segment_intersects_triangle(Vector3(-1.4, 1.67, z), Vector3(-1.7, 1.67, z), faces[i], faces[i+1], faces[i+2])
		if pt != null: out.append(pt.x)
	return out

func run() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	RenderingServer.render_loop_enabled = false
	var plaster: Mesh = load("res://lite/meshes/hall_hall_wall_map_worn_plaster_wall.res")
	var backing: Mesh = load("res://lite/meshes/peron_peron_wall_worn_mossy_plasterwall_1.res")
	for z in [-3.64, -6.01, -9.13, -12.17]:
		var front := hits(plaster, z)
		var back := hits(backing, z)
		check(not front.is_empty() and not back.is_empty() and front[0] - back[0] >= 0.025, "jarak plester dan dinding di z=%.2f" % z)
	for z in [-4.72, -7.56, -10.52]:
		check(hits(plaster, z).is_empty() and hits(backing, z).is_empty(), "jendela terbuka di z=%.2f" % z)

	c = game.chapter
	p = game.player
	m = game.master
	s = game.station
	game.begin()
	p.pace = 1.0
	p.spin = 2.0
	p.dodge = 1.0
	p.brisk = true
	game.cam.owed = 1.4
	state({"lampu": true, "masuk": true}, "hall_m", "Intip ruang tunggu")
	var at: Vector3 = p.global_position
	await wait(0.4)
	check(at.distance_to(p.global_position) < 0.001 and absf(p.yaw) < 0.001, "tidak melangkah atau berputar setelah muat ulang")
	p.global_position = m.global_position + Vector3(0, 0, 2.5)
	c.first_steps(0.1)
	c.first_steps(1.6)
	check(c.has("hilang") and p.flinch_time > 0.0, "reaksi saat lampu mati")
	c.f.panel = true
	c.aim("Cari sekring di loket")
	c.tick(9.0)
	check(c.goal == "Cari sekring di loket", "petunjuk lama tidak menimpa tujuan panel")
	# Simulate a door swing and a motion query in the same physics frame.
	state({"lampu": true, "hilang": true}, "rel_a", "uji")
	p.global_position = Vector3(-6.30, 0.0, -2.15)
	var across := Vector3(-0.8, 0.0, 0.0)
	check(p.test_move(p.global_transform, across), "pintu gerbong terkunci sebelum dibuka")
	m.stand(p.global_position+across,p.global_position)
	check(not m.in_reach(p.global_position),"tak bisa ditangkap menembus pintu")
	s.open("pintu_gerbong", 1.9)
	s.swing_doors(1.9)
	check(not p.test_move(p.global_transform, across), "jalur tangga langsung bebas saat pintu gerbong terbuka")
	check(m.in_reach(p.global_position),"jangkauan pulih setelah pintu terbuka")
	s.set_open("pintu_gerbong", 0.0)
	check(p.test_move(p.global_transform, across), "jalur terkunci lagi saat pintu menutup")
	c.forget()
	var settings = game.Settings
	settings.touch = true
	settings.smooth = 1
	settings.set_value("steady", true)
	settings.watch(0.75,get_window())
	for i in 12: settings.watch(1.0/60.0,get_window())
	check(settings.ease == 1.0,"satu jeda muat tidak menurunkan ketajaman")
	settings.reset_scale()
	for i in 13: settings.watch(1.0/14.0,get_window())
	check(is_equal_approx(settings.ease,0.76),"beban 14 FPS direspons sebelum detik pertama")
	for i in 54: settings.watch(1.0/14.0,get_window())
	check(settings.ease < 0.8, "resolusi turun dua tahap pada 14 FPS")
	check(get_window().msaa_3d == Viewport.MSAA_DISABLED and settings.smooth == 1, "MSAA ditangguhkan tanpa menimpa pilihan")
	for i in 280: settings.watch(1.0/14.0,get_window())
	check(is_equal_approx(settings.ease,0.60),"resolusi stabil saat HP tetap kewalahan")
	s.weather_budget()
	var inside := Vector3(0.6, 1.5, -4.0)
	s.darken(false)
	check(s.hall_mist(inside, 0.6) == 0.0, "kabut jendela nonaktif saat HP kewalahan")
	var drops = s.get_node("Rain/Streaks").multimesh
	check(drops.visible_instance_count > 0 and drops.visible_instance_count < drops.instance_count and s.pane.size.x < s.shadow_size.x,"beban senter dan hujan turun")
	for i in 4000: settings.watch(1.0/60.0,get_window())
	check(settings.ease > 0.77 and get_window().msaa_3d == Viewport.MSAA_2X, "kualitas pulih saat FPS stabil")
	s.weather_budget()
	check(drops.visible_instance_count == -1 and s.pane.size == s.shadow_size,"seluruh efek kembali saat stabil")
	var fade: float = s.hall_mist(inside, 0.25)
	check(fade > 0.0 and fade < 1.0 and s.hall_mist(inside, 0.3) == 1.0, "kabut jendela pulih bertahap")
	check(s.hall_mist(Vector3(0.55, 1.5, 3.55), 0.0) == 0.0, "kabut ruang tunggu tidak muncul di peron")
	s.darken(true)
	check(s.hall_mist(inside, 0.0) == 0.0, "sorot jendela hilang saat lampu halaman padam")
	s.darken(false)
	check(s.house_colour("hall", 1.0).b > s.house_colour("hall", 1.0).r and s.house_colour("kantor", 1.0).r > s.house_colour("kantor", 1.0).b, "lampu ruang tunggu dingin dan lampu kantor hangat")
	settings.set_value("steady", false)
	for i in 67: settings.watch(1.0/14.0,get_window())
	check(settings.ease == 1.0, "resolusi tetap saat pengaturan otomatis mati")
	await preload("res://tests/selesai.gd").finish(game, bad)
