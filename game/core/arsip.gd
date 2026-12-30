extends "res://core/bab.gd"
## The same three locations as the night unfolds, the memory of 1974 and
## the return before dawn. Only the active clues exist in the world.
const Book = preload("res://core/warisan.gd")
const Model = preload("res://core/sandi.gd")
const SETS = [null,preload("res://core/chapter.gd"),preload("res://core/bab2.gd"),preload("res://core/bab3.gd")]
const ENTRANCE := ["","peron_s","t1","r0"]
const CHASE := [[],["rel_n","hall_u","peron_m","lorong"],["m9","t4","s5","e1"],["j1","h0","ujung","r2"]]
const VOICES := {"8-0":"Darmin", "8-4":"Darmin", "10-4":"Darmin", "11-2":"Mbah Karsa", "11-3":"Darmin", "12-0":"Ibu"}
var area: int
var markers := {}
var decoy := Node3D.new()
var ready_at := 0.0
var last_lure := Vector3.INF
var wary_until := 0.0
var instrument: Model
var WARM_AT: Array

func _init(id := 6) -> void:
	part = id
	area = Book.AREAS[id]
	Words = Book
	spots = SETS[area].SPOTS
	if area != 1: WARM_AT = SETS[area].WARM_AT

func links() -> Array: return SETS[area].LINKS
func current() -> Array: return Book.FILES[part][f.get("step",0)]

func layout() -> void:
	add_child(decoy)
	hud.puzzle.accepted.connect(resolve)
	hud.puzzle.closed.connect(close)
	hud.puzzle.click.connect(func() -> void: sound.flat("dudukan",-17.0))
	if area != 1:
		master.blinked.connect(blink)
		master.lit_here = func(_p: Vector3) -> bool: return true

func rebuild() -> void:
	clear_marks()
	instrument = null
	last_lure = Vector3.INF
	wary_until = 0.0
	ready_at = clock
	master.call_off()
	still_for = 0.0
	if area == 1:
		for d in ["pintu_hall","pintu_loket","pintu_kantor","pintu_peron","pintu_gerbong","palang"]:
			station.set_open(d,1.0)
			master.unlock(d)
		hide_props(["sekring","papan","peluit","papan_tangan","baterai_1","baterai_2","baterai_3","baterai_4"])
		station.morning = 0.25 if part == 12 else 0.0
		station.signal_green(part == 12)
		station.darken(part == 9)
		station.lamp("kantor",true,true)
		station.lamp("hall",part == 6,true)
		station.lamp("gudang",part == 9,true)
		station.lamp("lentera",part == 12,true)
		sound.loop("genset",Vector3(2.7,0.6,-17.9),true,3.0,-10.0)
	elif area == 2:
		for d in ["pintu_tiga","pintu_makan","pintu_satu","pintu_kamar_1","pintu_kamar_2","pintu_kamar_3","pintu_kamar_4"]:
			station.set_open(d,1.0)
			master.unlock(d)
		hide_props(["karcis","kunci_gerbong","engkol","baterai_1","baterai_2","jembatan"])
		for n in ["tiga1","tiga2","kondektur","kabin","mesin","sorot","depan","dapur","kamar4"]:
			station.lamp(n,part == 7 or n in ["tiga2","kondektur","mesin","dapur"],true)
		station.speed = 14.0 if part == 7 else 6.0
		station.speed_to = station.speed
		sound.loop("kereta_dalam",null,true,1.0,-7.0)
		sound.wetness = 0.55
	else:
		station.put_train(0.0)
		hide_props(["gembok","kunci_wesel","papan_tangan","baterai_1"])
		station.lamp("gardu",true,true)
		station.lamp("sorot",part == 8,true)
		station.lamp("lentera",part == 11,true)
		sound.loop("sungai",Vector3(0,-6,-44),true,14.0,-4.0)

func hide_props(ids: Array) -> void:
	for id in ids: station.prop(id).visible = false

func begin() -> void:
	fresh()
	pages(Book.OPEN[part],opening)

