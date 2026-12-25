extends Node
## How long does the picture stand still after each quality setting changes?   godot --path game -- switch
var game: Node3D; const S = preload("res://core/settings.gd")
func _ready() -> void: run.call_deferred()
func still(what: String, f: Callable) -> void:
	for i in 3: await RenderingServer.frame_post_draw
	var t := Time.get_ticks_msec(); f.call(); var worst := 0
	for i in 4: var a := Time.get_ticks_msec(); await get_tree().process_frame; await RenderingServer.frame_post_draw; worst = maxi(worst, Time.get_ticks_msec() - a)
	print("  %-34s frame terlama %6d ms, total %6d ms" % [what, worst, Time.get_ticks_msec() - t])
func run() -> void:
	var w := get_window(); game.begin(); game.hud.black.visible = false; var R := RenderingServer
	for i in 6: game.frame(0.02); await R.frame_post_draw
	await still("tanpa perubahan", func() -> void: pass)
	for i in [3, 2, 1, 0]: await still("mode " + S.MODES[i], func() -> void: S.quality = i; S.apply(w, game.station))
	get_tree().quit()
