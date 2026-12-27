extends Node
## Do the boots stay where they were put?  -- kaki [folder for a strip of pictures]     turns on the spot, starts, stops and bends; measured on the bones as they are drawn
var game: Node3D; const DT := 1.0 / 60.0; var bad := 0; var p; var was: Array = []; var bones: Array = []; var turn_was: Array = []; var P := {}; var names: Array = []
func check(ok: bool, what: String) -> void: print(("  ok   " if ok else "  GAGAL ") + what); bad += 0 if ok else 1
func _ready() -> void: run.call_deferred()
func bone(n: String) -> Transform3D: return p.skel.global_transform * p.skel.get_bone_global_pose(p.skel.find_bone(n))
func frame(what: String, turn := 0.0) -> void:
	game.look = Vector2(turn * DT, 0); game.frame(DT); if not P.has(what): P[what] = {"geser": 0.0, "cepat": 0.0, "putar": 0.0, "langkah": 0, "tulang": "", "tembus": 0.0, "lurus": 0.0, "lepas": 0.0}
	var r: Dictionary = P[what]; var now := [bone("toe.L").origin, bone("toe.R").origin]; var qs := []; for n in bones: qs.append(bone(n).basis.get_rotation_quaternion())
	var fy: float = p.global_position.y
	for i in 2:
		var f = p.feet.L[i]; r.lepas = maxf(r.lepas, Vector2(f.at.x - now[i].x, f.at.z - now[i].z).length())
		if was.size() == 2:
			var d := Vector2(now[i].x - was[i].x, now[i].z - was[i].z).length(); if held[i] and f.held: r.geser = maxf(r.geser, d * 1000.0)
			r.cepat = maxf(r.cepat, d / DT); if d / DT > 5.0: print("   loncat %s kaki %d %.1f m/s badan bergerak %.3f m, yaw %.2f, held %s, walk %.2f, turun %.3f di %s" % [what, i, d / DT, p.global_position.distance_to(body_was), p.yaw, f.held, p.walk, p.feet.drop, p.global_position])
		if held[i] != f.held and f.held: r.langkah += 1
		held[i] = f.held; var low: float = floor_toe - (now[i].y - maxf(game.station.height(now[i]), 0.0) if absf(game.station.height(now[i]) - fy) < 0.2 else now[i].y - fy); if low > r.tembus: r.tembus = low; r.di = "%s kaki %d f_y %.3f drop %.3f at %s" % [p.global_position, i, f.floor_y, p.feet.drop, f.at]
		var a := bone(["upperleg01.L", "upperleg01.R"][i]).origin; var b := bone(["lowerleg01.L", "lowerleg01.R"][i]).origin; var c := bone(["foot.L", "foot.R"][i]).origin; r.lurus = maxf(r.lurus, a.distance_to(c) / (a.distance_to(b) + b.distance_to(c)))
	if turn_was.size() == qs.size():
		for i in qs.size(): var w: float = rad_to_deg((qs[i] as Quaternion).angle_to(turn_was[i])) / DT; if w > r.putar: r.putar = w; r.tulang = bones[i]
	was = now; turn_was = qs; body_was = p.global_position
var body_was := Vector3.ZERO; var held := [true, true]; var floor_toe := 0.0
func go(what: String, seconds: float, wish := Vector2.ZERO, turn := 0.0) -> void: for i in int(seconds / DT): p.wish = wish; frame(what, turn); if shoot != "": await snap(what)
var shoot := ""; var n := 0; var strip: Array = []; var every := 6
func snap(what: String) -> void:
	n += 1; if n % every != 0 or not (what in want): return
	var c: Camera3D = game.cam; var old := c.global_transform; var fov := c.fov; var o: Vector3 = p.global_position + eye; c.look_at_from_position(o, p.global_position + Vector3.UP * 0.80); c.fov = 42.0; RenderingServer.global_shader_parameter_set("exposure", 5.0); await get_tree().process_frame; RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [shoot, what.replace(" ", "_"), n], 0.9); c.global_transform = old; c.fov = fov
