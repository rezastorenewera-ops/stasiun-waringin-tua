extends Control
## Thumbs on glass: a stick that appears where the left thumb lands, looking with the right one, and buttons within its reach. Only on phones and tablets.
signal pressed(what: String); signal released(what: String)
const Settings = preload("res://core/settings.gd"); const AMBER := Color(1.0, 0.80, 0.52)
const RING := 92.0                   # reach of the stick, in the page's own units (720 of them from top to bottom)
var walk := Vector2.ZERO             # x right, y forward
var brisk := false                   # the thumb is well past the ring
var drag := Vector2.ZERO             # how far the looking thumb has moved since it was last asked, in screen heights
var fingers := {}                    # finger -> what it is doing: "walk", "look" or the name of a button
var base := Vector2.ZERO; var knob := Vector2.ZERO; var margin := Vector2(24, 24)      # left, right: keep clear of the camera hole
var cinematic := false:
	set(value):
		if cinematic == value: return
		cinematic = value
		calm()
var shown := {"umpan": false, "peta": true, "senter": true, "jeda": true, "kocok": false, "aksi": false}; var glow := {}; var label := ""; var charge := 1.0; var lit := false; var alpha := 0.0
func _init() -> void: name = "Touch"; mouse_filter = MOUSE_FILTER_IGNORE; visible = false; set_anchors_preset(PRESET_FULL_RECT)
func spot(n: String) -> Vector2:
	var k: float = Settings.thumb; var r := size.x - margin.y
	return {"umpan": Vector2(r-272*k,size.y-254*k), "senter": Vector2(r - 112 * k, size.y - 128 * k), "kocok": Vector2(r - 112 * k, size.y - 292 * k), "aksi": Vector2(r - 272 * k, size.y - 100 * k), "peta": Vector2(r-148,50), "jeda": Vector2(r - 46, 50)}[n]
func radius(n: String) -> float: return {"umpan": 43.0, "senter": 60.0, "kocok": 50.0, "aksi": 54.0, "peta": 27.0, "jeda": 27.0}[n] * (Settings.thumb if n not in ["jeda","peta"] else 1.0)
func home() -> Vector2: return Vector2(margin.x + 168, size.y - 168)
func calm() -> void: fingers.clear(); walk = Vector2.ZERO; brisk = false; drag = Vector2.ZERO; queue_redraw()
func button_at(p: Vector2) -> String:
	for n in shown: if (not cinematic or n == "jeda") and shown[n] and p.distance_to(spot(n)) < maxf(radius(n) * 1.18, 48.0): return n
	return ""
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not (e is InputEventScreenTouch or e is InputEventScreenDrag): return
	var inv := get_global_transform_with_canvas().affine_inverse(); var p := inv * (e.position as Vector2)
	if e is InputEventScreenTouch and e.pressed and not e.canceled:
		var n := button_at(p)
		if cinematic and n != "jeda": return
		if n != "": fingers[e.index] = n; glow[n] = 1.0; pressed.emit(n)
		elif p.x < size.x * 0.44:
			if not "walk" in fingers.values(): fingers[e.index] = "walk"; base = Vector2(clampf(p.x, margin.x + RING * 0.7, size.x), clampf(p.y, RING * 0.7, size.y - RING * 0.7)); push(p)
		else: fingers[e.index] = "look"
	elif e is InputEventScreenTouch: lift(e.index)
	elif fingers.has(e.index):
		match fingers[e.index]:
			"walk": push(p)
			"look", "senter", "aksi": drag += inv.basis_xform(e.relative) / size.y      # a thumb that slides off a button looks around
	queue_redraw()
func push(p: Vector2) -> void:
	knob = p; var d := p - base; if d.length() > RING * 1.7: base = p - d.normalized() * RING * 1.7; d = p - base      # the stick follows a thumb that wanders
	var l := d.length() / RING; walk = Vector2.ZERO if l < 0.16 else Vector2(d.x, -d.y).normalized() * minf((l - 0.16) / 0.74, 1.0); brisk = l > (1.18 if brisk else 1.32)
func lift(i: int) -> void:
	if not fingers.has(i): return
	var n: String = fingers[i]; fingers.erase(i)
	if n == "walk": walk = Vector2.ZERO; brisk = false
	elif n != "look": released.emit(n)
func take() -> Vector2: var d := drag; drag = Vector2.ZERO; return d
func tick(dt: float) -> void:
	alpha = move_toward(alpha, 1.0, dt * 1.5); var moving := false
	for n in glow: if glow[n] > 0.0 and not n in fingers.values(): glow[n] = maxf(glow[n] - dt * 4.0, 0.0); moving = true
	if moving or alpha < 1.0 or shown.kocok or shown.aksi: queue_redraw()
func offer(what: String) -> void:      # what the context button would do now, "" = nothing
	if what == label: return
	label = what if what != "" else label; shown.aksi = what != ""; if what == "": label = ""
	queue_redraw()
