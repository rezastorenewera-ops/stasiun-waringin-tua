extends Control
## Close-up of a mechanical lock or signal panel. Only the pieces of the
## instrument are shown. Documents stay in the notebook, off this screen.
signal accepted(choice: int)
signal closed
signal click
const Look = preload("res://ui/look.gd")
const Model = preload("res://core/sandi.gd")
const BRASS := Color("c6aa77")
const IVORY := Color("e2d6bb")
const INK := Color("201f1b")
const DARK := Color("111110")
var board := Control.new()
var model: Model
var tiles: Array[Button] = []
var check: Button
var rolls: Array[float] = []
var label := ""
var failed := false
var loose := false
var movement: Tween

func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(fit)
	add_child(board)
	board.draw.connect(draw_instrument)
	board.mouse_filter = MOUSE_FILTER_IGNORE
	fit()

func fit() -> void:
	board.size = Vector2(1200,670)
	board.scale = Vector2.ONE * minf(size.x/1260.0, size.y/706.0)
	board.position = (size-board.size*board.scale)*0.5

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.012,0.011,0.01,0.62))

func button(box: Rect2, action: Callable) -> Button:
	var b := Button.new()
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["normal","hover","focus","pressed","disabled"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	b.position = box.position
	b.size = box.size
	b.pressed.connect(action)
	board.add_child(b)
	return b

func open(item: Array, state: Model) -> void:
	model = state
	label = item[1]
	failed = false
	loose = false
	tiles.clear()
	rolls.clear()
	if movement: movement.kill()
	for child in board.get_children():
		board.remove_child(child)
		child.queue_free()
	show()
	fit()
	var n := maxi(model.cells.size(),model.options.size())
	for i in n:
		var rect: Rect2
		if model.n:
			var pitch := minf(128.0,464.0/model.n)
			var start := Vector2(600,359)-Vector2.ONE*pitch*model.n/2.0
			rect = Rect2(start+pitch*Vector2(i%model.n,floori(float(i)/model.n)),Vector2.ONE*pitch)
		elif model.kind == "kode":
			rect = Rect2(600-62*n+i*124,229,124,240)
		else:
			rect = Rect2(230,337-34*n+68*i,740,64)
		var key := button(rect,act.bind(i))
		tiles.append(key)
		rolls.append(0.0)
		key.draw.connect(draw_piece.bind(i))
		if model.kind == "kode":
			key.gui_input.connect(wheel.bind(i))
			key.clip_contents = true
	var exit := button(Rect2(1090,12,90,90),func() -> void: closed.emit())
	exit.draw.connect(draw_exit.bind(exit))
	check = button(Rect2(426,558,348,73),submit)
	check.visible = not model.options.is_empty()
	check.draw.connect(draw_confirm)
	board.queue_redraw()
	tiles[0].grab_focus()
	release_if_solved()

func wheel(e: InputEvent,i: int) -> void:
	if e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_RIGHT]: act(i,-1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: act(i)

func act(i: int, direction := 1) -> void:
	if loose or not visible: return
	failed = false
	if direction == -1:
		for j in 8: model.press(i)
	model.press(i)
	click.emit()
	if model.kind == "kode": rolls[i] = float(direction)
	refresh()
	release_if_solved()

func release_if_solved() -> void:
	if not model.cells.is_empty() and model.solved():
		loose = true
		movement = create_tween()
		movement.tween_interval(0.26)
		movement.tween_callback(submit)

# The menu hides us without pausing SceneTree. Preserve the final click
# until the instrument is visible again, including its remaining delay.
func suspend(on: bool) -> void:
	if not loose or not movement or not movement.is_valid(): return
	if on: movement.pause()
	else: movement.play()

func _process(dt: float) -> void:
	if not visible or not model or model.kind != "kode": return
	for i in rolls.size():
		if is_zero_approx(rolls[i]): continue
		rolls[i] = move_toward(rolls[i],0.0,dt*7.0)
		tiles[i].queue_redraw()

func submit() -> void:
	if not visible: return
	if not model.solved():
		click.emit()
		failed = true
		refresh()
		return
	accepted.emit(model.selected)

func refresh() -> void:
	for b in tiles: b.queue_redraw()
	board.queue_redraw()
	check.queue_redraw()

func text_at(c: Control, s: String, y: float, font: Font, fs: int, ink: Color) -> void:
	c.draw_string(font,Vector2(0,y),s,HORIZONTAL_ALIGNMENT_CENTER,c.size.x,fs,ink)

func screw(p: Vector2, a: float) -> void:
	var v := Vector2.from_angle(a)*7
	board.draw_circle(p+Vector2.DOWN*2,10,DARK,true,-1,true)
	board.draw_circle(p,8,Color("998664"),true,-1,true)
	board.draw_arc(p,8,PI,TAU,24,IVORY,1.0,true)
	board.draw_line(p-v,p+v,INK,2.6,true)

func housing(box: Rect2) -> void:
	board.draw_style_box(Look.box(Color(0,0,0,0.50),22,Vector4.ZERO),box.grow(6))
	board.draw_style_box(Look.box(Color("3c3930"),18,Vector4.ZERO,BRASS.darkened(0.3)),box)
	board.draw_style_box(Look.box(Color("23231f"),12,Vector4.ZERO,Color("76694e")),box.grow(-8))
	board.draw_style_box(Look.box(Color("23231f"),10,Vector4.ZERO,DARK),box.grow(-11))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1974
	for i in 850:
		var p := box.position+Vector2(16,16)+(box.size-Vector2(32,32))*Vector2(rng.randf(),rng.randf())
		board.draw_line(p,p+Vector2(rng.randf_range(0.5,13.0),rng.randf_range(-2.0,2.0)),Color(IVORY,rng.randf_range(0.01,0.062)),1)
	for x in [-1,1]:
		for y in [-1,1]:
			screw(box.get_center()+Vector2(x,y)*(box.size*0.5-Vector2(35,35)),x*0.55+y*0.23)

func draw_instrument() -> void:
	if not model: return
	if model.kind == "kode":
		housing(Rect2(202,108,796,454))
		var width := model.cells.size()*124.0
		board.draw_rect(Rect2(600-width*0.5-7,222,width+14,254),BRASS.darkened(0.45))
		board.draw_rect(Rect2(600-width*0.5-5,224,width+10,250),Color("0c0a08"))
		for side in [-1,1]:
			var p := Vector2(600+side*(width/2+13),349)
			board.draw_colored_polygon(PackedVector2Array([p,p+Vector2(side*19,-11),p+Vector2(side*19,11)]),BRASS)
		text_at(board,label,184,Look.DISPLAY,39,IVORY)
		text_at(board,"W. T.     /     63",525,Look.TRACKED,16,BRASS)
	elif model.n:
		housing(Rect2(278,26,644,618))
		text_at(board,label,93,Look.DISPLAY,36,IVORY)
	else:
		var title: String = model.spec[1] if model.kind in ["saksi","pilih"] else label
		text_at(board,title,96,Look.DISPLAY,34,Look.TEXT)

func draw_exit(b: Button) -> void:
	var col := Look.TEXT if b.has_focus() or b.is_hovered() else Look.DIM
	for j in [-1,1]: b.draw_line(Vector2(33,45+12*j),Vector2(57,45-12*j),col,2.2,true)

func draw_confirm() -> void:
	var s := "Konfirmasi" if model.kind == "pilih" else "Periksa"
	var ink := Look.TEXT if check.has_focus() or check.is_hovered() else Look.DIM
	if failed: s = "Belum cocok" if model.kind != "pilih" else "Belum dipilih"
	text_at(check,s,46,Look.BODY,23,ink)
	check.draw_line(Vector2(85,60),Vector2(263,60),Color(ink,0.48),1.3,true)

func drum(b: Button, i: int, focused: bool) -> void:
	# Project the adjacent engraved digits around the axis of the cylinder.
	var w := b.size.x
	for j in 60:
		var t := (j-29.5)/30.0
		var color := Color("857c69").lerp(Color("d6c9aa"),0.7*exp(-pow(4.0*t+1.2,2.0)))
		b.draw_rect(Rect2(5,j*4,w-10,4.5),color.darkened(0.86*pow(absf(t),1.7)))
	b.draw_rect(Rect2(6,0,4,240),Color(1,0.92,0.75,0.2))
	b.draw_rect(Rect2(w-12,0,7,240),Color(0,0,0,0.33))
	for j in range(-2,3):
		var phase := float(j)+rolls[i]
		var angle := clampf(phase*0.89,-1.57,1.57)
		var y := 120.0 + 120.0*sin(angle)
		var stretch := maxf(0.01,cos(angle))
		if stretch < 0.1: continue
		b.draw_set_transform(Vector2(0,y),0.0,Vector2(1.0,stretch))
		text_at(b,str(posmod(model.cells[i]+j,10)),28,Look.DISPLAY,91,INK)
		b.draw_set_transform(Vector2.ZERO)
	for j in range(-2,2):
		var a := (j+0.5+rolls[i])*0.89
		if absf(a)>1.55: continue
		var y := 120.0+120.0*sin(a)
		b.draw_line(Vector2(5,y),Vector2(w-5,y),Color(0,0,0,0.6),2)
		b.draw_line(Vector2(5,y+2),Vector2(w-5,y+2),Color(IVORY,0.35),1)
	if focused: b.draw_rect(Rect2(8,3,w-16,234),Color(IVORY,0.82),false,2.0,true)

func draw_piece(i: int) -> void:
	if i >= tiles.size() or not visible: return
	var b := tiles[i]
	var p := b.size*0.5
	var focused := b.has_focus() or b.is_hovered()
	if model.kind == "kode":
		drum(b,i,focused)
		return
	if model.n == 0:
		var order := model.sequence.find(i)
		var chosen := order >= 0 or model.selected == i
		var ink := Look.TEXT if chosen or focused else Look.DIM
		if focused: b.draw_line(Vector2(50,p.y),Vector2(86,p.y),ink,1.6,true)
		if chosen:
			if order < 0: b.draw_circle(Vector2(116,p.y),5.0,BRASS,true,-1,true)
			else: b.draw_string(Look.DISPLAY,Vector2(100,41),"%02d" % (order+1),HORIZONTAL_ALIGNMENT_LEFT,-1,24,BRASS)
		b.draw_string(Look.BODY,Vector2(160,41),model.options[i],HORIZONTAL_ALIGNMENT_LEFT,-1,25,ink)
		b.draw_line(Vector2(100,63),Vector2(660,63),Color(1,1,1,0.16),1)
		return
	var wire := model.kind == "jalur"
	var on := model.lit.has(i) if wire else model.cells[i] == 1
	var r := p.x*0.65
	if wire:
		for d in 4:
			if model.cells[i] & (1<<d):
				var q := p+Vector2(Model.DIR[d])*p.x
				b.draw_line(p,q,DARK,14,true)
				b.draw_line(p,q,Color("f3d095") if on else Color("948774"),6,true)
		r *= 0.67
	b.draw_circle(p+Vector2.DOWN*3,r+3,Color("090908"),true,-1,true)
	b.draw_circle(p,r,Color("71634a"),true,-1,true)
	b.draw_arc(p,r,PI,TAU,32,BRASS,2,true)
	b.draw_circle(p,r-4,DARK,true,-1,true)
	if on:
		for j in 8: b.draw_circle(p,(0.8+j*0.12)*r,Color(1,0.68,0.29,0.038),true,-1,true)
	b.draw_circle(p,r*0.66,Color("f1bc78") if on else Color("444340"),true,-1,true)
	b.draw_circle(p-Vector2(0.17,0.22)*r,r*0.24,Color(1,1,0.9,0.6 if on else 0.14),true,-1,true)
	if wire and i == 0: b.draw_arc(p,r+5,0,TAU,44,IVORY,2,true)
	if focused:
		for a in [0.0,PI]: b.draw_arc(p,p.x*0.85,a-0.55,a+0.55,24,IVORY,2.4,true)
