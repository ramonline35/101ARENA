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
var opponents: Label
var table_view: Label
var menu: PanelContainer
var sound: AudioStreamPlayer
func _ready():
	var bg = ColorRect.new()
	bg.color = Color("#174c39")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var panel = VBoxContainer.new()
	panel.position = Vector2(40,18)
	panel.size = Vector2(1200,660)
	panel.add_theme_constant_override("separation",8)
	add_child(panel)
	var title = Label.new()
	title.text = "101 ARENA  •  15 LABS"
	title.add_theme_font_size_override("font_size",36)
	panel.add_child(title)
	status = Label.new()
	status.add_theme_font_size_override("font_size",24)
	panel.add_child(status)
	opponents = Label.new()
	opponents.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	opponents.add_theme_font_size_override("font_size",24)
	panel.add_child(opponents)
	table_view = Label.new()
	table_view.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	table_view.custom_minimum_size.y = 70
	panel.add_child(table_view)
	var actions = HBoxContainer.new()
	panel.add_child(actions)
	for item in ["Yeni oyun","Taş çek","Yerden al","Seçili taşı at","Diz"]:
		var b = Button.new()
		b.text = item
		b.custom_minimum_size = Vector2(190,42)
		b.pressed.connect(action.bind(item))
		actions.add_child(b)
	var opening_actions = HBoxContainer.new()
	panel.add_child(opening_actions)
	for item in ["Per ekle","101 aç","Çift aç","Temizle","Çılgın mod","Taş çal","Taş işle"]:
		var b = Button.new()
		b.text = item
		b.custom_minimum_size = Vector2(140,38)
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
	var wood = PanelContainer.new()
	var wood_style = StyleBoxFlat.new()
	wood_style.bg_color = Color("#754322")
	wood_style.border_color = Color("#b77b42")
	wood_style.set_border_width_all(8)
	wood_style.set_corner_radius_all(12)
	wood.add_theme_stylebox_override("panel",wood_style)
	panel.add_child(wood)
	wood.add_child(rack)
	sound = AudioStreamPlayer.new()
	add_child(sound)
	sound.stream = make_click()
	game.start()
	refresh()
	show_menu()
func refresh():
	for child in rack.get_children():
		rack.remove_child(child)
		child.queue_free()
	for i in range(game.hands[0].size()):
		var t = game.hands[0][i]
		var b = Button.new()
		b.text = "★" if t.fake else str(t.number)
		b.custom_minimum_size = Vector2(96,66)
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
		b.add_theme_stylebox_override("hover",style)
		b.add_theme_stylebox_override("hover_pressed",active)
		b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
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
		b.set_script(preload("res://tile_drag.gd"))
		b.set("arena",self)
		b.set("tile_index",i)
	opponents.text = "● Mert  %d taş     ● Deniz  %d taş     ● Efe  %d taş" % [game.hands[1].size(),game.hands[2].size(),game.hands[3].size()]
	var lines: Array[String] = []
	meld_picker.clear()
	for owner in range(4):
		for g in range(game.table_groups[owner].size()):
			var names: Array[String] = []
			for t in game.table_groups[owner][g]:
				names.append(str(t.number))
			meld_picker.add_item("%d: %s" % [owner+1,"-".join(names)],owner*100+g)
			lines.append("["+" ".join(names)+"]")
	table_view.text = "Açılan perler: " + ("  ".join(lines) if not lines.is_empty() else "Henüz açılmadı")
	if game.finished:
		status.text = "Taşlar tükendi | Puanlar: %s" % str(game.scores) if game.winner < 0 else "El bitti | Kazanan: %d | Puanlar: %s" % [game.winner+1,str(game.scores)]
		return
	status.text = "Kalan: %d | Gösterge: %d | Sıra: %s | Önceki taş: %s" % [game.stock.size(),game.indicator.number,"Siz" if game.turn == 0 else "Rakip",str(game.discards[3].back().number) if not game.discards[3].is_empty() else "-"]
func select_tile(i):
	if busy:
		return
	sound.play()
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
						game.finish_round(-1)
						break
					game.bot_open(p)
					game.discard(p,game.bot_discard(p))
					sound.play()
					refresh()
					if game.finished:
						break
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
				opening_label.text = "Yakalandın! +50 ceza." if game.caught else "Rakiple taş değiştirildi."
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

func make_click() -> AudioStreamWAV:
	var audio = AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = 22050
	var bytes = PackedByteArray()
	bytes.resize(2200)
	for i in range(1100):
		var sample = int((sin(i*0.41)*0.6+sin(i*1.73)*0.4)*12000*exp(-i/170.0))
		bytes.encode_s16(i*2,sample)
	audio.data = bytes
	return audio

func reorder_tile(from: int, to: int):
	if busy or from == to or from < 0 or to < 0 or from >= game.hands[0].size() or to >= game.hands[0].size():
		return
	var tile = game.hands[0].pop_at(from)
	game.hands[0].insert(to,tile)
	group_selection.clear()
	pending_groups.clear()
	selected = -1
	sound.play()
	call_deferred("refresh")

func show_menu():
	menu = PanelContainer.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#102e25")
	menu.add_theme_stylebox_override("panel",style)
	add_child(menu)
	var center = CenterContainer.new()
	menu.add_child(center)
	var stack = VBoxContainer.new()
	stack.add_theme_constant_override("separation",20)
	center.add_child(stack)
	var heading = Label.new()
	heading.text = "101 ARENA"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",64)
	stack.add_child(heading)
	for mode in ["Klasik Arena","Çılgın Arena"]:
		var button = Button.new()
		button.text = mode
		button.custom_minimum_size = Vector2(360,72)
		button.pressed.connect(start_mode.bind(mode))
		stack.add_child(button)

func start_mode(mode):
	game.crazy_mode = mode == "Çılgın Arena"
	game.start()
	menu.queue_free()
	refresh()
