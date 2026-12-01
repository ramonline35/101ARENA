extends RefCounted
var stock: Array = []
var hands: Array = []
var discards: Array = []
var indicator: Dictionary
var joker: Dictionary
var turn := 0
var drawn := true
var opened: Array = [false,false,false,false]
var table_groups: Array = [[],[],[],[]]
const Rules = preload("res://rules.gd")
func start():
	stock.clear()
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
	if p != turn or drawn:
		return false
	var source: Array = discards[(p+3)%4] if previous else stock
	if source.is_empty():
		return false
	hands[p].append(source.pop_back())
	drawn = true
	return true
func discard(p: int, index: int) -> bool:
	if p != turn or not drawn or index < 0 or index >= hands[p].size():
		return false
	discards[p].append(hands[p].pop_at(index))
	turn = (turn+1)%4
	drawn = false
	return true

func open_hand(p: int, groups: Array, pairs := false) -> bool:
	if p != turn or not drawn or opened[p] or groups.is_empty():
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
