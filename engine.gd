extends RefCounted
var stock: Array = []
var hands: Array = []
var discards: Array = []
var indicator: Dictionary
var joker: Dictionary
var difficulty := 1
var progressive := false
var opening_limit := 101
var turn := 0
var drawn := true
var finished := false
var crazy_mode := false
var caught := false
var penalties: Array = [0,0,0,0]
var stolen: Array = [false,false,false,false]
var winner := -1
var scores: Array = [0,0,0,0]
var opened: Array = [false,false,false,false]
var table_groups: Array = [[],[],[],[]]
const Rules = preload("res://rules.gd")
func start():
	stock.clear()
	opening_limit = 101
	caught = false
	penalties = [0,0,0,0]
	stolen = [false,false,false,false]
	finished = false
	winner = -1
	scores = [0,0,0,0]
	opened = [false,false,false,false]
	table_groups = [[],[],[],[]]
	hands = [[], [], [], []]
	discards = [[], [], [], []]
	for c in range(4):
		for n in range(1,14):
			for copy in range(2):
				stock.append({"color":c,"number":n,"fake":false})
	for i in range(2):
		stock.append({"color":-1,"number":0,"fake":true})
	stock.shuffle()
	for i in range(stock.size()):
		if not stock[i].fake:
			indicator = stock.pop_at(i)
			break
	joker = {"color":indicator.color,"number":indicator.number % 13 + 1}
	for p in range(4):
		for i in range(21 + int(p == 0)):
			hands[p].append(stock.pop_back())
	turn = 0
	drawn = true
func draw_tile(p: int, previous := false) -> bool:
	if finished or p != turn or drawn:
		return false
	var source: Array = discards[(p+3)%4] if previous else stock
	if source.is_empty():
		return false
	hands[p].append(source.pop_back())
	drawn = true
	return true
func discard(p: int, index: int) -> bool:
	if finished or p != turn or not drawn or index < 0 or index >= hands[p].size():
		return false
	discards[p].append(hands[p].pop_at(index))
	if hands[p].is_empty() and opened[p]:
		finish_round(p)
		return true
	turn = (turn+1)%4
	drawn = false
	return true

func open_hand(p: int, groups: Array, pairs := false) -> bool:
	if finished or p != turn or not drawn or opened[p] or groups.is_empty():
		return false
	var used: Array = []
	var tiles: Array = []
	for group in groups:
		var meld: Array = []
		for index in group:
			if not index is int or index < 0 or index >= hands[p].size() or index in used:
				return false
			used.append(index)
			meld.append(hands[p][index])
		if pairs and (meld.size() != 2 or not Rules.pair_valid(meld[0],meld[1],joker)):
			return false
		tiles.append(meld)
	if used.size() >= hands[p].size():
		return false
	if pairs:
		if groups.size() < 5:
			return false
	elif Rules.opening_score(tiles,joker) < opening_limit:
		return false
	used.sort()
	used.reverse()
	for index in used:
		hands[p].remove_at(index)
	table_groups[p] = tiles
	opened[p] = true
	if progressive and not pairs:
		opening_limit = maxi(opening_limit,Rules.opening_score(tiles,joker)+1)
	return true

func finish_round(p: int):
	finished = true
	winner = p
	for i in range(4):
		if i == p:
			scores[i] = -101
		elif not opened[i]:
			scores[i] = 202
		else:
			for t in hands[i]:
				var e = Rules.effective(t,joker)
				scores[i] += 101 if e.wild else e.number
		scores[i] += penalties[i]