# ---- drawing
func ring(c: Vector2, r: float, fill: Color, line: Color, w := 2.0) -> void: draw_circle(c, r, fill, true, -1.0, true); draw_arc(c, r, 0.0, TAU, 56, line, w, true)
func _draw() -> void:
	var a := alpha; var on := "walk" in fingers.values(); var c := base if on else home(); var k := (knob - base) if on else Vector2.ZERO; k = k.limit_length(RING)
	if not cinematic: ring(c, RING, Color(1, 1, 1, (0.05 if on else 0.025) * a), Color(AMBER, 0.5 * a) if brisk else Color(1, 1, 1, (0.26 if on else 0.13) * a)); ring(c + k, 36.0, Color(1, 1, 1, (0.26 if on else 0.10) * a), Color(1, 1, 1, (0.45 if on else 0.18) * a))
	for n in shown:
		if not shown[n] or (cinematic and n != "jeda"): continue
		var p := spot(n); var r := radius(n); var g: float = glow.get(n, 0.0); ring(p, r, Color(0.02, 0.03, 0.04, 0.34 * a).lerp(Color(AMBER, 0.38), g), Color(1, 1, 1, 0.30 * a).lerp(Color(AMBER, 0.9), g)); var ink := Color(0.93, 0.94, 0.94, 0.85 * a)
		match n:
			"senter":
				if charge < 0.999: draw_arc(p, r + 6.0, -PI / 2, -PI / 2 + TAU * charge, 48, Color(1.0, 0.45, 0.30, 0.9 * a) if charge < 0.25 else Color(AMBER, 0.75 * a), 3.5, true)
				if lit: ink = Color(AMBER, 0.95 * a)
				flashlight(p, r * 0.52, ink)
			"umpan":
				draw_circle(p-Vector2(r*0.24,0),r*0.10,ink)
				for radius_ in [0.38,0.70]:
					draw_arc(p-Vector2(r*0.24,0),r*radius_,-1.0,1.0,24,ink,2.6,true)
			"kocok": shaken(p, r * 0.50, ink)
			"peta":
				var path := PackedVector2Array()
				for v in [Vector2(-13,-9),Vector2(-4,-13),Vector2(5,-9),Vector2(13,-13),Vector2(13,9),Vector2(5,13),Vector2(-4,9),Vector2(-13,13),Vector2(-13,-9)]: path.append(p+v)
				draw_polyline(path,ink,2.4,true)
				draw_line(path[1],path[6],ink,2.0,true)
				draw_line(path[2],path[5],ink,2.0,true)
			"jeda": for s in [-1, 1]: draw_rect(Rect2(p.x + s * 6.5 - 2.8, p.y - 9, 5.6, 18), ink)
			"aksi": hand(p, r * 0.46, ink)
	if not cinematic and shown.aksi and label != "":
		var f := get_theme_default_font(); var p := spot("aksi"); var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x; var at := Vector2(clampf(p.x - w * 0.5, 10.0, size.x - margin.y - w), p.y - radius("aksi") - 14.0)
		draw_string_outline(f, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color(0, 0, 0, 0.7 * a)); draw_string(f, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.95, 0.95, 0.94, 0.95 * a))
func flashlight(p: Vector2, s: float, c: Color) -> void:
	var t := Transform2D(deg_to_rad(-45.0), p)
	draw_colored_polygon(t * PackedVector2Array([Vector2(-1.0, -0.24) * s, Vector2(0.12, -0.24) * s, Vector2(0.12, 0.24) * s, Vector2(-1.0, 0.24) * s]), c); draw_colored_polygon(t * PackedVector2Array([Vector2(0.20, -0.26) * s, Vector2(0.52, -0.44) * s, Vector2(0.52, 0.44) * s, Vector2(0.20, 0.26) * s]), c)
	for y in [-0.42, 0.0, 0.42]: draw_line(t * (Vector2(0.72, y * 1.0) * s), t * (Vector2(1.12, y * 1.75) * s), c, 2.6, true)
func shaken(p: Vector2, s: float, c: Color) -> void:
	flashlight(p, s * 0.82, c)
	for q in [-1.0, 1.0]: draw_arc(p + Vector2(q, q) * s * 0.18, s * 1.15, deg_to_rad(45.0 if q > 0 else 225.0) - 0.5, deg_to_rad(45.0 if q > 0 else 225.0) + 0.5, 12, c, 2.6, true)
func hand(p: Vector2, s: float, c: Color) -> void:
	for i in 4: var x := (i - 1.5) * 0.40; var top: float = [-0.72, -0.98, -0.92, -0.62][i]; draw_line(p + Vector2(x, 0.15) * s, p + Vector2(x, top) * s, c, s * 0.29, true); draw_circle(p + Vector2(x, top) * s, s * 0.145, c, true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-0.75, 0.0) * s, p + Vector2(0.75, 0.0) * s, p + Vector2(0.70, 0.62) * s, p + Vector2(0.35, 1.0) * s, p + Vector2(-0.30, 1.0) * s, p + Vector2(-0.66, 0.66) * s]), c); draw_line(p + Vector2(-0.55, 0.60) * s, p + Vector2(-1.08, 0.02) * s, c, s * 0.29, true); draw_circle(p + Vector2(-1.08, 0.02) * s, s * 0.145, c, true, -1.0, true)
