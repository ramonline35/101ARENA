extends Button
var arena: Control
var tile_index: int
func _get_drag_data(_position: Vector2) -> Variant:
	var preview = Label.new()
	preview.text = text
	preview.add_theme_font_size_override("font_size",40)
	set_drag_preview(preview)
	return {"tile":tile_index}
func _can_drop_data(_position: Vector2,data: Variant) -> bool:
	return data is Dictionary and data.has("tile")
func _drop_data(_position: Vector2,data: Variant):
	arena.reorder_tile(data.tile,tile_index)
