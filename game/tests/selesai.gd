extends RefCounted
## Accelerated simulations may quit before the dummy audio driver has mixed its last buffers.
static func finish(game: Node, failures: int) -> void:
	for a in game.get_node("Sound").get_children():
		if a is AudioStreamPlayer or a is AudioStreamPlayer3D: a.stop()
	var tree := game.get_tree()
	await tree.create_timer(0.2, true, false, true).timeout
	print("SELESAI, gagal: ", failures)
	tree.quit(1 if failures else 0)