var want: Array = []; var eye := Vector3(-1.4, 0.75, -2.3)
func run() -> void:
	await get_tree().physics_frame; await get_tree().physics_frame; RenderingServer.render_loop_enabled = false; game.begin(); p = game.player; var a := OS.get_cmdline_user_args(); if a.size() > 1: shoot = a[1]; want = a[2].split(","); every = int(a[3]); game.hud.visible = false
	for q in ["upperleg01.L", "upperleg01.R", "lowerleg01.L", "lowerleg01.R", "foot.L", "foot.R", "spine05", "spine01", "head"]: bones.append(q)
	game.chapter.live = false; game.chapter.due.clear(); game.chapter.locked = false; game.cam.post = []; p.control = true; p.global_position = Vector3(0.6, 0, 6.0 if shoot == "" else 3.6); p.yaw = 0.0; game.cam.snap(p.global_position, 0.0); p.feet.fresh = true; was = []; turn_was = []; await go("diam", 1.5); floor_toe = minf(bone("toe.L").origin.y, bone("toe.R").origin.y) - p.global_position.y
	for torch in ([false, true] if shoot == "" else [false]):
		var s := " +senter" if torch else ""; if torch: p.toggle_torch(); await go("angkat", 3.0)
		await go("putar 90 pelan" + s, 1.5, Vector2.ZERO, deg_to_rad(60.0)); await go("putar 90 pelan" + s, 1.2); await go("putar 180 cepat" + s, 0.7, Vector2.ZERO, -deg_to_rad(257.0)); await go("putar 180 cepat" + s, 1.6); await go("goyang kecil" + s, 0.5, Vector2.ZERO, 0.6); await go("goyang kecil" + s, 0.5, Vector2.ZERO, -0.6); await go("terus berputar" + s, 3.0, Vector2.ZERO, 1.6); await go("terus berputar" + s, 1.0)
		game.cam.yaw = 0.0; p.yaw = 0.0; p.global_position = Vector3(0.6, 0, 8.0); game.cam.snap(p.global_position, 0.0); p.feet.fresh = true; was = []; turn_was = []; await go("diam" + s, 1.0)
		for k in 3: await go("mulai" + s, 0.5, Vector2(0, 1)); await go("jalan" + s, 1.0 + k * 0.37, Vector2(0, 1)); await go("berhenti" + s, 1.2)
		game.cam.snap(p.global_position, p.yaw); await go("jalan belok" + s, 1.0, Vector2(0, 1), 0.9); await go("jalan belok" + s, 1.0, Vector2(0, 1), -0.9); await go("menyamping" + s, 1.0, Vector2(1, 0)); await go("mundur" + s, 1.2, Vector2(0, -1)); await go("berhenti" + s, 1.0)
	for k in P: var r: Dictionary = P[k]; print("%-26s telapak geser %5.2f mm/frame  kaki %4.1f m/s  putaran tulang %4.0f der/s (%s)  %2d tapak  tembus %4.1f mm  lutut %.3f  meleset %.1f mm %s" % [k, r.geser, r.cepat, r.putar, r.tulang, r.langkah, r.tembus * 1000.0, r.lurus, r.lepas * 1000.0, r.get("di", "") if r.tembus > 0.012 or r.geser > 0.8 else ""])
	for k in P: if k != "angkat": var r: Dictionary = P[k]; check(r.geser < (3.0 if k.begins_with("mundur") else 1.2), "%s: telapak yang menapak diam (%.2f mm)" % [k, r.geser]); check(r.cepat < 6.0 and r.putar < 1300.0, "%s: tidak ada loncatan (%.1f m/s, %.0f der/s)" % [k, r.cepat, r.putar]); check(r.tembus < 0.012, "%s: kaki tidak menembus lantai (%.1f mm)" % [k, r.tembus * 1000.0])
	check(P["putar 90 pelan"].langkah >= 2, "berputar 90 derajat memakai %d langkah" % P["putar 90 pelan"].langkah); print("SELESAI, gagal: ", bad); get_tree().quit(1 if bad else 0)
