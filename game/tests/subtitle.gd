extends "res://tests/tamat.gd"
## Layout in logical units including the phone's largest action buttons.
func run() -> void:
	var hud = game.hud
	var settings = game.Settings
	var phrase := "Kereta enam tiga masih menunggu di sinyal masuk. Boleh kami pulang sekarang?"
	for mobile in [true,false]:
		settings.touch = mobile
		for ratio in [4.0/3.0,16.0/9.0,2340.0/1080.0]:
			var h := maxf(720 if mobile else 1080,1280.0/ratio)
			hud.page.size = Vector2(roundf(ratio*h),h)
			hud.touch.margin = Vector2(40,48)
			hud.safe_bottom = 34 if mobile else 0
			settings.thumb = 1.4
			for size in 3:
				settings.subtitle = size
				for position in 3:
					settings.baseline = position
					hud.style_captions()
					hud.tell(phrase,6.0,"Penelepon")
					await get_tree().process_frame
					await get_tree().process_frame
					var bounds: Rect2 = hud.captions.get_rect()
					var end: float = bounds.end.y
					var ok: bool = absf(end - h + maxf(hud.safe_bottom+12.0,roundf(h*[0.06,0.10,0.15][position]))) < 1.1
					var center: float = hud.page.size.x*0.5
					if mobile: center = minf(center,hud.touch.spot("aksi").x-hud.touch.radius("aksi")-18.0-bounds.size.x*0.5)
					ok = ok and absf(bounds.get_center().x-center) < 1.1
					if mobile:
						ok = ok and bounds.end.x <= hud.touch.spot("aksi").x - hud.touch.radius("aksi") - 8
						ok = ok and bounds.position.x > hud.touch.home().x + hud.touch.RING
					var text := ""
					for chunk in hud.chunks:
						text += " " + chunk.replace("\n"," ")
						ok = ok and chunk.count("\n") <= 1
						for row in chunk.split("\n"):
							ok = ok and hud.body.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,hud.line.get_theme_font_size("font_size")).x <= bounds.size.x
					ok = ok and text.strip_edges() == phrase
					hud.tell(phrase,5.0)
					for thought in hud.chunks:
						ok = ok and thought.begins_with("(") and thought.ends_with(")")
					hud.tell("Pulang.")
					await get_tree().process_frame
					await get_tree().process_frame
					ok = ok and absf(hud.captions.get_rect().end.y-end) < 1.1 and not hud.speaker.visible
					check(ok,"layar %s  sentuh %s  ukuran %d  posisi %d  batas %s" % [hud.page.size,mobile,size,position,bounds])
	settings.write()
	settings.baseline = 0
	settings.read()
	check(settings.baseline == 2,"posisi tersimpan")
	settings.reset("teks")
	check(settings.baseline == 1 and settings.subtitle == 1,"posisi kembali ke standar")
	await preload("res://tests/selesai.gd").finish(game,bad)
