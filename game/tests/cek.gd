extends SceneTree
## Loads every script and scene once: prints what does not parse.   godot --headless --path game -s res://tests/cek.gd
func _init() -> void:
	var n := 0; var bad := 0
	for d in ["core", "lite", "player", "master", "audio", "ui", "tests", "world", "tools"]:
		if not DirAccess.dir_exists_absolute("res://" + d): continue
		for f in DirAccess.get_files_at("res://" + d): if f.ends_with(".gd"): n += 1; var x = load("res://%s/%s" % [d, f]); if x == null or not (x as GDScript).can_instantiate() and not f in ["cek.gd"]: bad += 1; print("RUSAK ", d, "/", f)
	print("skrip ", n, " rusak ", bad); quit(1 if bad else 0)
