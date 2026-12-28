extends Control
## Keep the explorer (framed on the left) visible. Only open the full
## railway plan when the player asks for it.
const Look = preload("res://ui/look.gd")
const Chart = preload("res://ui/peta.gd")
const List = preload("res://ui/menu_list.gd")
const Book = preload("res://core/warisan.gd")
const CHAPTERS := ["", "Kereta Terakhir", "Penumpang ke-63", "Kali Lawang", "04.12", "Kursi ke-63"]
var chart := Chart.new()
var nav := List.new()
var back := Button.new()
var expanded := false
var chapter_no := 0
var inset := 0.0
signal close_map
signal changed_view

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	add_child(nav)
	add_child(chart)
	back.text = "Kembali"
	back.custom_minimum_size = Vector2(166,54)
	back.pressed.connect(func() -> void: close_map.emit())
	add_child(back)
	resized.connect(arrange)
	arrange()

func add_option(b: Button) -> void:
	nav.option(b)

func update_page(c: Node, margin: float) -> void:
	if c:
		chapter_no = c.part
		chart.refresh(c)
	inset = margin
	arrange()

func show_map(on: bool) -> void:
	expanded = on
	arrange()
	changed_view.emit()
	if on: back.grab_focus()

func arrange() -> void:
	var margin := maxf(size.x*0.077,inset+20)
	nav.visible = not expanded
	back.visible = expanded
	chart.visible = expanded
	nav.size = Vector2(clampf(size.x*0.23,260,430),350)
	nav.position = Vector2(size.x-margin-nav.size.x,size.y*0.50-175)
	back.position = Vector2(size.x-margin-166,size.y*0.085)
	chart.position = Vector2(margin,size.y*0.22)
	chart.size = Vector2(size.x-2*margin,size.y*0.56)
	queue_redraw()

func _draw() -> void:
	var x := chart.position.x
	if not expanded:
		if chapter_no > 0:
			var at := Vector2(x,size.y*0.86)
			var ch := "BAB  %02d" % (chapter_no-2 if chapter_no >= 6 else chapter_no) if chapter_no not in [4,5] else "EPILOG"
			draw_string(Look.TRACKED,at-Vector2(0,53),ch,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Look.DIM)
			draw_string(Look.DISPLAY,at,Book.NAMES[chapter_no] if chapter_no >= 6 else CHAPTERS[chapter_no],HORIZONTAL_ALIGNMENT_LEFT,-1,46,Look.TEXT)
		return
	draw_string(Look.DISPLAY,Vector2(x,size.y*0.15),chart.heading,HORIZONTAL_ALIGNMENT_LEFT,-1,52,Look.TEXT)
	var y := size.y*0.87
	draw_arc(Vector2(x+9,y),8,0,TAU,32,Look.TEXT,2,true)
	draw_string(Look.BODY,Vector2(x+29,y+7),"Kamu",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Look.TEXT)
	draw_string(Look.BODY,Vector2(x+150,y+7),"×   Tertutup",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Look.DIM)
