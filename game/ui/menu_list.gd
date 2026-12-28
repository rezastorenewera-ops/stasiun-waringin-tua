extends VBoxContainer
## One focus marker shared by pointer, touch, D-pad and keyboard.
const Look = preload("res://ui/look.gd")
var cursor := -1.0
var motion: Tween
var selected: Button

func _ready() -> void:
	add_theme_constant_override("separation", 2)
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE
	sort_children.connect(reseat)
	visibility_changed.connect(reseat)

func option(b: Button) -> void:
	b.add_theme_font_override("font",Look.DISPLAY)
	b.add_theme_font_size_override("font_size",34)
	b.add_theme_color_override("font_color",Color(0.95,0.94,0.90,0.67))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = SIZE_FILL
	b.custom_minimum_size = Vector2(250,66)
	b.mouse_entered.connect(func() -> void:
		if b.is_visible_in_tree() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			b.grab_focus())
	b.focus_entered.connect(select.bind(b))
	add_child(b)

func reseat() -> void:
	if motion: motion.kill()
	if not is_visible_in_tree() or not selected or not selected.visible:
		cursor = -1.0
	else:
		cursor = selected.position.y + selected.size.y * 0.5
	queue_redraw()

func select(b: Button) -> void:
	selected = b
	var y := b.position.y + b.size.y*0.5
	if cursor < 0.0 or is_zero_approx(b.size.y):
		reseat()
		return
	if motion: motion.kill()
	motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_method(move_cursor,cursor,y,0.15)

func move_cursor(y: float) -> void:
	cursor = y
	queue_redraw()

func _draw() -> void:
	if cursor < 0.0: return
	var tip := Vector2(-18,cursor+1)
	draw_line(tip-Vector2(59,0),tip,Look.AMBER,1.4,true)
	draw_line(tip-Vector2(6,0),tip,Look.TEXT,3.8,true)
