extends RefCounted
var stock: Array = []
var hands: Array = []
var discards: Array = []
var indicator: Dictionary
var joker: Dictionary
var turn := 0
var drawn := true
var finished := false
var winner := -1
var scores: Array = [0,0,0,0]
var opened: Array = [false,false,false,false]
var table_groups: Array = [[],[],[],[]]
const Rules = preload("res://rules.gd")
func start():
	stock.clear()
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
	elif Rules.opening_score(tiles,joker) < 101:
		return false
	used.sort()
	used.reverse()
	for index in used:
		hands[p].remove_at(index)
	table_groups[p] = tiles
	opened[p] = true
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

func bot_discard(p: int) -> int:
	var hand: Array = hands[p]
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
				value += 3.0
			elif a.color == b.color and absi(a.number-b.number) <= 2:
				value += 4.0 if absi(a.number-b.number)==1 else 2.0
		value -= a.number * 0.05
		if value < lowest:
			lowest = value
			best = i
	return best
