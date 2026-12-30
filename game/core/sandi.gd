extends RefCounted
## A relay is scrambled by reversible switches. A wire board is a rotated
## spanning tree. Both start solvable by construction.
const DIR := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
var spec: Array
var kind: String
var n := 0
var cells: Array[int] = []
var answer: Array[int] = []
var lit := {}
var remaining := {}
var sequence: Array[int] = []
var selected := -1
var turns: Array[int] = []
var options: Array = []

func _init(task: Array, choices := []) -> void:
	spec = task
	kind = task[0]
	match kind:
		"pilih": options = choices
		"saksi": options = spec[2]
		"kode":
			for i in spec[2].length(): cells.append(0)
		"urut":
			options = spec[2].duplicate()
			options.shuffle()
			if options == spec[2]: options.reverse()
		"jalur","relai":
			n = spec[2]
			var rng := RandomNumberGenerator.new()
			rng.seed = spec[3]
			cells.resize(n*n)
			if kind == "relai":
				cells.fill(1)
				for i in cells.size():
					if rng.randf() < 0.48: press(i)
				if solved(): press(n)
			else:
				for i in range(1,n*n):
					var up := i % n == 0 or (i >= n and rng.randf() < 0.5)
					cells[i] |= 1 if up else 8
					cells[i - (n if up else 1)] |= 4 if up else 2
				answer = cells.duplicate()
				for i in cells.size():
					for j in rng.randi_range(0,3): rotate_tile(i)
				power()
				if solved(): press(0)

	# Save only moves made by the player, relative to the generated board.
	if n: turns.resize(cells.size())

func snapshot() -> Array:
	match kind:
		"kode": return cells.duplicate()
		"relai","jalur": return turns.duplicate()
		"urut":
			var order := []
			for i in sequence: order.append(spec[2].find(options[i]))
			return order
	return []

func restore_moves(moves: Variant) -> void:
	if not moves is Array or moves.is_empty(): return
	# Never load a raw circuit or an answer. Replay a bounded, validated
	# set of presses on the same puzzle, even if the cards have shuffled.
	if kind == "urut":
		if moves.size() > options.size(): return
		var seen := {}
		for id in moves:
			if not id is int or id < 0 or id >= options.size() or seen.has(id): return
			seen[id] = true
		for id in moves: press(options.find(spec[2][id]))
		return
	if moves.size() != cells.size(): return
	var limit := 10 if kind == "kode" else (4 if kind == "jalur" else 2)
	for count in moves:
		if not count is int or count < 0 or count >= limit: return
	for i in moves.size():
		for j in moves[i]: press(i)

func neighbor(i: int, d: int) -> int:
	var p: Vector2i = Vector2i(i % n, floori(float(i)/n)) + DIR[d]
	return p.x + p.y*n if Rect2i(0,0,n,n).has_point(p) else -1

func rotate_tile(i: int) -> void:
	cells[i] = ((cells[i] << 1) & 15) | (cells[i] >> 3)

func power() -> void:
	lit = {0:true}
	var queue := [0]
	while not queue.is_empty():
		var i: int = queue.pop_back()
		for d in 4:
			var k := neighbor(i,d)
			if k < 0 or lit.has(k): continue
			if cells[i] & (1 << d) and cells[k] & (1 << ((d+2)%4)):
				lit[k] = true
				queue.append(k)

func press(i: int) -> void:
	if not turns.is_empty(): turns[i] = (turns[i]+1) % (4 if kind == "jalur" else 2)
	match kind:
		"relai":
			if not remaining.erase(i): remaining[i] = true
			cells[i] ^= 1
			for d in 4:
				var k := neighbor(i,d)
				if k >= 0: cells[k] ^= 1
		"jalur":
			rotate_tile(i)
			power()
		"kode": cells[i] = (cells[i]+1)%10
		"urut":
			if sequence.has(i): sequence.resize(sequence.find(i))
			else: sequence.append(i)
		_: selected = i

func solved() -> bool:
	match kind:
		"relai": return not cells.has(0)
		"jalur": return lit.size() == n*n
		"pilih": return selected >= 0 and selected < options.size()
		"saksi": return selected == spec[3]
		"kode":
			for i in cells.size():
				if cells[i] != int(spec[2][i]): return false
		"urut":
			if sequence.size() != options.size(): return false
			for i in sequence.size():
				if spec[2][i] != options[sequence[i]]: return false
	return true
