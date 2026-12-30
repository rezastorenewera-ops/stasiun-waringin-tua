extends SceneTree
## Tests normally skip the title loader. Exercise the OpenGL path explicitly.
const Boot = preload("res://core/boot.gd")
var bad := 0

func check(ok: bool, label: String) -> void:
	if not ok: bad += 1
	print("  ", "ok   " if ok else "GAGAL ",label)

func _init() -> void: run.call_deferred()
func run() -> void:
	var boot := Boot.new()
	boot.path = Boot.LIGHT
	boot.prepare()
	check(boot.queue.size() > 4 and boot.queue.front() == Boot.LIGHT,"daftar aset berakhir di peron")
	var status := ResourceLoader.THREAD_LOAD_IN_PROGRESS
	var calls := 0
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS and calls < 1000:
		status = boot.advance()
		calls += 1
		await process_frame
	check(status == ResourceLoader.THREAD_LOAD_LOADED and boot.scene and boot.scene.can_instantiate(),"adegan siap sesudah %d tahap" % calls)
	check(boot.queue.is_empty() and boot.advance() == ResourceLoader.THREAD_LOAD_LOADED,"tidak memuat ulang saat menunggu ketukan")
	boot.free()
	await process_frame
	print("SELESAI, gagal: ",bad)
	quit(1 if bad else 0)
