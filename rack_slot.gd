extends Control
var arena: Control
var slot_index: int
func _can_drop_data(_position: Vector2,data: Variant) -> bool:
	return not arena.busy and not arena.game.finished and data is Dictionary and data.has("tile")
func _drop_data(_position: Vector2,data: Variant):
	arena.move_to_slot(data.tile,slot_index)
