extends RefCounted
## Measure the actual font. Prefer the end of a clause to an isolated last word.
static func width(font: Font, size: int, words: String) -> float:
	return font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x

static func split(words: String, font: Font, size: int, limit: float) -> Array[String]:
	var result: Array[String] = []
	var remaining := words.replace("\n"," ").strip_edges()
	while not remaining.is_empty():
		if width(font,size,remaining) <= limit:
			result.append(remaining)
			break
		var best := INF
		var cut := -1
		var end := -1
		var i := remaining.find(" ")
		while i > 0:
			var first := remaining.left(i)
			var a := width(font,size,first)
			if a > limit: break
			end = i
			var b := width(font,size,remaining.substr(i+1))
			if b <= limit:
				var cost := absf(a-b)
				if first[-1] in [".",",","?","!","…"]: cost -= limit*0.42
				if first.get_slice(" ",first.get_slice_count(" ")-1) in ["ke","di","dari","si","yang","Pak","Mbah"]: cost += limit*0.20
				if cost < best:
					best = cost
					cut = i
			i = remaining.find(" ",i+1)
		if cut > 0:
			result.append(remaining.left(cut)+"\n"+remaining.substr(cut+1))
			break
		if end < 1: # Unbroken word. Leave glyph boundaries to TextServer.
			result.append(remaining)
			break
		# More than two lines on a narrow screen. Show the leading phrase
		# first, then balance the rest. Never reduce the selected text size.
		var next := remaining.substr(end+1).strip_edges()
		var second := next.find(" ")
		var stop := 0
		while second > 0 and width(font,size,next.left(second)) <= limit:
			if width(font,size,next.substr(second+1)) < limit*0.48: break
			stop = second
			second = next.find(" ",second+1)
		if stop > 0:
			result.append(remaining.left(end)+"\n"+next.left(stop))
			remaining = next.substr(stop+1).strip_edges()
		else:
			result.append(remaining.left(end))
			remaining = next
	if result.is_empty(): result.append("")
	return result