func opening() -> void:
	f = {"step":0,"found":{},"proof":carried.get("proof",{}).duplicate(true),"history":[],"letters":carried.get("letters",{}).duplicate()}
	player.global_position = master.spot(ENTRANCE[area])
	player.yaw = 0.0
	player.rotation.y = 0.0
	player.control = true
	player.draining = true
	if area != 1: player.collision_mask = 5
	player.charge = maxf(0.60,carried.get("charge",0.8))
	cam.snap(player.global_position,0.0)
	hud.veil(0,1.5)
	hud.card("Bab %02d     %s" % [part-2,Book.NAMES[part]],2.5,true)
	populate()
	keep(Book.NAMES[part],true)
	follow_up(7.0)

func after_restore() -> void:
	if not f.has("letters"): f.letters = {}
	if area != 1: player.collision_mask = 5
	if f.get("departing",false):
		locked = true
		player.control = false
		hud.veil(1.0,0.35)
		after(0.45,depart)
		return
	populate()

func targets() -> Array:
	if f.is_empty(): return []
	if in_memory(): return [moment()[0]]
	var result := []
	for doc in current()[3]:
		if not f.found.has(doc[0]): result.append(doc[0])
	if result.is_empty(): result.append(current()[0])
	return result

func clear_marks() -> void:
	things.clear()
	focus = {}
	for m in markers.values(): m.queue_free()
	markers.clear()

func populate() -> void:
	if area == 2: station.turn_heads(player.global_position,1.0 if f.found.size() > 0 else 0.0,"tiga")
	clear_marks()
	if in_memory():
		place_memory()
		return
	var letter: Array = Book.LETTERS[part]
	if not f.letters.has(str(part)):
		var corner: Vector3 = master.spot(letter[0])
		var packet := parcel(corner,false)
		packet.rotation.y = -0.48
		block(packet,Vector3(0.045,0.018,0.36),Vector3(0.0,0.065,0.0),Color("a72d23"))
		markers["surat"] = packet
		var here := corner + Vector3.UP * 0.50
		thing("surat",here,func() -> String: return letter[1],inspect_at.bind("surat",here),1.3)
	rustle_at = clock + 4.5
	var entry := current()
	var visible_items := targets()
	# A combination lock exists before its paperwork is found. Walking up to
	# it is sufficient, including when the player already knows the number.
	if entry[4][0] == "kode" and entry[0] not in visible_items: visible_items.append(entry[0])
	for id in visible_items:
		var at: Vector3 = master.spot(id)
		var terminal: bool = id == entry[0]
		var title: String = entry[1]
		for doc in entry[3]:
			if doc[0] == id: title = doc[1]
		markers[id] = parcel(at,terminal)
		var point := at + Vector3.UP*0.52
		if terminal and part == 12 and f.step == 0:
			# The final call uses the actual receiver. Do not leave a second
			# dispatch case at the actor's feet.
			markers[id].hide()
			point = station.prop("gagang").global_position
			thing(id,point,func() -> String: return "Telepon Ibu",inspect_at.bind(id,point),1.27)
			continue
		thing(id,point,func() -> String: return title,inspect_at.bind(id,point),1.65)
	if f.found.size() == 2: aim(entry[1])
	else: aim("%s   ·   %d/2" % [entry[1],f.found.size()])

# Sealed kraft packets and the dark, brass-banded dispatch box.
func parcel(at: Vector3, terminal: bool) -> Node3D:
	var base := Node3D.new()
	station.add_child(base)
	base.global_position = at + Vector3.UP*0.024
	base.rotation.y = 0.21
	var h := 0.24 if terminal else 0.032
	block(base,Vector3(0.44,h,0.32),Vector3(0,h*0.5,0),Color("392b20") if terminal else Color("b49b71"))
	block(base,Vector3(0.46,0.015,0.34),Vector3(0,h,0),Color("73513a") if terminal else Color("dec291"))
	for x in [-0.13,0.13]:
		block(base,Vector3(0.023,h+0.02,0.345),Vector3(x,h*0.5,0),Color("e5c489") if terminal else Color("513726"))
	block(base,Vector3(0.08,0.014,0.065),Vector3(0,h+0.013,0),Color("ffe1a2") if terminal else Color("923820"))
	return base

