extends Control
## A schematic railway plan. The horizontal axis follows the track (-Z).
## Snapshot the navigation graph on pause, including gates that close again.
const Look = preload("res://ui/look.gd")
const PLAYER := Color.WHITE
const INK := Color("141414")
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
var heading := ""
var font: Font = preload("res://ui/fonts/Inter-Medium.otf")

func project(p: Vector3) -> Vector2:
	var bounds: Rect2 = {1: Rect2(-15.8,-10,36.6,19.6), 2: Rect2(-1.0,-2.4,59,4.8), 3: Rect2(-4,-3.5,62,10)}[area]
	return ((Vector2(-p.z,p.x) - bounds.position) / bounds.size).clamp(Vector2.ZERO, Vector2.ONE)

func refresh(c: Node) -> void:
	points.clear()
	paths.clear()
	if not c: return
	area = 1 if c.part == 4 else 2 if c.part == 5 else c.area if c.part >= 6 else c.part
	heading = ["", "Waringin Tua", "Kereta 63", "Kali Lawang"][area]
	here = project(c.player.global_position)
	facing = Vector2(cos(c.player.yaw), -sin(c.player.yaw))
	for k in c.spots: points[k] = project(c.master.spot(k))
	for pair in c.links():
		var open: bool = pair.size() == 2 or c.master.way.are_points_connected(c.master.names[pair[0]], c.master.names[pair[1]])
		paths.append([points[pair[0]], points[pair[1]], open])
	queue_redraw()

func pixel(p: Vector2) -> Vector2:
	return Vector2(0.09,0.23) * size + p * size * Vector2(0.82,0.54)

func _draw() -> void:
	if points.is_empty(): return
	var small := size.x < 880
	var fs := 16 if size.x < 740 else 18 if small else 22
	for pair in paths:
		var a := pixel(pair[0])
		var b := pixel(pair[1])
		if pair[2]:
			draw_line(a,b,Color(0,0,0,0.54),9,true)
			draw_line(a,b,Color(0.96,0.95,0.91,0.87),3,true)
		else:
			var mid := (a+b)*0.5
			draw_dashed_line(a,b,Look.DIM,3,5)
			draw_line(mid-Vector2(5,5),mid+Vector2(5,5),Look.TEXT,3,true)
			draw_line(mid-Vector2(-5,5),mid+Vector2(-5,5),Look.TEXT,3,true)
	for l in LABELS[area]:
		var point := pixel(points[l[0]])
		var shift := 0.0
		if l[0] == "wesel": shift = -0.053
		if l[0] == "h2": shift = 0.047
		if l[0] == "loket": shift = 0.012
		if l[0] == "gerbang": shift = -0.025
		var at := Vector2(point.x + shift*size.x, size.y * (0.15 if l[2] < 0 else 0.85))
		draw_line(point,at, Color(1,1,1,0.5),1.5,true)
		draw_circle(point,5,INK)
		draw_arc(point,5,0,TAU,20,Look.TEXT,2,true)
		draw_string(font,at+Vector2(-85, -8 if l[2]<0 else fs+5),l[1],HORIZONTAL_ALIGNMENT_CENTER,170,fs,Look.TEXT)
	var p := pixel(here)
	draw_circle(p,24,Color(PLAYER,0.12))
	draw_circle(p,15,INK)
	draw_arc(p,15,0,TAU,40,PLAYER,2.5,true)
	draw_colored_polygon(PackedVector2Array([p+facing*11,p-facing*7+facing.orthogonal()*7,p-facing*4,p-facing*7-facing.orthogonal()*7]), PLAYER)
