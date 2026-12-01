extends Control
var game = preload("res://engine.gd").new()
var rack: GridContainer
var status: Label
var selected := -1
var busy := false
var group_selection: Array = []
var pending_groups: Array = []
var opening_label: Label
var target_picker: OptionButton
var meld_picker: OptionButton
func _ready():
	var bg = ColorRect.new()
	bg.color = Color("#174c39")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var panel = VBoxContainer.new()
	panel.position = Vector2(40,30)
	panel.size = Vector2(1200,660)
	panel.add_theme_constant_override("separation",18)
	add_child(panel)
	var title = Label.new()
	title.text = "101 ARENA  •  15 LABS"
	title.add_theme_font_size_override("font_size",36)
	panel.add_child(title)
	status = Label.new()
	status.add_theme_font_size_override("font_size",24)
	panel.add_child(status)
	var actions = HBoxContainer.new()
	panel.add_child(actions)
	for item in ["Yeni oyun","Taş çek","Yerden al","Seçili taşı at","Diz"]:
		var b = Button.new()
		b.text = item
		b.custom_minimum_size = Vector2(190,65)
		b.pressed.connect(action.bind(item))
		actions.add_child(b)
	var opening_actions = HBoxContainer.new()
	panel.add_child(opening_actions)
	for item in ["Per ekle","101 aç","Çift aç","Temizle","Çılgın mod","Taş çal","Taş işle"]:
		var b = Button.new()
		b.text = item
		b.custom_minimum_size = Vector2(140,48)
		b.pressed.connect(opening_action.bind(item))
		opening_actions.add_child(b)
	var choices = HBoxContainer.new()
	panel.add_child(choices)
	target_picker = OptionButton.new()
	for p in range(1,4):
		target_picker.add_item("Rakip %d" % p,p)
	choices.add_child(target_picker)
	meld_picker = OptionButton.new()
	choices.add_child(meld_picker)
	opening_label = Label.new()
	panel.add_child(opening_label)
	rack = GridContainer.new()
	rack.columns = 11
	panel.add_child(rack)
	game.start()
	refresh()
func refresh():
	for child in rack.get_children():
		rack.remove_child(child)
		child.queue_free()
	for i in range(game.hands[0].size()):
		var t = game.hands[0][i]
		var b = Button.new()
		b.text = "★" if t.fake else str(t.number)
		b.custom_minimum_size = Vector2(100,95)
		var style = StyleBoxFlat.new()
		style.bg_color = Color("#f5e8cc")
		style.border_color = Color("#b69b71")
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		style.shadow_color = Color("#00000066")
		style.shadow_size = 4
		b.add_theme_stylebox_override("normal",style)
		var active = style.duplicate()
		active.bg_color = Color("#e8bd63")
		b.add_theme_stylebox_override("pressed",active)
		b.add_theme_font_size_override("font_size",32)
		var colors = [Color("#ad2525"),Color("#184f99"),Color("#a76b00"),Color("#222222")]
		b.add_theme_color_override("font_color",Color.GOLD if t.fake else colors[t.color])
		b.toggle_mode = true
		b.button_pressed = i in group_selection or i == selected
		for group in pending_groups:
			if i in group:
				b.button_pressed = true
		b.pressed.connect(select_tile.bind(i))
		rack.add_child(b)
	meld_picker.clear()
	for owner in range(4):
		for g in range(game.table_groups[owner].size()):
			var names: Array[String] = []
			for t in game.table_groups[owner][g]:
				names.append(str(t.number))
			meld_picker.add_item("%d: %s" % [owner+1,"-".join(names)],owner*100+g)
	if game.finished:
		status.text = "El bitti | Kazanan: %d | Puanlar: %s" % [game.winner+1,str(game.scores)]
		return
	status.text = "Kalan: %d | Gösterge: %d | Sıra: %s | Önceki taş: %s" % [game.stock.size(),game.indicator.number,"Siz" if game.turn == 0 else "Rakip",str(game.discards[3].back().number) if not game.discards[3].is_empty() else "-"]
func select_tile(i):
	selected = i
	if i in group_selection:
		group_selection.erase(i)
	else:
		group_selection.append(i)
	refresh()
func action(item):
	if busy:
		return
	group_selection.clear()
	pending_groups.clear()
	opening_label.text = ""
	match item:
		"Yeni oyun":
			game.start()
		"Taş çek":
			game.draw_tile(0)
		"Yerden al":
			game.draw_tile(0,true)
		"Diz":
			game.hands[0].sort_custom(func(a,b): return a.color*20+a.number < b.color*20+b.number)
		"Seçili taşı at":
			if game.discard(0,selected):
				busy = true
				selected = -1
				refresh()
				for p in range(1,4):
					await get_tree().create_timer(0.35).timeout
					if not game.draw_tile(p):
						break
					game.bot_open(p)
					game.discard(p,game.bot_discard(p))
				busy = false
	selected = -1
	refresh()

func opening_action(item):
	if busy or game.turn != 0:
		return
	match item:
		"Çılgın mod":
			game.crazy_mode = not game.crazy_mode
			game.start()
			pending_groups.clear()
			group_selection.clear()
			selected = -1
			opening_label.text = "Çılgın Arena" if game.crazy_mode else "Klasik Arena"
		"Taş çal":
			if game.steal_tile(0,target_picker.get_selected_id(),selected):
				pending_groups.clear()
				group_selection.clear()
				selected = -1
				opening_label.text = "Rakiple taş değiştirildi."
			else:
				opening_label.text = "Çılgın modda, taş çektikten sonra bir taş seçin. Her elde bir hak."
		"Taş işle":
			var id = meld_picker.get_selected_id()
			if id >= 0 and game.add_to_meld(0,int(id/100),id%100,selected):
				selected = -1
				pending_groups.clear()
				group_selection.clear()
				opening_label.text = "Taş işlendi."
			else:
				opening_label.text = "Geçerli bir per ve taş seçin."
		"Per ekle":
			if group_selection.size() < 2:
				opening_label.text = "En az iki taş seçin."
				return
			for group in pending_groups:
				for index in group_selection:
					if index in group:
						opening_label.text = "Bir taş iki grupta kullanılamaz."
						return
			pending_groups.append(group_selection.duplicate())
			group_selection.clear()
			opening_label.text = "%d grup hazır." % pending_groups.size()
		"101 aç", "Çift aç":
			if game.open_hand(0,pending_groups,item == "Çift aç"):
				opening_label.text = "El açıldı!"
				pending_groups.clear()
				group_selection.clear()
				selected = -1
			else:
				opening_label.text = "Geçersiz gruplar veya yetersiz açılış puanı."
		"Temizle":
			pending_groups.clear()
			group_selection.clear()
			selected = -1
			opening_label.text = ""
	refresh()
