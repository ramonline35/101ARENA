extends RefCounted
static func apply(button: Button, ink: Color):
	var normal = StyleBoxTexture.new()
	normal.texture = preload("res://tile_face.svg")
	normal.content_margin_bottom = 8
	var active = normal.duplicate()
	active.modulate_color = Color("#e6bb69")
	button.add_theme_stylebox_override("normal",normal)
	button.add_theme_stylebox_override("hover",normal)
	button.add_theme_stylebox_override("pressed",active)
	button.add_theme_stylebox_override("hover_pressed",active)
	button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		button.add_theme_color_override(state,ink)
