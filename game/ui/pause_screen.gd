extends Control
## Layout built in page coordinates, shared by the phone and desktop.
const Look = preload("res://ui/look.gd")
const Chart = preload("res://ui/peta.gd")
var chart := Chart.new()
var nav := VBoxContainer.new()
var title := Label.new()
var objective := Label.new()
var back := Button.new()
var expanded := false
var chapter_no := 1
var font: Font = preload("res://ui/fonts/Inter-Medium.otf")
var thin: Font = preload("res://ui/fonts/InterDisplay-Light.otf")
var inset := 0.0
signal close_map

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	add_child(nav)
	nav.add_theme_constant_override("separation", 5)
	add_child(chart)
	add_child(title)
	title.add_theme_font_override("font",thin)
	title.add_theme_font_size_override("font_size",46)
	add_child(objective)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.add_theme_font_size_override("font_size",24)
	back.text = "Kembali"
	back.custom_minimum_size = Vector2(166,54)
	back.pressed.connect(func() -> void: close_map.emit())
	add_child(back)
	resized.connect(arrange)
	arrange()

func add_option(b: Button) -> void:
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = SIZE_FILL
	b.custom_minimum_size = Vector2(260,58)
	b.add_theme_font_size_override("font_size",26)
	var off := Look.box(Color.TRANSPARENT,0,Vector4(24,10,16,10))
	var active := Look.box(Color(0.98,0.77,0.48,0.115),0,Vector4(24,10,16,10))
	active.border_color = Look.AMBER
	active.border_width_left = 4
	b.add_theme_stylebox_override("normal",off)
	for state in ["focus","hover","pressed"]: b.add_theme_stylebox_override(state,active)
	nav.add_child(b)

func update_page(c: Node, margin: float) -> void:
	if c:
		chapter_no = c.part
		chart.refresh(c)
	inset = margin
	objective.text = chart.task
	arrange()

func show_map(on: bool) -> void:
	expanded = on
	arrange()
	if on: back.grab_focus()

func arrange() -> void:
	var x := maxf(size.x*0.065,inset+24)
	var split := x if expanded else maxf(size.x*0.385,x+350)
	nav.visible = not expanded
	back.visible = expanded
	back.position = Vector2(size.x-x-166, size.y*0.073)
	nav.position = Vector2(x,size.y*0.34)
	nav.size = Vector2(minf(size.x*0.24,split-x-52),320)
	chart.position = Vector2(split,size.y*0.205)
	chart.size = Vector2(size.x-split-x, size.y*0.48)
	title.text = ("Peta   /   " if expanded else "") + chart.heading
	title.position = Vector2(split,size.y*0.205-70)
	objective.position = Vector2(split,size.y*0.833)
	objective.size = Vector2(chart.size.x,84)
	queue_redraw()

func _draw() -> void:
	var x := nav.position.x
	var left := chart.position.x
	var right := chart.position.x + chart.size.x
	if not expanded:
		var upper := size.y*0.17
		draw_string(font,Vector2(x,upper),"KA   63     /     WARINGIN TUA",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Look.AMBER)
		draw_string(thin,Vector2(x,upper+77),"Jeda",HORIZONTAL_ALIGNMENT_LEFT,-1,76,Color("f1eee6"))
		draw_line(Vector2(x,upper+96),Vector2(x+nav.size.x,upper+96),Color(1,1,1,0.18),1.5)
		var ch: String = ["", "BAB  01","BAB  02","BAB  03","EPILOG","EPILOG"][chapter_no]
		draw_string(font,Vector2(x,size.y*0.90),ch,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Look.DIM)
		for i in 3:
			var p := Vector2(x+108+i*55,size.y*0.90-6)
			draw_line(p,p+Vector2(49,0),Look.AMBER if i<chapter_no else Color(1,1,1,0.18),3)
	var y := size.y*0.73
	var pos := Vector2(left+9,y)
	draw_circle(pos,7,Chart.MINT)
	draw_string(font,pos+Vector2(17,6),"Kamu",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Look.TEXT)
	chart_icon(Vector2(left+130,y))
	draw_string(font,Vector2(left+148,y+6),"Tujuan",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Look.TEXT)
	draw_string(font,Vector2(left+244,y+6),"×  Tertutup",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("ffa18b"))
	draw_line(Vector2(left,y+29),Vector2(right,y+29),Color(1,1,1,0.16),1)
	if objective.text != "":
		draw_string(font,Vector2(left,size.y*0.814),"TUJUAN SAAT INI",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Look.AMBER)

func chart_icon(p: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*9,p+Vector2.RIGHT*9,p+Vector2.DOWN*9,p+Vector2.LEFT*9]),Look.AMBER)
