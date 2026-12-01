extends RefCounted
# A natural joker may substitute any tile; fake jokers represent its printed identity.
static func effective(t: Dictionary, joker: Dictionary) -> Dictionary:
	if t.fake:
		return {"color":joker.color,"number":joker.number,"wild":false}
	return {"color":t.color,"number":t.number,"wild":t.color == joker.color and t.number == joker.number}

static func meld_score(tiles: Array, joker: Dictionary) -> int:
	if tiles.size() < 3 or tiles.size() > 13:
		return -1
	var ts: Array = []
	for t in tiles:
		ts.append(effective(t,joker))
	var best := -1
	if ts.size() <= 4:
		for n in range(1,14):
			var used: Array = []
			var valid := true
			for t in ts:
				if t.wild:
					continue
				if t.number != n or t.color in used:
					valid = false
					break
				used.append(t.color)
			if valid:
				best = maxi(best,n*ts.size())
	for c in range(4):
		for start in range(1,15-ts.size()):
			var used: Array = []
			var valid := true
			for t in ts:
				if t.wild:
					continue
				if t.color != c or t.number < start or t.number >= start+ts.size() or t.number in used:
					valid = false
					break
				used.append(t.number)
			if valid:
				var score := 0
				for n in range(start,start+ts.size()):
					score += n
				best = maxi(best,score)
	return best

static func pair_valid(a: Dictionary,b: Dictionary,joker: Dictionary) -> bool:
	var x = effective(a,joker)
	var y = effective(b,joker)
	return x.wild or y.wild or (x.color == y.color and x.number == y.number)

static func opening_score(groups: Array,joker: Dictionary) -> int:
	var total := 0
	for group in groups:
		var score = meld_score(group,joker)
		if score < 0:
			return -1
		total += score
	return total
