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
var objective := Label.new()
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
	add_child(objective)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.add_theme_font_size_override("font_size",25)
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
	objective.text = chart.task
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
	objective.visible = expanded
	nav.size = Vector2(clampf(size.x*0.23,260,430),350)
	nav.position = Vector2(size.x-margin-nav.size.x,size.y*0.54-175)
	back.position = Vector2(size.x-margin-166,size.y*0.085)
	chart.position = Vector2(margin,size.y*0.215)
	chart.size = Vector2(size.x-2*margin,size.y*0.48)
	objective.position = Vector2(margin,size.y*0.845)
	objective.size = Vector2(chart.size.x,82)
	queue_redraw()

func _draw() -> void:
	var x := chart.position.x
	if not expanded:
		var lead := nav.position + Vector2(0,-24)
		draw_string(Look.TRACKED,lead,"JEDA",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Look.TEXT)
		draw_line(lead+Vector2(92,-7),lead+Vector2(nav.size.x,-7),Color(1,1,1,0.32),1,true)
		if chapter_no > 0:
			var at := Vector2(x,size.y*0.88)
			var ch := "BAB  %02d" % (chapter_no-2 if chapter_no >= 6 else chapter_no) if chapter_no not in [4,5] else "EPILOG"
			draw_string(Look.TRACKED,at-Vector2(0,43),ch,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Look.TEXT)
			draw_string(Look.DISPLAY,at,Book.NAMES[chapter_no] if chapter_no >= 6 else CHAPTERS[chapter_no],HORIZONTAL_ALIGNMENT_LEFT,-1,36,Look.TEXT)
		return
	draw_string(Look.DISPLAY,Vector2(x,size.y*0.15),chart.heading,HORIZONTAL_ALIGNMENT_LEFT,-1,52,Look.TEXT)
	var y := size.y*0.747
	draw_arc(Vector2(x+9,y),8,0,TAU,32,Look.TEXT,2,true)
	draw_string(Look.BODY,Vector2(x+29,y+7),"Kamu",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Look.TEXT)
	var q := Vector2(x+154,y)
	draw_colored_polygon(PackedVector2Array([q+Vector2.UP*9,q+Vector2.RIGHT*9,q+Vector2.DOWN*9,q+Vector2.LEFT*9]),Chart.TARGET)
	draw_string(Look.BODY,q+Vector2(20,7),"Tujuan",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Look.TEXT)
	draw_string(Look.BODY,Vector2(x+300,y+7),"×   Tertutup",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Look.TEXT)
	if not objective.text.is_empty():
		draw_string(Look.TRACKED,Vector2(x,size.y*0.825),"TUJUAN",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Look.DIM)