func block(base: Node, dimensions: Vector3, offset: Vector3, tint: Color) -> void:
	var node := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = tint * 0.34
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh.material = mat
	node.mesh = mesh
	node.position = offset
	base.add_child(node)

func inspect_at(id: String, point: Vector3) -> void:
	work(point,0.55,func() -> void: sound.at("kertas",point,-8.0))
	after(0.61,examine.bind(id))

func examine(id: String) -> void:
	var item := current()
	reading = true
	player.control = false
	hud.offer("")
	hud.line_t = 0.0
	hud.captions.modulate.a = 0.0
	hud.kept.modulate.a = 0.0
	hud.hint.modulate.a = 0.0
	hud.hint_t = 0.0
	if id == "surat":
		var letter: Array = Book.LETTERS[part]
		f.letters[str(part)] = true
		populate()
		keep(letter[1],true)
		hud.note(letter[1],letter[2])
		return
	for doc in item[3]:
		if doc[0] != id: continue
		f.found[id] = true
		populate()
		keep(doc[1],true)
		hud.note(doc[1],doc[2])
		return
	if not instrument:
		instrument = Model.new(item[4],Book.choices(part,f.proof))
		instrument.restore_moves(f.get("moves",[]))
	hud.puzzle.open(item,instrument)
	hud.thumbs()
	game.pointer(true)

func use() -> void:
	if not hud.puzzle.visible: super.use()

func fall() -> void:
	if reading: return
	super.fall()

func suspend() -> void:
	if not reading or not hud.puzzle.visible or not instrument: return
	var moves := instrument.snapshot()
	if f.get("moves",[]) == moves: return
	if moves.is_empty(): f.erase("moves")
	else: f.moves = moves
	keep(current()[1],true)

func close() -> void:
	if not reading: return
	suspend()
	hud.puzzle.hide()
	game.pointer(false)
	super.close()
	hud.thumbs()
	if master.hunting and master.visible:
		master.away = 1.8
		master.visible = false
		master.path_in = 0.0

func resolve(choice: int) -> void:
	if not reading or not instrument or not instrument.solved(): return
	var entry := current()
	var voice: String = VOICES.get("%d-%d" % [part,f.step],"")
	var line: String = entry[5]
	if instrument.kind == "pilih":
		if part == 12: f.ending = choice+1
		else:
			f.proof[str(part)] = choice == 0
			if choice == 1: line = Book.FAREWELL[part]
	instrument = null
	f.erase("moves")
	close()
	master.call_off()
	clear_marks()
	hud.touch.shown.umpan = false
	sound.flat("saklar",-8.0)
	f.history.append(line)
	hud.tell(line.trim_prefix("“").trim_suffix("”"),5.0,voice)
	if f.step+1 < Book.FILES[part].size():
		f.step += 1
		if f.step == 3: f.reel = 0
		f.found = {}
		populate()
		keep(entry[1])
		if part == 12 and f.step == 1:
			hud.line_t = 0.0
			call_home()
		else: follow_up(6.0)
	else:
		locked = true
		player.control = false
		aim("",false)
		# Keep the decision before the fade. Android may stop the process
		# here, or during the recap before the next room saves its entrance.
		f.departing = true
		keep(entry[1],true)
		after(4.9,func() -> void: sound.flat("kopling",-7.0); hud.veil(1.0,1.3))
		after(6.4,depart)

func depart() -> void:
	finished.emit()
	next_chapter(4 if part == 12 else part+1,{"charge":player.charge,"proof":f.proof,"letters":f.letters,"ending":f.get("ending",0)})

func journal() -> String:
	if f.is_empty(): return Book.NAMES[part]
	var lines := [Book.NAMES[part],""]
	for doc in current()[3]:
		if f.found.has(doc[0]): lines.append("%s\n%s\n" % [doc[1],doc[2]])
	for id in Book.EVIDENCE:
		if f.proof.has(str(id)): lines.append("%s  ·  %s" % [Book.EVIDENCE[id],"disimpan" if f.proof[str(id)] else "dilepas"])
	lines.append("")
	lines.append_array(f.history)
	for id in Book.LETTERS:
		if f.get("letters",{}).has(str(id)):
			var letter: Array = Book.LETTERS[id]
			lines.append("\n%s\n%s" % [letter[1],letter[2]])
	return "\n".join(lines)

