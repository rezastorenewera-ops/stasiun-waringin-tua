extends Button
## A text value and a small square. The state is readable without colour.
func _init() -> void:
	toggle_mode = true
	custom_minimum_size = Vector2(170,44)
	toggled.connect(func(_on: bool) -> void: queue_redraw())
	for state in ["normal","hover","pressed","hover_pressed","focus"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())

func _draw() -> void:
	var ink := Color.WHITE if button_pressed else Color(1,1,1,0.74)
	var center := Vector2(size.x-16,size.y*0.5)
	draw_rect(Rect2(center-Vector2(10,10),Vector2(20,20)),ink,false,1.6,true)
	if button_pressed:
		draw_polyline(PackedVector2Array([center+Vector2(-5,0),center+Vector2(-1,4),center+Vector2(6,-5)]),ink,2.5,true)
	draw_string(get_theme_default_font(),Vector2(0,center.y+7),"Aktif" if button_pressed else "Mati",HORIZONTAL_ALIGNMENT_RIGHT,size.x-43,21,ink)
