extends RefCounted
## Which of the five modes suits the graphics card, from its name alone. Careful by design: a mode too low is one click away from a better one, a mode too high looks like a broken game.
static func line(path: String) -> String: var f := FileAccess.open(path, FileAccess.READ); return f.get_line().strip_edges() if f else ""
static func names() -> Array[String]:      # the card in use, and any stronger one a laptop keeps beside it
	var a: Array[String] = [RenderingServer.get_video_adapter_name()]
	if OS.get_name() == "Linux":
		var d := "/proc/driver/nvidia/gpus"
		if DirAccess.dir_exists_absolute(d):
			for g in DirAccess.get_directories_at(d):
				var s := line("%s/%s/information" % [d, g]); if s.begins_with("Model:"): a.append(s.substr(6).strip_edges())
	return a
static func has(s: String, pattern: String) -> bool: return RegEx.create_from_string(pattern).search(s) != null
static func rate(card: String) -> int:
	var n := card.to_lower()
	if has(n, "rtx\\s*\\d{4}"): return 1
	if has(n, "gtx\\s*(16\\d\\d|10[78]0)"): return 2
	if has(n, "gtx\\s*(1060|9[78]0)"): return 3
	if has(n, "rx\\s*([5679]\\d{3})"): return 3 if has(n, "rx\\s*(5300|6300|6400|6500)") else 1
	if has(n, "rx\\s*vega|radeon vii|rx\\s*5[789]0"): return 2
	if has(n, "rx\\s*4[78]0"): return 3
	if has(n, "arc.*[ab][57]\\d0"): return 1
	return 4
static func suggest() -> Array:      # [mode, the card it was chosen for]
	var best := 4; var card := RenderingServer.get_video_adapter_name()
	for n in names(): var r := rate(n); if r < best: best = r; card = n
	return [best, card]
