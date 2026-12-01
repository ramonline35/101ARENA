extends Button
var arena: Control
var tile_index: int
func _get_drag_data(at: Vector2) -> Variant:
	if arena.busy or arena.game.finished:
		return null
	var root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var preview = Button.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.text = text
	preview.custom_minimum_size = size
	preview.size = size
	preview.position = -at
	preview.add_theme_font_size_override("font_size",get_theme_font_size("font_size"))
	preload("res://tile_style.gd").apply(preview,get_theme_color("font_color"))
	root.add_child(preview)
	set_drag_preview(root)
	modulate.a = 0.35
	return {"tile":tile_index}
func _notification(what: int):
	if what == NOTIFICATION_DRAG_END:
		modulate.a = 1.0
func _can_drop_data(_position: Vector2,data: Variant) -> bool:
	return not arena.busy and not arena.game.finished and data is Dictionary and data.has("tile")
func _drop_data(_position: Vector2,data: Variant):
	arena.reorder_tile(data.tile,tile_index)