func follow_up(wait := 3.0) -> void:
	if f.is_empty() or f.get("departing",false): return
	if area != 1:
		master.deaf = false
		master.hiding = false
		master.hear = 0.0
		master.leap = 0.0
		master.aimed = ""
	if current()[2] != 0 or in_memory():
		var candidates: Array = CHASE[area].duplicate()
		candidates.sort_custom(func(a,b): return master.spot(a).distance_to(player.global_position) > master.spot(b).distance_to(player.global_position))
		hunt(candidates,1.04+0.075*(part-6),wait)

func blink(sec: float) -> void:
	station.blink(sec)
	sound.at("crackle_1",player.global_position+Vector3.UP,-14.0)
	if player.lit: player.fail([[0.0,1.0],[0.03,0.0],[sec+0.05,0.0],[sec+0.12,1.0]])

func events(_dt: float) -> void:
	if f.is_empty(): return
	if not player.torch_up and not player.lit and player.walk < 0.08 and player.wish.length() < 0.1: still_for += _dt
	else: still_for = 0.0
	if area != 1: master.hiding = still_for > 0.8
	if in_memory(): memory_tick()
	elif clock >= rustle_at and not locked and not reading:
		rustle_at = clock + 2.5
		for key in markers:
			var pos: Vector3 = markers[key].global_position
			var distance := pos.distance_to(player.global_position)
			if distance < 2.0 or distance > 7.5 or not markers[key].visible: continue
			if not master.open_line(player.global_position+Vector3.UP,pos+Vector3.UP*0.6): continue
			sound.at("dudukan" if key == current()[0] else "kertas",pos,-12.0,0.94,4.0)
			rustle_at = clock + 14.0
			break
	var available: bool = master.hunting and clock >= ready_at and not locked
	if hud.touch.shown.umpan != available:
		hud.touch.shown.umpan = available
		hud.touch.queue_redraw()
	if not master.hunting or not master.visible: return
	if area != 1 and master.hiding and master.hear < 0.3 and player.global_position.distance_to(master.global_position) < 2.8:
		var side := 1 if player.global_position.z > master.global_position.z else -1
		master.heard_at = master.spot(("t1" if side == 1 else "e1") if area == 2 else ("r1" if side == 1 else "ujung"))
		master.hear = 5.2
		master.path_in = 0.0
	if area != 1 and player.brisk and player.walk > 0.5 and master.hear <= 1.6 and player.global_position.distance_to(master.global_position) < 12.0:
		master.heard_at = player.global_position
		master.hear = 2.0
	if player.global_position.distance_to(master.global_position) < 3.3 and once("takut"):
		sound.at("kaca",master.global_position+Vector3.UP,-7.0)
		cam.kick = 0.004
		Settings.hum(65,0.25)

func lure() -> void:
	if not player.control or locked or reading or not master.hunting: return
	if clock < ready_at:
		sound.flat("dudukan",-19.0)
		return
	var origin: Vector3 = player.global_position
	var best := -INF
	var q := origin
	for id in spots:
		var point: Vector3 = master.spot(id)
		var d := point-origin
		if d.length() < 1.2 or d.length() > 12.0: continue
		if not master.open_line(origin+Vector3.UP,point+Vector3.UP): continue
		var score := d.normalized().dot(-cam.global_basis.z)*6.0 - absf(d.length()-8.0)
		if score > best:
			best = score
			q = point
	if q == origin:
		sound.flat("dudukan",-18.0)
		return
	# The same sound, twice in the same place, buys less time.
	var attention := lure_time(q)
	ready_at = clock+14.0
	decoy.global_position = q
	sound.at("kopling",q+Vector3.UP*0.25,-2.0,1.1,9.0)
	master.path_in = 0.0
	if area == 1:
		master.bait = decoy
		master.distracted = attention
	else:
		master.heard_at = q
		master.hear = attention

