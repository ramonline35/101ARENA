extends Node2D
var extra := Vector2.ZERO
func _ready():
	queue_redraw()
func _draw():
	for i in range(18):
		var inset = float(i)
		var style = StyleBoxFlat.new()
		style.bg_color = Color("#57351e").lerp(Color("#bc8952"),float(i)/18.0)
		style.set_corner_radius_all(40-i)
		draw_style_box(style,Rect2(18+inset,64+inset,1244+extra.x-inset*2,465+extra.y-inset*2))
	var felt = StyleBoxFlat.new()
	felt.bg_color = Color("#174d39")
	felt.set_corner_radius_all(25)
	draw_style_box(felt,Rect2(40,86,1200+extra.x,421+extra.y))
	var rng = RandomNumberGenerator.new()
	rng.seed = 101
	for i in range(6500):
		var p = Vector2(rng.randf_range(55,1225+extra.x),rng.randf_range(100,493+extra.y))
		draw_circle(p,0.65,Color(0.8,0.9,0.7,0.035))
	for i in range(5):
		draw_arc(Vector2(640,290)+extra*0.5,110+i,0,TAU,80,Color(0.8,0.7,0.4,0.025),1.0,true)
