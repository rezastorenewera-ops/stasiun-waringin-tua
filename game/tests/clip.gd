extends Node
## A played stretch of the game for recording, the same every time:
##   godot --path game --write-movie <folder>/a.png --fixed-fps 30 -- clip <first frame> <last frame>
var game: Node3D; const DT := 1.0 / 30.0; const WARM := 8
var n := 0; var last := 0; var begun := false
# seconds, stick, camera turn rate (degrees per second), flashlight key at the start of the row
const PLAY := [[3.9, Vector2(0.06, 1), Vector2(-0.6, 0.2), false], [1.0, Vector2(0.10, 0.9), Vector2(0, 0), false], [1.1, Vector2.ZERO, Vector2(1.5, 0.6), false], [2.0, Vector2.ZERO, Vector2(2.0, 0.5), true], [1.2, Vector2(0, 0.8), Vector2(9.0, 0.4), false], [1.5, Vector2(0, 1), Vector2(6.0, 0.0), false], [1.7, Vector2(0.05, 1), Vector2(-13.0, 0.0), false], [2.2, Vector2(0.08, 1), Vector2(-1.0, 0.0), false], [3.2, Vector2.ZERO, Vector2(0.0, 0.0), false], [1.4, Vector2.ZERO, Vector2(16.0, 0.0), false]]
var rate := Vector2.ZERO
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); last = int(a[2]); await get_tree().physics_frame; await get_tree().physics_frame
	game.hud.visible = false; game.begin(); game.player.global_position = Vector3(0.10, 0, 4.7); game.cam.snap(game.player.global_position, 0.0); game.told = {"jalan": 1, "senter": 1}
	for i in 60: game.frame(DT) if i < 5 else game.station.tick(DT, game.cam, game.player)
	while n < int(a[1]) - WARM: advance()
	begun = true
func advance() -> void:
	var t := n * DT; var u := 0.0
	for r in PLAY:
		if t < u + r[0]:
			if r[3] and t - u < DT * 0.99: game.player.toggle_torch()
			game.player.wish = r[1]; rate = rate.lerp(Vector2(r[2].x, -r[2].y), 0.16); break
		u += r[0]
	game.look = rate * DT * PI / 180.0; game.frame(DT); n += 1
func _process(_dt: float) -> void:
	if not begun: return
	if n > last: get_tree().quit(); return
	advance()
	if n % 30 == 0: print("detik ", n / 30, "  z ", snappedf(game.player.global_position.z, 0.01), "  senter ", snappedf(game.player.brightness(), 0.01), "  dia ", game.master.visible)
