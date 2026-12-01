extends RefCounted
var stock: Array = []
var hands: Array = []
var discards: Array = []
var indicator: Dictionary
var joker: Dictionary
var turn := 0
var drawn := true
func start():
	stock.clear()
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
