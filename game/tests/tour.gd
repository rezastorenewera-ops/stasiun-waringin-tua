extends Node
## Small pictures from many places and directions, to look for surfaces that are wrong.   -- tour <folder> <from> <to>
var game: Node3D
const SPOTS := [[0.6, 13.0], [0.3, 9.0], [-1.0, 5.0], [1.8, 2.0], [0.55, -1.2], [0.6, -3.4], [2.9, -3.6], [5.6, -3.4], [-0.9, -6.0], [1.3, -7.4], [5.4, -8.4], [0.8, -10.6], [3.2, -12.6], [5.6, -12.9], [-0.9, -13.2]]
func _ready() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); await get_tree().physics_frame; await get_tree().physics_frame; game.begin(); game.hud.visible = false; var p = game.player; game.told = {"lampu": 1, "senter": 1, "jalan": 1, "gerbang": 1}; game.master.visible = false
	for i in range(int(a[2]), int(a[3])):
		var n := i / 8; var s: Array = SPOTS[n]; var yaw := (i % 8) * PI / 4; p.global_position = Vector3(s[0], 0, s[1]); p.yaw = yaw; p.wish = Vector2.ZERO; p.torch_up = true; p.lit = true; p.arm = 1.0; p.settle = 1.0; p.power = 1.0; p.cell = 1.0; p.cell_curve = []; p.walk = 0.0; p.raise_t = -1.0; game.cam.snap(p.global_position, yaw); game.cam.pitch = [-0.05, 0.25][i % 2]; game.cam.aim_w = 1.0
		for k in 20: game.frame(1.0 / 60.0)
		for k in 2: game.frame(1.0 / 400.0); await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%03d.jpg" % [a[1], i], 0.9)
	get_tree().quit()
