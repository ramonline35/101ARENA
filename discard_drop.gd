extends Button
var arena: Control
func _can_drop_data(_position: Vector2,data: Variant) -> bool:
	return data is Dictionary and data.has("tile")
func _drop_data(_position: Vector2,data: Variant):
	arena.call_deferred("drop_discard",data.tile)