func bot_discard(p: int) -> int:
	var hand: Array = hands[p]
	if difficulty == 0 and randf() < 0.35:
		return randi_range(0,hand.size()-1)
	var best := -1
	var lowest := INF
	for i in range(hand.size()):
		var a = Rules.effective(hand[i],joker)
		var value := 0.0
		if a.wild:
			value += 1000
		for k in range(hand.size()):
			if k == i:
				continue
			var b = Rules.effective(hand[k],joker)
			if b.wild:
				continue
			if a.number == b.number:
				value += 5.0 if p == 2 else 3.0
			elif a.color == b.color and absi(a.number-b.number) <= 2:
				value += (5.0 if p == 1 else 4.0) if absi(a.number-b.number)==1 else 2.0
		if difficulty >= 2 and not a.wild:
			for owner in range(4):
				for group in table_groups[owner]:
					if group.size() >= 3:
						var candidate = group.duplicate()
						candidate.append(hand[i])
						if Rules.meld_score(candidate,joker) >= 0:
							value += 8.0
		if difficulty == 3 and not a.wild:
			for tile in discards[(p+1)%4]:
				if tile == hand[i]:
					value -= 2.0
		value -= a.number * (0.15 if p == 3 else 0.05)
		if value < lowest:
			lowest = value
			best = i
	return best

func steal_tile(p: int, target: int, give_index: int) -> bool:
	if not crazy_mode or finished or p != turn or not drawn or p < 0 or p > 3 or target < 0 or target > 3 or target == p:
		return false
	if stolen[p] or give_index < 0 or give_index >= hands[p].size() or hands[target].is_empty():
		return false
	caught = randf() < 0.25
	if caught:
		stolen[p] = true
		penalties[p] += 50
		return true
	var index = randi_range(0,hands[target].size()-1)
	var temp = hands[p][give_index]
	hands[p][give_index] = hands[target][index]
	hands[target][index] = temp
	stolen[p] = true
	return true

func bot_open(p: int) -> bool:
	if opened[p] or not drawn or turn != p:
		return false
	var available: Array = range(hands[p].size())
	var groups: Array = []
	while available.size() >= 3:
		var best: Array = []
		var score := 0
		for a in range(available.size()-2):
			for b in range(a+1,available.size()-1):
				for d in range(b+1,available.size()):
					var indices = [available[a],available[b],available[d]]
					var points = Rules.meld_score([hands[p][indices[0]],hands[p][indices[1]],hands[p][indices[2]]],joker)
					if points > score:
						score = points
						best = indices
		if best.is_empty() or available.size() <= 3:
			break
		groups.append(best)
		for index in best:
			available.erase(index)
	return open_hand(p,groups)

func add_to_meld(p: int, owner: int, group_index: int, tile_index: int) -> bool:
	if finished or p != turn or not drawn or not opened[p] or hands[p].size() <= 1:
		return false
	if owner < 0 or owner > 3 or group_index < 0 or group_index >= table_groups[owner].size() or tile_index < 0 or tile_index >= hands[p].size():
		return false
	var group: Array = table_groups[owner][group_index]
	if group.size() < 3:
		return false
	var candidate = group.duplicate()
	candidate.append(hands[p][tile_index])
	if Rules.meld_score(candidate,joker) < 0:
		return false
	group.append(hands[p].pop_at(tile_index))
	return true

func bot_process_melds(p: int):
	if not opened[p] or not drawn or turn != p:
		return
	var changed := true
	while changed and hands[p].size() > 1:
		changed = false
		for owner in range(4):
			for g in range(table_groups[owner].size()):
				for i in range(hands[p].size()-1,-1,-1):
					if add_to_meld(p,owner,g,i):
						changed = true
						break
				if changed:
					break
			if changed:
				break

func bot_draw(p: int) -> bool:
	if difficulty > 0 and not discards[(p+3)%4].is_empty():
		var candidate = Rules.effective(discards[(p+3)%4].back(),joker)
		var matches := 0
		for tile in hands[p]:
			var other = Rules.effective(tile,joker)
			if not other.wild and (candidate.number == other.number or (candidate.color == other.color and absi(candidate.number-other.number) <= 2)):
				matches += 1
		if candidate.wild or matches >= (3 if difficulty == 1 else (2 if difficulty == 2 else 1)):
			if draw_tile(p,true):
				return true
	return draw_tile(p) or draw_tile(p,true)
