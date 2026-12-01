extends Node2D
var extra := Vector2.ZERO
func _ready():
	queue_redraw()
func _draw():
	var base = Rect2(174,150,932+extra.x,380+extra.y)
	for i in range(18):
		var inset = float(i)
		var style = StyleBoxFlat.new()
		style.bg_color = Color("#35170e").lerp(Color("#a66b2c"),float(i)/18.0)
		style.set_corner_radius_all(34-i)
		draw_style_box(style,base.grow(-inset))
	var felt = StyleBoxFlat.new()
	felt.bg_color = Color("#151415")
	felt.border_color = Color("#e2b45e")
	felt.set_border_width_all(2)
	felt.set_corner_radius_all(20)
	draw_style_box(felt,base.grow(-18))
	var rng = RandomNumberGenerator.new()
	rng.seed = 101
	for i in range(6500):
		var p = Vector2(rng.randf_range(205,1075+extra.x),rng.randf_range(180,500+extra.y))
		draw_circle(p,0.65,Color(0.8,0.7,0.6,0.045))