func lure_time(point: Vector3) -> float:
	var repeat := clock < wary_until and last_lure.distance_squared_to(point) < 4.0
	last_lure = point
	wary_until = clock+42.0
	return 2.7 if repeat else 6.0

# Close the lamp, listen at a hiding place, or carry a light-sensitive
# object. Each recovered voice is a checkpoint, including during a chase.
var still_for := 0.0
var rustle_at := 0.0
func in_memory() -> bool: return f.has("reel")
func moment() -> Array: return Book.REELS[part][f.reel]
func place_memory() -> void:
	var event := moment()
	var key: String = event[0]
	var loc: Vector3 = master.spot(key)
	var point := loc+Vector3.UP*0.53
	markers[key] = parcel(loc,false)
	thing(key,point,func() -> String: return event[1],listen.bind(point),1.7)
	aim(event[1])
	if area == 1:
		station.darken(f.reel > 0 or part == 9)
		station.lamp("hall",false,true)
		station.lamp("kantor",false,true)
	if area == 3 and part == 11: station.lamp("lentera",f.reel > 0,true)
	if area == 2: station.speed_to = 21.0 if part == 10 else 3.0
	rustle_at = clock+2.0

func listen(point: Vector3) -> void:
	var rule: String = moment()[2]
	if (rule in ["gelap","diam"] and (player.torch_up or player.lit)) or (rule == "diam" and still_for < 1.2):
		sound.at("ketuk",point,-5.0)
		if player.lit: player.fail([[0.0,1.0],[0.12,0.08],[0.26,1.0]])
		return
	work(point,0.72,func() -> void: sound.at(moment()[3],point,-6.0,1.0,5.0))
	after(0.8,remember)

func remember() -> void:
	var event := moment()
	hud.offer("")
	hud.tell(event[5],4.7,event[4])
	f.history.append(event[4]+" — "+event[5] if event[4] != "" else "(%s)" % event[5])
	f.reel += 1
	if f.reel == Book.REELS[part].size():
		f.erase("reel")
		rebuild()
		populate()
		follow_up(6.0)
	else:
		populate()
		if area != 1:
			blink(0.2)
			master.hear = 8.0
			master.heard_at = player.global_position
			master.path_in = 0.0
		else:
			sound.hush(1.1)
			sound.at("gebrak",master.global_position,-6.0)
	keep(event[1])

func memory_tick() -> void:
	if clock < rustle_at: return
	rustle_at = clock+11.0
	var point: Vector3 = master.spot(moment()[0])
	sound.at("ketuk",point+Vector3.UP,-8.0,1.0,8.0)

func call_home() -> void:
	answer_phone()
	after(0.7,func() -> void:
		lift_phone()
		sound.at("telepon_angkat",player.cradle.origin,-6.0))
	after(1.6,func() -> void:
		sound.hush(1.3)
		sound.at("ketuk",player.bone_at("head"),-11.0))
	after(2.5,func() -> void: hud.tell("Nak? Sudah lama Ibu menunggu kamu menelepon.",3.4,"Ibu"))
	if f.letters.has("10"):
		after(6.2,func() -> void: hud.tell("Bu, kenapa namaku ada di saku itu?",3.0,"Aku"))
		after(9.6,func() -> void: hud.tell("Dulu Ibu kira itu nama adik Ibu.",3.8,"Ibu"))
	elif f.proof.get("7",false):
		after(6.2,func() -> void: hud.tell("Di pita ini, Ibu manggil siapa?",3.0,"Aku"))
		after(9.6,func() -> void: hud.tell("Bapak. Padahal Bapak lagi gendong Ibu.",3.8,"Ibu"))
	else:
		after(6.2,func() -> void: hud.tell("Bu, waktu itu Mbah pernah minta izin?",3.0,"Aku"))
		after(9.6,func() -> void: hud.tell("Ibu baru enam tahun. Ibu cuma mau digendong.",3.8,"Ibu"))
	after(13.6,lower_phone)
	after(14.5,func() -> void:
		hang_up()
		follow_up(4.0)
		keep("Telepon Ibu",true))
