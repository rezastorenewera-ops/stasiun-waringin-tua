extends RefCounted
## Accelerated simulations may quit before the dummy audio driver has mixed its last buffers.
static func finish(game: Node, failures: int) -> void:
	game.sound.stop_all()
	var tree := game.get_tree()
	var until := Time.get_ticks_msec() + 200
	while Time.get_ticks_msec() < until:
		await tree.process_frame
	print("SELESAI, gagal: ", failures)
	tree.quit(1 if failures else 0)
