extends Control
## A schematic railway plan. The horizontal axis follows the track (-Z).
## Snapshot the navigation graph on pause, including gates that close again.
const Look = preload("res://ui/look.gd")
const GOLD := Color("ffce83")
const MINT := Color("91eee0")
const INK := Color("101a1e")
const LABELS := {
	1: [["gerbang","Gerbang",-1],["tangga","Peron",-1],["ambang","Ruang tunggu",-1],["gerbong_m","Jalur 2",-1],["gudang_e","Genset",-1],["kantor_m","Kantor",1],["loket","Loket",1],["lorong_u","Lorong",1]],
	2: [["t2","Kelas tiga",-1],["m1","Restorasi",1],["d1","Dapur",-1],["k1","Kondektur",1],["k4","Kamar 4",-1],["e1","Lokomotif",1]],
	3: [["r0","KA 63",-1],["wesel","Wesel",1],["h2","Gardu",1],["j0","Jembatan",-1],["b1","Ceruk",1],["ujung","Ujung rel",-1]]
}
var area := 1
var points := {}
var paths := []
var here := Vector2.ZERO
var facing := Vector2.RIGHT
var targets: Array[Vector2] = []
var heading := ""
var task := ""
var font: Font = preload("res://ui/fonts/Inter-Medium.otf")

func project(p: Vector3) -> Vector2:
	var bounds: Rect2 = {1: Rect2(-15.8,-10,36.6,19.6), 2: Rect2(-1.0,-2.4,59,4.8), 3: Rect2(-4,-3.5,62,10)}[area]
	return ((Vector2(-p.z,p.x) - bounds.position) / bounds.size).clamp(Vector2.ZERO, Vector2.ONE)

func refresh(c: Node) -> void:
	points.clear()
	paths.clear()
	targets.clear()
	if not c: return
	area = 1 if c.part == 4 else 2 if c.part == 5 else c.part
	heading = ["", "Waringin Tua", "Kereta 63", "Kali Lawang"][area]
	task = c.goal
	here = project(c.player.global_position)
	facing = Vector2(cos(c.player.yaw), -sin(c.player.yaw))
	for k in c.spots: points[k] = project(c.master.spot(k))
	for pair in c.links():
		var open: bool = pair.size() == 2 or c.master.way.are_points_connected(c.master.names[pair[0]], c.master.names[pair[1]])
		paths.append([points[pair[0]], points[pair[1]], open])
	for key in objective(c):
		var item: Dictionary = c.find(key)
		if item: targets.append(project(item.at))
		elif points.has(key): targets.append(points[key])
	queue_redraw()

func objective(c: Node) -> Array:
	match task:
		"Masuk ke stasiun": return ["ambang"]
		"Intip ruang tunggu": return ["hall_m"]
		"Cek panel listrik", "Nyalain listrik di ruang genset", "Pasang sekring di ruang genset": return ["panel"]
		"Engkol gensetnya empat kali", "Ambil engkol rem di dinding": return ["engkol"]
		"Cari sekring di loket": return ["sekring"]
		"Angkat telepon di kantor kepala stasiun": return ["telepon"]
		"Baca buku dinas di meja", "Cek kantor kepala stasiun", "Tulis baris terakhir di buku dinas": return ["buku"]
		"Ambil papan hijau di dinding, terus tarik tuas sinyal": return ["tuas" if c.has("papan") else "papan"]
		"Tarik tuas sinyal di pojok kantor": return ["tuas"]
		"Ambil peluit di gerbong jalur 2": return ["peluit"]
		"Balik ke peron, berdiri di tanda putih", "Berangkatkan KA 63": return ["tanda"]
		"Gerbangnya kebuka. Pulang!", "Pulang lewat gerbang": return ["gerbang"]
		"Cari karcismu di kursi 63": return ["karcis"]
		"Lubangin karcisnya di papan kondektur": return ["tang"]
		"Buka pintu depan": return ["pintu_tiga"]
		"Cari jalan ke gerbong depan", "Pancing dia biar pergi dari pintu": return ["pintu_makan"]
		"Cari jalan ke lokomotif", "Masuk ke lokomotif", "Pergi ke lokomotif": return ["pintu_satu"]
		"Kurung dia di kamar kosong, pancing pakai lampu": return ["saklar_kamar"]
		"Pasang engkol di rem tangan", "Putar remnya tiga kali", "Pergi ke lokomotif, tarik remnya": return ["rem"]
		"Baca buku jaga": return ["catatan_1"]
		"Ambil kunci wesel di ujung jembatan": return ["kunci"]
		"Balik ke darat": return ["r4"]
		"Buka gembok tuas wesel": return ["wesel"]
		"Tarik tuasnya, atau angkat teleponnya": return ["wesel", "telepon"]
	return []

func pixel(p: Vector2) -> Vector2:
	return Vector2(0.09,0.23) * size + p * size * Vector2(0.82,0.54)

func diamond(p: Vector2, r: float) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]), GOLD)
	draw_circle(p, r*0.36, INK)

func _draw() -> void:
	if points.is_empty(): return
	var small := size.x < 880
	var fs := 16 if size.x < 740 else 18 if small else 22
	var edge := Color("344348")
	draw_rect(Rect2(Vector2.ZERO,size),Color("101d21"))
	for x in range(0, int(size.x), 36): draw_line(Vector2(x,0),Vector2(x,size.y),Color(1,1,1,0.032))
	for y in range(0, int(size.y), 36): draw_line(Vector2(0,y),Vector2(size.x,y),Color(1,1,1,0.032))
	draw_rect(Rect2(Vector2.ZERO,size),edge,false,1.5)
	for pair in paths:
		var a := pixel(pair[0])
		var b := pixel(pair[1])
		if pair[2]:
			draw_line(a,b,Color("496369"),11,true)
			draw_line(a,b,Color("a1b7b4"),2,true)
		else:
			var mid := (a+b)*0.5
			draw_dashed_line(a,b,Color("c78b76"),3,5)
			draw_line(mid-Vector2(5,5),mid+Vector2(5,5),Color("ffa18b"),3,true)
			draw_line(mid-Vector2(-5,5),mid+Vector2(-5,5),Color("ffa18b"),3,true)
	for l in LABELS[area]:
		var point := pixel(points[l[0]])
		var shift := 0.0
		if l[0] == "wesel": shift = -0.053
		if l[0] == "h2": shift = 0.047
		if l[0] == "loket": shift = 0.012
		if l[0] == "gerbang": shift = -0.025
		var at := Vector2(point.x + shift*size.x, size.y * (0.15 if l[2] < 0 else 0.85))
		draw_line(point,at, Color(0.68,0.79,0.80,0.42),1.5,true)
		draw_circle(point,5,INK)
		draw_arc(point,5,0,TAU,20,Color("abc3c1"),2,true)
		draw_string(font,at+Vector2(-85, -8 if l[2]<0 else fs+5),l[1],HORIZONTAL_ALIGNMENT_CENTER,170,fs,Look.TEXT)
	var p := pixel(here)
	for item in targets:
		var marker := pixel(item)
		if marker.distance_to(p) < 30.0:
			draw_arc(p,23,0,TAU,40,GOLD,3.0,true)
		else:
			diamond(marker,14)
	draw_circle(p,24,Color(MINT,0.12))
	draw_circle(p,15,INK)
	draw_arc(p,15,0,TAU,40,MINT,2.5,true)
	draw_colored_polygon(PackedVector2Array([p+facing*11,p-facing*7+facing.orthogonal()*7,p-facing*4,p-facing*7-facing.orthogonal()*7]), MINT)
