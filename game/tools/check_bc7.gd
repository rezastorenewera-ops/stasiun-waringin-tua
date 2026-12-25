extends SceneTree
# largest visible error of the compressed colour maps against their source files
func _init() -> void:
	var worst := 99.0
	for f in DirAccess.get_files_at("res://textures"):
		if not (f.ends_with("_col.png") or f.ends_with("_col.jpg")): continue
		var a := Image.load_from_file("res://textures/" + f); var t: Texture2D = load("res://textures/" + f); var b := t.get_image(); var fm := b.get_format(); b.decompress(); b.convert(Image.FORMAT_RGB8); a.convert(Image.FORMAT_RGB8); var m := a.compute_image_metrics(b, false); worst = minf(worst, m.peak_snr); print("%-42s format %d  PSNR %.1f dB  terbesar %d/255" % [f, fm, m.peak_snr, m.max])
	print("terburuk %.1f dB" % worst); quit()
