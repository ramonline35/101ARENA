extends RefCounted
const Rules = preload("res://rules.gd")
static func arrange(hand: Array,joker: Dictionary,pairs: bool) -> Array:
	var result: Array = []
	for group in groups(hand,joker,pairs):
		result.append_array(group)
	return result

static func groups(hand: Array,joker: Dictionary,pairs: bool) -> Array:
	var pool = hand.duplicate()
	var result: Array = []
	while pool.size() >= (2 if pairs else 3):
		var best: Array = []
		var score := -1
		for a in range(pool.size()-1):
			for b in range(a+1,pool.size()):
				if pairs:
					if Rules.pair_valid(pool[a],pool[b],joker):
						var x = Rules.effective(pool[a],joker)
						var y = Rules.effective(pool[b],joker)
						var value = 1 if x.wild or y.wild else 10
						if value > score:
							best = [a,b]
							score = value
				else:
					for c in range(b+1,pool.size()):
						var value = Rules.meld_score([pool[a],pool[b],pool[c]],joker)
						if value > score:
							best = [a,b,c]
							score = value
		if best.is_empty() or score < 0:
			break
		var group: Array = []
		for i in best:
			group.append(pool[i])
		group.sort_custom(func(a,b): return a.number*4+a.color < b.number*4+b.color)
		result.append(group)
		best.reverse()
		for i in best:
			pool.remove_at(i)
	pool.sort_custom(func(a,b): return a.color*20+a.number < b.color*20+b.number)
	if not pool.is_empty():
		result.append(pool)
	return result
