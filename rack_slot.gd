extends Control
var arena: Control
var slot_index: int
func _can_drop_data(_position: Vector2,data: Variant) -> bool:
	if not data is Dictionary or arena.busy or arena.game.finished:
		return false
	if data.has("stock"):
		return arena.can_draw_previous() if data.get("previous",false) else arena.can_draw_stock()
	return data.has("tile") and not arena.drawing_stock
func _drop_data(_position: Vector2,data: Variant):
	if data.has("stock"):
		arena.draw_stock_to_slot(slot_index,data.get("previous",false))
	else:
		arena.move_to_slot(data.tile,slot_index)
