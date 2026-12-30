extends "res://tests/tamat.gd"
## Simulate power loss around a rename and losing focus on the last digit.
const Model = preload("res://core/sandi.gd")
var opened := 0

func run() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	game.auto = null
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(game.sound.frozen and AudioServer.is_bus_mute(0),"musik menu berhenti saat pindah aplikasi")
	game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check(not game.sound.frozen and game.state == game.TITLE,"musik menu pulih saat kembali")
	game.auto = self
	game.begin()
	c = game.chapter
	c.leaves.clear()
	c.due.clear()
	c.live = false
	c.locked = false
	game.player.control = true
	c.forget()
	var path: String = c.place()
	var dir := DirAccess.open("user://")
	c.keep("Peron",true)
	dir.rename(path,path+".tmp")
	check(c.saved(true) == 1,"pulihkan simpanan pertama yang belum berganti nama")
	c.forget()
	c.keep("Peron",true)
	c.keep("Loket",true)
	dir.rename(path,path+".tmp")
	check(c.latest(true).get("data",{}).get("where","") == "Loket","gunakan berkas lengkap sebelum cadangan lama")
	c.forget()
	c.keep("Peron",true)
	var corrupt := ConfigFile.new()
	corrupt.load(path)
	corrupt.set_value("bab1","at",Vector3(5000,0,-8))
	corrupt.save(path+".tmp")
	dir.rename(path,path+".bak")
	check(c.latest(true).get("data",{}).get("where","") == "Peron" and not FileAccess.file_exists(path),"tolak posisi luar dunia")
	corrupt.set_value("bab1","at",Vector3.ZERO)
	corrupt.erase_section_key("bab1","drain")
	corrupt.set_value("bab1","where","Tidak lengkap")
	corrupt.save(path+".tmp")
	check(c.latest(true).data.where == "Peron","tmp terpotong tidak menimpa cadangan")
	corrupt.save(path)
	check(c.latest(true).data.where == "Tidak lengkap","format lama tetap terbaca")
	corrupt.set_value("main","bab",6)
	for k in corrupt.get_section_keys("bab1"): corrupt.set_value("bab6",k,corrupt.get_value("bab1",k))
	corrupt.set_value("bab6","f",{"found":{"id_rusak":true},"step":0,"proof":{},"history":[]})
	corrupt.save(path)
	check(c.latest(true).data.where == "Peron","tolak dokumen dari kasus yang salah")
	corrupt.set_value("bab6","f",{"found":{},"step":0,"proof":{"11":true},"history":[]})
	corrupt.save(path)
	check(c.latest(true).data.where == "Peron","tolak bukti dari masa depan")
	c.forget()
	var panel = game.hud.puzzle
	panel.accepted.connect(func(_choice: int) -> void: opened += 1)
	var lock := Model.new(["kode","Kunci","19"])
	panel.open(["","Kunci"],lock)
	panel.act(0)
	panel.act(1,-1)
	panel.tiles[1].grab_focus()
	game.auto = null
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._notification(NOTIFICATION_APPLICATION_PAUSED)
	game._notification(NOTIFICATION_APPLICATION_RESUMED)
	game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	game.auto = self
	check(game.state == game.PAUSED and game.sound.frozen,"kembali dari Android tetap dijeda")
	for frame in 24: await get_tree().process_frame
	check(opened == 0 and not panel.visible,"kunci menunggu selama jeda")
	game.pause(false)
	check(panel.tiles[1].has_focus(),"fokus kembali ke angka terakhir")
	for frame in 24: await get_tree().process_frame
	check(opened == 1,"angka benar membuka tepat sekali setelah jeda")
	panel.hide()
	var broken := Model.new(["kode","Kunci","1234"])
	for moves in [[3,0],[-1,3,4,5],[1,2,3,99],[0,2,"tiga",0],true]:
		broken.restore_moves(moves)
	check(broken.cells == [0,0,0,0],"abaikan data rusak tanpa menerapkan separuh")
	c.forget()
	await preload("res://tests/selesai.gd").finish(game,bad)
