extends SceneTree
const Rules = preload("res://rules.gd")
const EngineGame = preload("res://engine.gd")
func tile(c,n):
	return {"color":c,"number":n,"fake":false}
func _initialize():
	var j = {"color":3,"number":13}
	assert(Rules.meld_score([tile(0,10),tile(0,11),tile(0,12)],j)==33)
	assert(Rules.meld_score([tile(0,8),tile(1,8),tile(2,8)],j)==24)
	assert(Rules.meld_score([tile(0,8),tile(0,8),tile(2,8)],j)==-1)
	assert(Rules.meld_score([tile(0,10),tile(3,13),tile(0,12)],j)==33)
	assert(Rules.pair_valid(tile(1,4),tile(1,4),j))
	var g = EngineGame.new()
	g.start()
	assert(g.hands[0].size()==22)
	assert(g.hands[1].size()==21)
	assert(g.stock.size()==20)
	assert(g.discard(0,0))
	assert(g.draw_tile(1))
	print("Rule smoke tests passed")
	quit()
