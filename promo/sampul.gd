extends "res://tests/ketukan.gd"

func run() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	seed(6308)
	game.stay = true
	game.begin()
	game.hud.hide()
	var p = game.player
	var c = game.chapter
	var cam = game.cam
	var s = game.station
	var m = game.master
	c.due.clear()
	c.leaves.clear()
	c.locked = false
	c.live = false
	get_window().scaling_3d_scale = 1.0
	s.door_t = -1.0
	s.door_level = 1.0
	s.lamp("kantor",true,true)
	s.lamp("hall",true,true)
	m.call_off()
	p.global_position = Vector3(0.42, 0, 2.1)
	p.lit = false
	p.torch_up = false
	p.control = true
	p.arm = 0.0
	p.power = 0.0
	p.wish = Vector2.ZERO
	p.yaw = 0.0
	p.rotation.y = 0.0
	cam.snap(p.global_position,0)
	for k in 32: game.frame(DT)
	p.visible = false
	m.visible = true
	var layer := CanvasLayer.new()
	layer.layer = 110
	add_child(layer)
	var veil := ColorRect.new()
	veil.size = get_viewport().get_visible_rect().size
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = """
shader_type canvas_item;
uniform sampler2D frame : hint_screen_texture, filter_linear_mipmap;
void fragment() {
	vec3 light = textureLod(frame, SCREEN_UV, 0.).rgb;
	vec3 scatter = textureLod(frame, SCREEN_UV, 4.).rgb;
	float edge = distance(UV*vec2(.65,1.),vec2(.33,.56));
	float falloff = smoothstep(.24,.61,edge);
	float grit = fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))))-.5;
	vec3 c = mix(light,scatter,.075) * vec3(1.07,1.075,1.04);
	c *= 1.0-.46*falloff-.24*(1.-smoothstep(.25,.51,UV.y));
	COLOR = vec4(c + grit*.033,1.);
}
"""
	veil.material = material
	layer.add_child(veil)
	var art := Title.new()
	layer.add_child(art)
	art.scale = Vector2.ONE * get_viewport().get_visible_rect().size.x / 1080.0

	# Use the live camera so rain depth, occlusion and the lamp halo agree.
	var eye := Vector3(-3.79, 0.15, 5.4)
	m.stand(Vector3(-4.77, 0, -3.94), eye)
	cam.post = [eye, Vector3(-5.21, 1.66, -8.0), 36.0]
	for k in 8:
		game.frame(DT)
	m.rotation.y -= 0.85
	m.head.rotation = Vector3(-0.19, 0.76, -0.045)
	s.tick(0, cam, p)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	var error := frame.save_png(dest.path_join("Sampul-Ambang-Interactive.png"))
	if error != OK:
		push_error(error_string(error))
		get_tree().quit(1)
		return
	await preload("res://tests/selesai.gd").finish(game, 0)


class Title extends Node2D:
	const FACE = preload("res://ui/fonts/Spectral-Regular.ttf")
	const LABEL = preload("res://ui/fonts/Inter-Medium.otf")

	func type_line(copy: String, face: Font, sz: int, space: int, y: float, color: Color, stretch := 1.0) -> void:
		var font := FontVariation.new()
		font.base_font = face
		font.spacing_glyph = space
		var w := font.get_string_size(copy, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x - space
		draw_set_transform(Vector2(540.0 - w * stretch * 0.5, y), 0.0, Vector2(stretch, 1))
		draw_string(font, Vector2.ZERO, copy, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, color)
		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		var ivory := Color("eee9da")
		type_line("STASIUN", LABEL, 43, 19, 510, ivory)
		type_line("WARINGIN TUA", FACE, 132, -3, 653, ivory, 0.89)
		type_line("AMBANG INTERACTIVE", LABEL, 32, 9, 1708, Color("cbc9bf"))
