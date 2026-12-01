extends Button
var arena: Control
func _get_drag_data(at: Vector2) -> Variant:
	if not arena.can_draw_stock():
		return null
	var preview = Button.new()
	preview.text = "▧"
	preview.size = Vector2(52,74)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var root = Control.new()
	root.add_child(preview)
	preview.position = -at
	set_drag_preview(root)
	return {"stock":true}
