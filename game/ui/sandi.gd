extends Control
## The two recovered documents stay in view while operating the instrument.
signal accepted(choice: int)
signal closed
signal click
const Look = preload("res://ui/look.gd")
const Model = preload("res://core/sandi.gd")
const HELP := {
	"relai":"Tekan satu lampu untuk membaliknya bersama tetangga atas, bawah, kiri dan kanan. Nyalakan semua.",
	"jalur":"Putar tiap kabel sampai semua titik tersambung ke sumber di kiri atas.",
	"urut":"Pilih satu per satu. Tekan lagi untuk mengulang dari titik itu.",
	"kode":"Tekan angka untuk memutar roda.",
	"saksi":"Cocokkan kedua keterangan.",
	"pilih":"Keputusan ini permanen."}
var board := Control.new()
var model: Model
var status: Label
var tiles: Array[Button] = []
var check: Button
var instructions := ""

func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(fit)
	add_child(board)
	fit()

func fit() -> void:
	board.size = Vector2(1200,670)
	board.scale = Vector2.ONE * minf(size.x/1240.0, size.y/700.0)
	board.position = (size - board.size*board.scale)*0.5

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size), Color(0.024,0.025,0.024,0.88))
	var p := board.position + Vector2(545,45)*board.scale
	draw_line(p,p+Vector2(0,565)*board.scale,Color(1,1,1,0.2),1.0)

func label(s: String, box: Rect2, fs: int, font: Font = Look.BODY, color := Look.TEXT) -> Label:
	var l := Label.new()
	l.position = box.position
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size = box.size
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_constant_override("line_spacing",5)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	board.add_child(l)
	l.text = s
	l.size = box.size
	return l

func button(s: String, box: Rect2, action: Callable, fs := 22) -> Button:
	var b := Button.new()
	b.text = s
	b.add_theme_font_size_override("font_size",fs)
	b.add_theme_font_override("font",Look.BODY)
	b.add_theme_stylebox_override("normal",Look.box(Color(1,1,1,0.045),1,Vector4.ZERO,Color(1,1,1,0.24)))
	for k in ["focus","hover","pressed"]:
		b.add_theme_stylebox_override(k,Look.box(Color(1,1,1,0.11),1,Vector4.ZERO,Look.AMBER))
	b.add_theme_color_override("font_color", Look.TEXT)
	b.position = box.position
	b.size = box.size
	b.pressed.connect(action)
	board.add_child(b)
	return b

func open(item: Array, state: Model, chapter: String, count: int, extra := "") -> void:
	model = state
	tiles.clear()
	for child in board.get_children():
		board.remove_child(child)
		child.queue_free()
	show()
	fit()
	label("%s    /    %02d" % [chapter.to_upper(),count],Rect2(22,42,516,38),16,Look.TRACKED,Look.AMBER)
	label(item[1],Rect2(20,85,510,85),41,Look.DISPLAY)
	for j in 2:
		var src: Array = item[3][j]
		var y := 184+181*j
		label(src[1].to_upper(),Rect2(22,y,500,45),16,Look.TRACKED,Look.AMBER)
		label(src[2],Rect2(22,y+36,490,136),22)
	label(model.spec[1],Rect2(600,40,580,96),25)
	instructions = HELP[model.kind] + extra
	status = label("",Rect2(22,532,500,120),20,Look.BODY,Look.DIM)
	var n := maxi(model.cells.size(),model.options.size())
	for i in n:
		var rect: Rect2
		if model.n > 0:
			var pitch := minf(105,400.0/model.n)
			var start := Vector2(890,337)-Vector2.ONE*pitch*model.n/2.0
			rect = Rect2(start+pitch*Vector2(i%model.n,floori(float(i)/model.n)),Vector2.ONE*(pitch-5))
		elif model.kind == "kode":
			rect = Rect2(890-60*n+i*120,250,104,144)
		else:
			rect = Rect2(602,332-34*n+68*i,565,60)
		var b := button("",rect,act.bind(i),54 if model.kind == "kode" else 22)
		tiles.append(b)
		if model.n: b.draw.connect(draw_tile.bind(i))
	button("Kembali",Rect2(602,571,165,64),func() -> void: closed.emit())
	if model.kind != "pilih": button("Petunjuk",Rect2(778,571,177,64),help)
	check = button("Konfirmasi" if model.kind == "pilih" else "Periksa",Rect2(966,571,201,64),submit)
	refresh()
	tiles[0].grab_focus()

func act(i: int) -> void:
	model.press(i)
	click.emit()
	refresh()

func help() -> void:
	status.text = model.hint()
	for b in tiles: b.queue_redraw()

func submit() -> void:
	if model.solved(): accepted.emit(model.selected)
	elif model.kind == "pilih": status.text = "Pilih dulu siapa yang harus menanggung akibatnya."
	else:
		click.emit()
		status.text = "Belum cocok. Cek lagi kedua catatan."

func refresh() -> void:
	status.text = instructions
	for i in tiles.size():
		var b := tiles[i]
		match model.kind:
			"kode": b.text = str(model.cells[i])
			"urut":
				var j := model.sequence.find(i)
				b.text = ("%02d     " % (j+1) if j >= 0 else "") + model.options[i]
			"pilih","saksi": b.text = ("›   " if model.selected == i else "") + model.options[i]
			_: b.queue_redraw()

func draw_tile(i: int) -> void:
	if i >= tiles.size() or not visible: return
	var b := tiles[i]
	var p := b.size*0.5
	var wires := model.kind == "jalur"
	var on := model.lit.has(i) if wires else model.cells[i] == 1
	var ink := Look.AMBER if on else Color(0.44,0.45,0.46)
	if wires:
		for d in 4:
			if model.cells[i] & (1<<d):
				b.draw_line(p,p+Vector2(Model.DIR[d])*p.x,ink,5.0,true)
		b.draw_circle(p,11 if i == 0 else 7,ink,true,-1,true)
	else:
		b.draw_circle(p,15,ink,on,-1.0 if on else 2.5,true)
	if model.tip == i: b.draw_arc(p,24,0,TAU,40,Color.WHITE,2.5,true)
