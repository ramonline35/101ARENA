extends Control
var profile = preload("res://arena_profile.gd").new()
var special_mode := "Klasik Arena"
var mode_picker: OptionButton
var history: Array = []
var history_panel: PanelContainer
var game = preload("res://engine.gd").new()
var rack: GridContainer
var layout_rects: Dictionary = {}
var layout_art: Node2D
var layout_background: Panel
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
var transition_layer: ColorRect
var transitioning := false
var sound: AudioStreamPlayer
var rival_cards: Array[Label] = []
var stock_button: Button
var turn_hint: Label
var discard_cards: Array[Label] = []
var indicator_card: Button
var result_panel: PanelContainer
var pile_signatures: Array = [[],[],[],[]]
var stock_tap_time := -1000
var previous_tap_time := -1000
var drawing_stock := false
var rival_icons: Array[Label] = []
var rival_panels: Array[Panel] = []
var difficulty_picker: OptionButton
var rounds_picker: OptionButton
var time_picker: OptionButton
var progressive_picker: CheckButton
var match_rounds := 1
var round_no := 1
var totals: Array = [0,0,0,0]
var turn_seconds := 30
var remaining := 30.0
var clock_bar: ProgressBar
var resume_button: Button
var last_turn := -1
var last_drawn := false
var stats: Dictionary = {"played":0,"won":0}
var recorded := false
var previous_button: Button
var meld_surface: HFlowContainer
var discard_zone: Button
var live_score: Label
var steal_button: Button
var rack_snapshot: Array = []
var rack_slots: Array = []
const SLOT_COUNT = 30
var meld_snapshot: Array = []
const Rules = preload("res://rules.gd")
func panel_at(rect: Rect2, color: Color, edge: Color) -> Panel:
	var p = Panel.new()
	p.position = rect.position
	p.size = rect.size
	var style = StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = edge
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.shadow_size = 5
	p.add_theme_stylebox_override("panel",style)
	add_child(p)
	return p

func label_at(rect: Rect2, value: String, font_size: int) -> Label:
	var l = Label.new()
	l.position = rect.position
	l.size = rect.size
	l.text = value
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",font_size)
	add_child(l)
	return l

func button_at(rect: Rect2, value: String, callback: Callable) -> Button:
	var b = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.text = value
	for state in ["normal","hover","pressed","disabled"]:
		var skin = StyleBoxFlat.new()
		skin.bg_color = Color("#351719") if state == "hover" or state == "pressed" else Color("#160e0e")
		skin.border_color = Color("#d6a54d") if state != "disabled" else Color("#65503a")
		skin.set_border_width_all(2)
		skin.set_corner_radius_all(10)
		b.add_theme_stylebox_override(state,skin)
	b.pressed.connect(callback)
	add_child(b)
	return b

func _ready():
	layout_background = panel_at(Rect2(0,0,1280,720),Color("#210b10"),Color("#210b10"))
	var art = preload("res://table_art.gd").new()
	add_child(art)
	layout_art = art

	label_at(Rect2(20,4,240,28),"101 ARENA",27)
	label_at(Rect2(20,31,240,23),"15 LABS GAMES  ☪",15)
	status = label_at(Rect2(265,8,790,46),"",20)
	button_at(Rect2(1080,10,175,42),"Yeni oyun",action.bind("Yeni oyun"))
	for rect in [Rect2(1118,240,150,88),Rect2(550,58,180,78),Rect2(12,240,150,88)]:
		rival_panels.append(panel_at(rect,Color("#240d10"),Color("#d6a54d")))
		rival_cards.append(label_at(Rect2(rect.position + Vector2(0,28),rect.size-Vector2(0,28)),"",18))
		rival_icons.append(label_at(Rect2(rect.position,Vector2(rect.size.x,30)),"●  ▰ ▰ ▰",22))
	table_view = label_at(Rect2(235,165,810,32),"",19)
	var scroll = ScrollContainer.new()
	scroll.position = Vector2(220,210)
	scroll.size = Vector2(840,78)
	add_child(scroll)
	meld_surface = HFlowContainer.new()
	meld_surface.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(meld_surface)
	table_view.text = "Henüz açılan per yok"
	table_view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stock_button = button_at(Rect2(615,290,155,90),"",stock_tapped)
	stock_button.set_script(preload("res://stock_drag.gd"))
	stock_button.set("arena",self)
	stock_button.text = ""
	previous_button = button_at(Rect2(625,330,145,90),"Yerden al",action.bind("Yerden al"))
	previous_button.hide()
	discard_zone = button_at(Rect2(1105,540,150,65),"Taş at",action.bind("Seçili taşı at"))
	discard_zone.set_script(preload("res://discard_drop.gd"))
	discard_zone.set("arena",self)
	opening_label = label_at(Rect2(215,443,850,25),"",16)
	turn_hint = label_at(Rect2(230,300,820,30),"",20)
	turn_hint.hide()
	for rect in [Rect2(1110,465,80,70),Rect2(1110,150,70,65),Rect2(95,150,70,65),Rect2(95,465,70,65)]:
		var card = label_at(rect,"",18)
		discard_cards.append(card)
	indicator_card = button_at(Rect2(545,296,58,78),"",func(): pass)
	indicator_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var score_badge = panel_at(Rect2(200,430,225,30),Color("#38201a"),Color("#d6a54d"))
	score_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var score_skin = score_badge.get_theme_stylebox("panel") as StyleBoxFlat
	score_skin.shadow_size = 5
	score_skin.shadow_offset = Vector2(0,3)
	score_skin.border_width_top = 2
	score_skin.border_width_bottom = 4
	score_skin.set_corner_radius_all(8)
	live_score = label_at(Rect2(200,430,225,30),"",15)
	live_score.add_theme_color_override("font_color",Color("#ffe2a0"))
	live_score.add_theme_color_override("font_shadow_color",Color("#100509"))
	live_score.add_theme_constant_override("shadow_offset_y",2)
	target_picker = OptionButton.new()
	target_picker.position = Vector2(180,425)
	target_picker.size = Vector2(145,38)
	for p in range(1,4):
		target_picker.add_item("Rakip %d" % p,p)
	add_child(target_picker)
	meld_picker = OptionButton.new()
	meld_picker.position = Vector2(900,470)
	meld_picker.size = Vector2(200,38)
	add_child(meld_picker)
	var x = 190
	for item in ["Per ekle","101 aç","Çift aç","Temizle","Taş çal","Taş işle"]:
		var control = button_at(Rect2(x,470,108,38),item,opening_action.bind(item))
		if item == "Taş çal":
			steal_button = control
		x += 116
	var wooden_rack = TextureRect.new()
	wooden_rack.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wooden_rack.texture = preload("res://rack_wood.svg")
	wooden_rack.position = Vector2(210,540)
	wooden_rack.size = Vector2(860,170)
	var wood_material = ShaderMaterial.new()
	wood_material.shader = preload("res://wood_real.gdshader")
	wooden_rack.material = wood_material
	wooden_rack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wooden_rack)
	rack = GridContainer.new()
	rack.position = Vector2(236,550)
	rack.columns = 15
	rack.add_theme_constant_override("h_separation",2)
	rack.add_theme_constant_override("v_separation",4)
	add_child(rack)
	button_at(Rect2(85,545,110,45),"Seri diz",action.bind("Seri diz"))
	button_at(Rect2(85,598,110,45),"Çift diz",action.bind("Çift diz"))
	button_at(Rect2(85,651,110,45),"Renk diz",action.bind("Diz"))
	button_at(Rect2(1105,650,150,40),"Oyun koçu",coach_hint)
	sound = AudioStreamPlayer.new()
	add_child(sound)
	sound.stream = make_click()
	clock_bar = ProgressBar.new()
	clock_bar.position = Vector2(480,485)
	clock_bar.size = Vector2(300,12)
	clock_bar.show_percentage = false
	clock_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clock_bar)
	load_stats()
	profile.load_data()
	apply_profile_settings()
	for child in get_children():
		if child is Control:
			layout_rects[child] = Rect2(child.position,child.size)
	get_viewport().size_changed.connect(adapt_layout)
	adapt_layout()
	game.start()
	rack_slots.clear()
	show_menu()
	refresh()
	play_intro()
func refresh():
	if last_turn != game.turn or last_drawn != game.drawn:
		remaining = float(turn_seconds)
		last_turn = game.turn
		last_drawn = game.drawn
	if not is_instance_valid(menu) and not game.finished and game.turn == 0 and not busy and not drawing_stock:
		save_match()
	steal_button.visible = game.crazy_mode
	target_picker.visible = game.crazy_mode
	stock_button.disabled = busy or drawing_stock or game.finished or game.drawn or game.turn != 0
	previous_button.disabled = stock_button.disabled or game.discards[3].is_empty()
	discard_zone.disabled = busy or game.finished or not game.drawn or game.turn != 0
	if rack_snapshot != game.hands[0] or rack.get_child_count() == 0:
		sync_slots()
		rack_snapshot = game.hands[0].duplicate(true)
		rebuild_rack()
	else:
		refresh_selection()
	update_live_score()
	for p in range(1,4):
		rival_cards[p-1].text = "%s%s\n%d taş%s" % ["▶ " if game.turn == p else "",["Efe","Deniz","Mert"][p-1],game.hands[p].size()," • Açtı" if game.opened[p] else ""]
	render_stock()
	var palette = [Color("#ad2525"),Color("#184f99"),Color("#a76b00"),Color("#222222")]
	indicator_card.text = str(game.indicator.number)
	preload("res://tile_style.gd").apply(indicator_card,palette[game.indicator.color])
	indicator_card.add_theme_font_size_override("font_size",28)
	discard_zone.text = "↓\nTaş at" if selected < 0 else "↓\nSeçili taşı at"
	turn_hint.text = "El tamamlandı" if game.finished else ("Rakip oynuyor…" if busy or game.turn != 0 else ("Sıra sizde: Bir taş seçip atın." if game.drawn else "Sıra sizde: Ortadan veya soldan taş çekin."))
	turn_hint.modulate = Color("#f5d38b") if game.turn == 0 else Color.WHITE
	for p in range(4):
		render_discard(p)
	for p in range(1,4):
		rival_icons[p-1].modulate = Color("#f5d38b") if game.turn == p else Color("#b7c8b9")
		var skin = rival_panels[p-1].get_theme_stylebox("panel") as StyleBoxFlat
		skin.border_color = Color("#ffe09a") if game.turn == p else Color("#805b36")
		skin.shadow_color = Color("#d6a54d88") if game.turn == p else Color("#00000066")
		skin.shadow_size = 12 if game.turn == p else 4
	previous_button.text = "Yerden al\n%s" % (str(game.discards[3].back().number) if not game.discards[3].is_empty() else "—")
	if meld_snapshot != game.table_groups:
		meld_snapshot = game.table_groups.duplicate(true)
		rebuild_melds()
	if game.finished:
		call_deferred("show_results")
		status.text = "Taşlar tükendi | Puanlar: %s" % str(game.scores) if game.winner < 0 else "El bitti | Kazanan: %d | Puanlar: %s" % [game.winner+1,str(game.scores)]
		return
	status.text = "El %d/%d  •  Açılış: %d  •  Sıra: %s" % [round_no,match_rounds,game.opening_limit,"Siz" if game.turn == 0 else "Rakip"]
func select_tile(i):
	if busy:
		return
	play_tile_sound(0)
	selected = i
	if i in group_selection:
		group_selection.erase(i)
		selected = -1
	else:
		group_selection.append(i)
	refresh_selection()
	update_live_score()
	discard_zone.text = "↓\nSeçili taşı at" if selected >= 0 else "↓\nTaş at"
func action(item):
	if busy or transitioning or drawing_stock:
		return
	group_selection.clear()
	pending_groups.clear()
	opening_label.text = ""
	match item:
		"Yeni oyun":
			await fade_screen(true)
			game.start()
			round_no = 1
			totals = [0,0,0,0]
			recorded = false
			rack_slots.clear()
			selected = -1
			refresh()
			await fade_screen(false)
		"Taş çek":
			if not game.draw_tile(0):
				opening_label.text = ""
		"Yerden al":
			if not game.draw_tile(0,true):
				opening_label.text = "Alınabilecek taş yok veya zaten taş çektiniz."
		"Seri diz", "Çift diz":
			arrange_slots(item == "Çift diz")
		"Diz":
			game.hands[0].sort_custom(func(a,b): return a.color*20+a.number < b.color*20+b.number)
			rack_slots.clear()
		"Seçili taşı at":
			if game.discard(0,selected):
				record_move(0,"Taş attı")
				busy = true
				selected = -1
				refresh()
				for p in range(1,4):
					await get_tree().create_timer(randf_range(1.5,2.5)/float(profile.data.speed)).timeout
					if game.finished:
						break
					if not game.bot_draw(p):
						game.finish_round(-1)
						break
					refresh()
					await get_tree().create_timer(0.55).timeout
					game.bot_open(p)
					game.bot_process_melds(p)
					refresh()
					await get_tree().create_timer(0.65).timeout
					game.discard(p,game.bot_discard(p))
					record_move(p,"Taş attı")
					play_tile_sound(2)
					refresh()
					if game.finished:
						break
				busy = false
				if not game.finished and game.stock.is_empty():
					game.finish_round(-1)
			else:
				opening_label.text = ""
	selected = -1
	refresh()

func opening_action(item):
	if busy or drawing_stock or game.turn != 0:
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
			var chosen: Array = []
			for index in group_selection:
				chosen.append(game.hands[0][index])
			if not valid_group(chosen):
				opening_label.text = "Bu taşlar geçerli seri veya çift değil."
				return
			pending_groups.append(group_selection.duplicate())
			selected = -1
			group_selection.clear()
			opening_label.text = "%d grup hazır." % pending_groups.size()
		"101 aç", "Çift aç":
			var opening = pending_groups.duplicate()
			if opening.is_empty():
				for group in visible_groups():
					if (group.size() == 2) == (item == "Çift aç"):
						opening.append(group)
			if game.open_hand(0,opening,item == "Çift aç"):
				opening_label.text = "El açıldı!"
				play_tile_sound(3)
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

func make_click(kind: int = 0) -> AudioStreamWAV:
	var audio = AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = 22050
	var bytes = PackedByteArray()
	bytes.resize(2200)
	for i in range(1100):
		var sample = int((sin(i*(0.41+kind*0.13))*0.6+sin(i*(1.73-kind*0.18))*0.4)*12000*exp(-i/170.0))
		bytes.encode_s16(i*2,sample)
	audio.data = bytes
	return audio

func reorder_tile(from: int, to: int):
	if to >= 0 and to < game.hands[0].size():
		var slot = rack_slots.find(to)
		if slot >= 0:
			move_to_slot(from,slot)

func move_to_slot(from: int, to: int):
	if busy or game.finished or from < 0 or from >= game.hands[0].size() or to < 0 or to >= SLOT_COUNT:
		return
	var source = rack_slots.find(from)
	if source < 0 or source == to:
		return
	rack_slots[source] = rack_slots[to]
	rack_slots[to] = from
	sound.play()
	call_deferred("rebuild_rack")
	update_live_score()

func sync_slots():
	var old = rack_slots.duplicate()
	var used: Array = []
	rack_slots.resize(SLOT_COUNT)
	rack_slots.fill(-1)
	for slot in range(mini(old.size(),SLOT_COUNT)):
		var index = old[slot]
		if index < 0 or index >= rack_snapshot.size():
			continue
		for i in range(game.hands[0].size()):
			if i not in used and game.hands[0][i] == rack_snapshot[index]:
				rack_slots[slot] = i
				used.append(i)
				break
	for i in range(game.hands[0].size()):
		if i not in used:
			var free = rack_slots.find(-1)
			if free >= 0:
				rack_slots[free] = i

func arrange_slots(pairs: bool):
	var groups = preload("res://rack_sort.gd").groups(game.hands[0],game.joker,pairs)
	var ordered: Array = []
	for group in groups:
		ordered.append_array(group)
	game.hands[0] = ordered
	rack_slots.resize(SLOT_COUNT)
	rack_slots.fill(-1)
	var pos := 0
	var index := 0
	for group in groups:
		if pos < 15 and pos + group.size() > 15 and group.size() <= 15 and 30-15 >= ordered.size()-index:
			pos = 15
		for tile in group:
			if pos >= SLOT_COUNT:
				break
			rack_slots[pos] = index
			pos += 1
			index += 1
		if SLOT_COUNT-pos > ordered.size()-index:
			pos += 1
	rack_snapshot = ordered.duplicate(true)
	rebuild_rack()

func show_menu():
	menu = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#321018")
	menu.add_theme_stylebox_override("panel",style)
	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center = CenterContainer.new()
	menu.add_child(center)
	var stack = VBoxContainer.new()
	stack.add_theme_constant_override("separation",8)
	var menu_scroll = ScrollContainer.new()
	menu_scroll.custom_minimum_size = Vector2(420, minf(650,get_viewport_rect().size.y-30))
	center.add_child(menu_scroll)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_scroll.add_child(stack)
	var heading = Label.new()
	heading.text = "101 ARENA"
	heading.add_theme_color_override("font_color",Color("#f4d49a"))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",56)
	heading.add_theme_color_override("font_shadow_color",Color("#100509"))
	heading.add_theme_constant_override("shadow_offset_y",4)
	stack.add_child(heading)
	var brand = Label.new()
	brand.text = "15 LABS GAMES"
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand.add_theme_font_size_override("font_size",26)
	stack.add_child(brand)
	difficulty_picker = OptionButton.new()
	for level in ["Kolay","Normal","Zor","Profesyonel"]:
		difficulty_picker.add_item(level)
	difficulty_picker.select(game.difficulty)
	difficulty_picker.custom_minimum_size = Vector2(360,48)
	stack.add_child(difficulty_picker)
	rounds_picker = OptionButton.new()
	for n in [1,3,5,7]:
		rounds_picker.add_item("%d el" % n,n)
	stack.add_child(rounds_picker)
	time_picker = OptionButton.new()
	for n in [15,30,60,0]:
		time_picker.add_item("%d saniye" % n if n > 0 else "Süresiz",n)
	time_picker.select(1)
	stack.add_child(time_picker)
	progressive_picker = CheckButton.new()
	progressive_picker.text = "Katlamalı oyun"
	stack.add_child(progressive_picker)
	var statistics = Label.new()
	statistics.text = "Oynanan el: %d  •  Galibiyet: %d" % [stats.played,stats.won]
	stack.add_child(statistics)
	var profile_button = Button.new()
	profile_button.text = "Profil • Mağaza • Görevler • Arena Pass"
	profile_button.pressed.connect(show_profile)
	stack.add_child(profile_button)
	var extras = Button.new()
	extras.text = "Kariyer • Eğitim • Hamle geçmişi"
	extras.pressed.connect(show_extras)
	stack.add_child(extras)
	if FileAccess.file_exists("user://arena_match.dat"):
		resume_button = Button.new()
		resume_button.text = "Oyuna devam et"
		resume_button.pressed.connect(resume_match)
		stack.add_child(resume_button)
	mode_picker = OptionButton.new()
	for mode in ["Klasik Arena","Çılgın Arena","Turbo Arena","Ustalar Masası","Antrenman"]:
		mode_picker.add_item(mode)
	stack.add_child(mode_picker)
	for mode in ["Oyunu başlat"]:
		var button = Button.new()
		button.text = mode
		button.custom_minimum_size = Vector2(360,44)
		button.pressed.connect(func(): start_mode(mode_picker.get_item_text(mode_picker.selected)))
		stack.add_child(button)

func start_mode(mode):
	history.clear()
	if transitioning:
		return
	await fade_screen(true)
	match_rounds = rounds_picker.get_selected_id()
	turn_seconds = time_picker.get_selected_id()
	game.progressive = progressive_picker.button_pressed
	round_no = 1
	totals = [0,0,0,0]
	recorded = false
	remaining = float(turn_seconds)
	game.difficulty = difficulty_picker.selected
	special_mode = mode
	if mode == "Turbo Arena":
		turn_seconds = 10
	elif mode == "Ustalar Masası":
		game.difficulty = 3
	elif mode == "Antrenman":
		turn_seconds = 0
		game.difficulty = 0
	game.crazy_mode = mode == "Çılgın Arena"
	game.start()
	menu.queue_free()
	menu = null
	rack_slots.clear()
	refresh()
	await fade_screen(false)

func process_meld(owner: int, group: int):
	if busy:
		return
	if game.add_to_meld(0,owner,group,selected):
		selected = -1
		group_selection.clear()
		pending_groups.clear()
		sound.play()
		opening_label.text = "Taş işlendi."
		call_deferred("refresh")

func drop_discard(index: int):
	if busy:
		return
	selected = index
	action("Seçili taşı at")

func valid_group(tiles: Array) -> bool:
	if tiles.size() == 2:
		return Rules.pair_valid(tiles[0],tiles[1],game.joker)
	return Rules.meld_score(tiles,game.joker) >= 0

func update_live_score():
	var total := 0
	var pairs := 0
	var groups: Array = pending_groups.duplicate()
	if groups.is_empty() and group_selection.is_empty():
		groups = visible_groups()
	if not group_selection.is_empty():
		var overlaps := false
		for group in pending_groups:
			for index in group_selection:
				if index in group:
					overlaps = true
		if not overlaps:
			groups.append(group_selection)
	for group in groups:
		var tiles: Array = []
		for index in group:
			if index >= 0 and index < game.hands[0].size():
				tiles.append(game.hands[0][index])
		if tiles.size() == 2:
			if Rules.pair_valid(tiles[0],tiles[1],game.joker):
				pairs += 1
		else:
			total += maxi(0,Rules.meld_score(tiles,game.joker))
	live_score.text = "El açıldı" if game.opened[0] else "Seri: %d/101  •  Çift: %d/5" % [total,pairs]

func rebuild_rack():
	for child in rack.get_children():
		rack.remove_child(child)
		child.queue_free()
	for slot in range(SLOT_COUNT):
		var i = rack_slots[slot]
		if i < 0:
			var empty = preload("res://rack_slot.gd").new()
			empty.custom_minimum_size = Vector2(52,74)
			empty.arena = self
			empty.slot_index = slot
			rack.add_child(empty)
			continue
		var t = game.hands[0][i]
		var b = Button.new()
		b.text = "★" if t.fake else str(t.number)
		b.custom_minimum_size = Vector2(52,74)
		b.add_theme_font_size_override("font_size",29)
		var colors = [Color("#ad2525"),Color("#184f99"),Color("#a76b00"),Color("#222222")]
		preload("res://tile_style.gd").apply(b,Color.GOLD if t.fake else colors[t.color])
		if not t.fake and t.color == game.joker.color and t.number == game.joker.number:
			b.add_theme_color_override("font_shadow_color",Color("#d6a54d"))
			b.add_theme_constant_override("shadow_offset_y",2)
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

func rebuild_melds():
	var delay := 0.0
	for child in meld_surface.get_children():
		meld_surface.remove_child(child)
		child.queue_free()
	var lines: Array[String] = []
	meld_picker.clear()
	for owner in range(4):
		for g in range(game.table_groups[owner].size()):
			var names: Array[String] = []
			for t in game.table_groups[owner][g]:
				names.append(str(t.number))
			meld_picker.add_item("%d: %s" % [owner+1,"-".join(names)],owner*100+g)
			lines.append("["+" ".join(names)+"]")
			var group_box = HBoxContainer.new()
			group_box.add_theme_constant_override("separation",2)
			meld_surface.add_child(group_box)
			for t in game.table_groups[owner][g]:
				var tile = Button.new()
				tile.text = "★" if t.fake else str(t.number)
				tile.custom_minimum_size = Vector2(30,42)
				var face = StyleBoxFlat.new()
				face.bg_color = Color("#f4e7cd")
				face.set_corner_radius_all(4)
				tile.add_theme_stylebox_override("normal",face)
				tile.add_theme_stylebox_override("hover",face)
				var palette = [Color("#ad2525"),Color("#184f99"),Color("#a76b00"),Color("#222222")]
				tile.add_theme_color_override("font_color",Color("#a76b00") if t.fake else palette[t.color])
				preload("res://tile_style.gd").apply(tile,Color("#a76b00") if t.fake else palette[t.color])
				tile.pressed.connect(process_meld.bind(owner,g))
				group_box.add_child(tile)
				tile.modulate.a = 0.0
				var reveal = create_tween()
				reveal.tween_interval(delay)
				reveal.tween_property(tile,"modulate:a",1.0,0.12)
				delay += 0.09
	table_view.text = "Açılan perler" if not lines.is_empty() else "Henüz açılan per yok"

func refresh_selection():
	for i in range(rack.get_child_count()):
		var b = rack.get_child(i)
		if not b is Button:
			continue
		var index = rack_slots[i]
		var active = index in group_selection or index == selected
		for group in pending_groups:
			if index in group:
				active = true
		b.set_pressed_no_signal(active)

func visible_groups() -> Array:
	var groups: Array = []
	var current: Array = []
	for slot in range(rack_slots.size()):
		if slot == 15 or rack_slots[slot] < 0:
			append_valid_run(groups,current)
			current = []
		if rack_slots[slot] >= 0 and rack_slots[slot] < game.hands[0].size():
			current.append(rack_slots[slot])
	append_valid_run(groups,current)
	return groups

func append_valid_run(groups: Array,run: Array):
	var tiles: Array = []
	for index in run:
		tiles.append(game.hands[0][index])
	if valid_group(tiles):
		groups.append(run.duplicate())

func ensure_transition():
	if is_instance_valid(transition_layer):
		return
	var layer = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	transition_layer = ColorRect.new()
	transition_layer.color = Color.BLACK
	transition_layer.modulate.a = 0.0
	transition_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(transition_layer)
	transition_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func fade_screen(dark: bool):
	ensure_transition()
	transitioning = true
	transition_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween = create_tween()
	tween.tween_property(transition_layer,"modulate:a",1.0 if dark else 0.0,0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	if not dark:
		transition_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		transitioning = false

func play_intro():
	ensure_transition()
	transition_layer.color = Color("#321018")
	transitioning = true
	transition_layer.modulate.a = 1.0
	transition_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var center = CenterContainer.new()
	transition_layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var brand = VBoxContainer.new()
	brand.alignment = BoxContainer.ALIGNMENT_CENTER
	brand.add_theme_constant_override("separation",20)
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(brand)
	var mark = TextureRect.new()
	mark.texture = preload("res://crescent_star.svg")
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(300,200)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_child(mark)
	var wordmark = Label.new()
	wordmark.text = "15 LABS GAMES"
	wordmark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wordmark.add_theme_font_size_override("font_size",48)
	brand.add_child(wordmark)
	brand.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(brand,"modulate:a",1.0,0.45)
	tween.tween_interval(1.3)
	tween.tween_property(brand,"modulate:a",0.0,0.35)
	await tween.finished
	center.queue_free()
	await fade_screen(false)
	transition_layer.color = Color.BLACK

func adapt_layout():
	var extent = get_viewport_rect().size
	var extra = extent - Vector2(1280,720)
	for child in layout_rects:
		if not is_instance_valid(child):
			continue
		var original: Rect2 = layout_rects[child]
		if child == layout_background:
			child.position = Vector2.ZERO
			child.size = extent
		elif child == rack:
			child.position = original.position + Vector2(extra.x * 0.5,extra.y)
		elif child is TextureRect:
			child.position = original.position + Vector2(extra.x * 0.5,extra.y)
			child.size = original.size
		else:
			var center = original.get_center()
			var horizontal = clampf((center.x-100.0)/1080.0,0.0,1.0)
			var vertical = clampf((center.y-30.0)/660.0,0.0,1.0)
			child.position = original.position + Vector2(extra.x*horizontal,extra.y*vertical)
	if is_instance_valid(layout_art):
		layout_art.set("extra",extra)
		layout_art.queue_redraw()

func can_draw_stock() -> bool:
	return not busy and not drawing_stock and not game.finished and not game.drawn and game.turn == 0 and not game.stock.is_empty()

func stock_tapped():
	if not can_draw_stock():
		return
	var now = Time.get_ticks_msec()
	if now - stock_tap_time <= 450:
		stock_tap_time = -1000
		draw_stock_to_slot()
	else:
		stock_tap_time = now
		turn_hint.text = ""

func draw_stock_to_slot(slot: int = -1, previous: bool = false):
	if not (can_draw_previous() if previous else can_draw_stock()):
		return
	drawing_stock = true
	stock_button.disabled = true
	if not game.draw_tile(0,previous):
		drawing_stock = false
		refresh()
		return
	var target = slot if slot >= 0 and slot < SLOT_COUNT and rack_slots[slot] < 0 else rack_slots.find(-1)
	record_move(0,"Soldan aldı" if previous else "Desteden çekti")
	var tile = game.hands[0].back()
	var flying = Button.new()
	flying.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flying.text = "★" if tile.fake else str(tile.number)
	flying.size = Vector2(52,74)
	var palette = [Color("#ad2525"),Color("#184f99"),Color("#a76b00"),Color("#222222")]
	preload("res://tile_style.gd").apply(flying,Color.GOLD if tile.fake else palette[tile.color])
	add_child(flying)
	flying.position = discard_cards[3].position if previous else stock_button.position
	var destination = rack.position + Vector2(maxi(target,0)%15*54,int(maxi(target,0)/15)*78)
	var tween = create_tween()
	tween.tween_property(flying,"position",destination,0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tween.finished
	flying.queue_free()
	sync_slots()
	if target >= 0:
		var index = game.hands[0].size()-1
		var source = rack_slots.find(index)
		if source >= 0:
			rack_slots[source] = rack_slots[target]
			rack_slots[target] = index
	rack_snapshot = game.hands[0].duplicate(true)
	rebuild_rack()
	drawing_stock = false
	play_tile_sound(1)
	refresh()

func render_stock():
	for child in stock_button.get_children():
		stock_button.remove_child(child)
		child.queue_free()
	stock_button.text = ""
	for i in range(mini(game.stock.size(),8)):
		var back = Panel.new()
		var skin = StyleBoxFlat.new()
		skin.bg_color = Color("#b78a53")
		skin.border_color = Color("#f1d49a")
		skin.set_border_width_all(2)
		skin.set_corner_radius_all(4)
		back.add_theme_stylebox_override("panel",skin)
		back.position = Vector2(25+(i%4)*25,8+int(i/4)*17)
		back.size = Vector2(23,32)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stock_button.add_child(back)
	var count = Label.new()
	count.text = str(game.stock.size())
	count.position = Vector2(0,61)
	count.size = Vector2(155,24)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stock_button.add_child(count)

func render_discard(p: int):
	var pile = game.discards[p]
	var card = discard_cards[p]
	if p != 3 and pile_signatures[p] == pile and card.get_child_count() > 0:
		return
	pile_signatures[p] = pile.duplicate(true)
	for child in card.get_children():
		card.remove_child(child)
		child.queue_free()
	card.text = ""
	card.modulate = Color.WHITE
	var palette = [Color("#ad2525"),Color("#184f99"),Color("#a76b00"),Color("#222222")]
	if pile.is_empty():
		card.text = "□"
		return
	var start = maxi(0,pile.size()-5)
	for i in range(start,pile.size()):
		var t = pile[i]
		var face = Button.new()
		face.text = "★" if t.fake else str(t.number)
		face.size = Vector2(36,49)
		face.position = Vector2((i-start)*5,(i-start)*3)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preload("res://tile_style.gd").apply(face,Color.GOLD if t.fake else palette[t.color])
		card.add_child(face)
		if p == 3 and i == pile.size()-1:
			face.mouse_filter = Control.MOUSE_FILTER_STOP
			face.set_script(preload("res://stock_drag.gd"))
			face.set("arena",self)
			face.set("from_discard",true)
			face.pressed.connect(discard_tapped)
		if i == pile.size()-1:
			face.modulate.a = 0.0
			var tween = create_tween()
			var landing = face.position
			face.position += Vector2(0,-14)
			tween.set_parallel(true)
			tween.tween_property(face,"modulate:a",1.0,0.25)
			tween.tween_property(face,"position",landing,0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func show_results():
	if not game.finished or is_instance_valid(result_panel):
		return
	if not recorded:
		recorded = true
		for p in range(4):
			totals[p] += game.scores[p]
		if special_mode != "Antrenman":
			profile.record(game.winner == 0)
		stats.played += 1
		stats.won += int(game.winner == 0)
		var f = FileAccess.open("user://arena_stats.dat",FileAccess.WRITE)
		if f:
			f.store_var(stats)
		if FileAccess.file_exists("user://arena_match.dat"):
			DirAccess.remove_absolute("user://arena_match.dat")
	result_panel = PanelContainer.new()
	var skin = StyleBoxFlat.new()
	skin.bg_color = Color("#210b10")
	skin.border_color = Color("#d6a54d")
	skin.set_border_width_all(3)
	result_panel.add_theme_stylebox_override("panel",skin)
	add_child(result_panel)
	result_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center = CenterContainer.new()
	result_panel.add_child(center)
	var stack = VBoxContainer.new()
	stack.custom_minimum_size = Vector2(420,0)
	stack.add_theme_constant_override("separation",12)
	center.add_child(stack)
	var heading = Label.new()
	heading.text = "EL SONU • PUAN TABLOSU"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",32)
	stack.add_child(heading)
	var names = ["Siz","Efe","Deniz","Mert"]
	var winner = Label.new()
	winner.text = "Taşlar tükendi" if game.winner < 0 else "Kazanan: "+names[game.winner]
	stack.add_child(winner)
	for p in range(4):
		var line = Label.new()
		line.text = "%s     %d puan  |  Toplam: %d" % [names[p],game.scores[p],totals[p]]
		line.add_theme_font_size_override("font_size",24)
		stack.add_child(line)
	for title in ["Sonraki el" if round_no < match_rounds else "Yeni oyun","Ana menü","Çıkış"]:
		var btn = Button.new()
		btn.text = title
		btn.custom_minimum_size = Vector2(420,48)
		btn.pressed.connect(result_action.bind(title))
		stack.add_child(btn)
	result_panel.modulate.a = 0.0
	create_tween().tween_property(result_panel,"modulate:a",1.0,0.35)

func result_action(title: String):
	if title == "Çıkış":
		get_tree().quit()
		return
	result_panel.queue_free()
	result_panel = null
	if title == "Sonraki el":
		round_no += 1
	else:
		round_no = 1
		totals = [0,0,0,0]
	recorded = false
	game.start()
	rack_slots.clear()
	selected = -1
	group_selection.clear()
	pending_groups.clear()
	refresh()
	if title == "Ana menü":
		show_menu()

func can_draw_previous() -> bool:
	return not busy and not drawing_stock and not game.finished and not game.drawn and game.turn == 0 and not game.discards[3].is_empty()

func discard_tapped():
	if not can_draw_previous():
		return
	var now = Time.get_ticks_msec()
	if now - previous_tap_time <= 450:
		previous_tap_time = -1000
		draw_stock_to_slot(-1,true)
	else:
		previous_tap_time = now
		turn_hint.text = ""

func play_tile_sound(kind: int):
	sound.stream = make_click(kind)
	sound.play()

func _process(delta: float):
	if not is_instance_valid(clock_bar):
		return
	clock_bar.visible = turn_seconds > 0 and not is_instance_valid(menu) and not game.finished and game.turn == 0 and not busy and not transitioning
	if not clock_bar.visible or drawing_stock:
		return
	remaining = maxf(0.0,remaining-delta)
	clock_bar.max_value = turn_seconds
	clock_bar.value = remaining
	if remaining <= 0:
		remaining = float(turn_seconds)
		if not game.drawn:
			if can_draw_stock():
				draw_stock_to_slot()
			elif can_draw_previous():
				draw_stock_to_slot(-1,true)
			else:
				game.finish_round(-1)
				refresh()
		else:
			selected = game.bot_discard(0)
			action("Seçili taşı at")

func load_stats():
	if FileAccess.file_exists("user://arena_stats.dat"):
		var f = FileAccess.open("user://arena_stats.dat",FileAccess.READ)
		if f:
			var data = f.get_var()
			if data is Dictionary:
				stats = data

func save_match():
	var data := {}
	for key in ["stock","hands","discards","indicator","joker","turn","drawn","finished","crazy_mode","caught","penalties","stolen","winner","scores","opened","table_groups","difficulty","progressive","opening_limit"]:
		data[key] = game.get(key)
	var f = FileAccess.open("user://arena_match.dat",FileAccess.WRITE)
	if f:
		f.store_var({"game":data,"slots":rack_slots,"round":round_no,"rounds":match_rounds,"totals":totals,"seconds":turn_seconds,"mode":special_mode})

func resume_match():
	var f = FileAccess.open("user://arena_match.dat",FileAccess.READ)
	if not f:
		return
	var data = f.get_var()
	if not data is Dictionary or not data.has("game"):
		return
	for key in data.game:
		game.set(key,data.game[key])
	round_no = data.round
	match_rounds = data.rounds
	totals = data.totals
	turn_seconds = data.seconds
	special_mode = data.get("mode","Klasik Arena")
	remaining = float(turn_seconds)
	recorded = false
	rack_slots = data.slots
	rack_snapshot = game.hands[0].duplicate(true)
	menu.queue_free()
	menu = null
	rebuild_rack()
	refresh()

func apply_profile_settings():
	var skin = layout_background.get_theme_stylebox("panel") as StyleBoxFlat
	var colors = {"Bordo":"#210b10","Gece":"#101927","Zümrüt":"#10291f","Obsidyen":"#111111","Kraliyet":"#19234d","Ejderha":"#481414"}
	skin.bg_color = Color(colors.get(profile.data.theme,"#210b10"))

func show_profile():
	profile.rollover()
	var overlay = PanelContainer.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll = ScrollContainer.new()
	overlay.add_child(scroll)
	var stack = VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(stack)
	var heading = Label.new()
	heading.text = "ARENA PROFİLİ • Seviye %d • XP %d • Altın %d" % [profile.level(),profile.data.xp,profile.data.gold]
	stack.add_child(heading)
	var record = Label.new()
	record.text = "El: %d | Zafer: %d | En iyi seri: %d | Başarımlar: %s" % [profile.data.played,profile.data.wins,profile.data.best,("İlk Zafer " if profile.data.wins > 0 else "")+("Durdurulamaz" if profile.data.best >= 5 else "")]
	stack.add_child(record)
	var entries = [["Günlük giriş: 100 altın","login"],["3 el oyna: 150 altın","play"],["2 el kazan: 250 altın","win"]]
	for entry in entries:
		var b = Button.new()
		b.text = entry[0]
		b.pressed.connect(profile_action.bind(overlay,"claim",entry[1]))
		stack.add_child(b)
	for theme in profile.PRICES:
		var b = Button.new()
		b.text = "%s tema • %s" % [theme,"Kullan" if theme in profile.data.owned else str(profile.PRICES[theme])+" altın"]
		b.pressed.connect(profile_action.bind(overlay,"buy",theme))
		stack.add_child(b)
	var season = Label.new()
	season.text = "Arena Pass • %s • %d sezon XP" % [profile.data.season,profile.data.season_xp]
	stack.add_child(season)
	for tier in range(1,11):
		var b = Button.new()
		b.text = "Kademe %d • %d XP • %d altın" % [tier,tier*300,tier*100]
		b.pressed.connect(profile_action.bind(overlay,"season",tier))
		stack.add_child(b)
	for key in ["sound","vibration"]:
		var b = CheckButton.new()
		b.text = "Ses" if key == "sound" else "Titreşim"
		b.button_pressed = profile.data[key]
		b.toggled.connect(func(value): profile.data[key] = value; profile.save())
		stack.add_child(b)
	var speed = OptionButton.new()
	for value in [0.75,1.0,1.5]:
		speed.add_item(str(value)+"x oyun hızı")
	speed.select([0.75,1.0,1.5].find(profile.data.speed))
	speed.item_selected.connect(func(index): profile.data.speed = [0.75,1.0,1.5][index]; profile.save())
	stack.add_child(speed)
	var close = Button.new()
	close.text = "Geri"
	close.pressed.connect(overlay.queue_free)
	stack.add_child(close)

func profile_action(overlay: Control, action_name: String, value: Variant):
	match action_name:
		"claim": profile.claim(value)
		"buy": profile.buy(value)
		"season": profile.claim_season(value)
	apply_profile_settings()
	overlay.queue_free()
	show_profile()

func record_move(player: int, description: String):
	history.append({"player":player,"action":description,"stock":game.stock.size()})
	if history.size() > 500:
		history.pop_front()
	var f = FileAccess.open("user://arena_history.dat",FileAccess.WRITE)
	if f:
		f.store_var(history)

func show_extras():
	var overlay = PanelContainer.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll = ScrollContainer.new()
	overlay.add_child(scroll)
	var stack = VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(stack)
	var title = Label.new()
	title.text = "ARENA KARİYERİ"
	stack.add_child(title)
	var names = ["Mahalle Kahvesi","Şehir Şampiyonası","Türkiye Şampiyonası","Arena Dünya Kupası"]
	var thresholds = [0,5,20,50]
	for i in range(4):
		var b = Button.new()
		b.text = names[i]+" • "+str(thresholds[i])+" zafer"
		b.disabled = profile.data.wins < thresholds[i]
		b.pressed.connect(func():
			difficulty_picker.select(i)
			overlay.queue_free()
			start_mode("Klasik Arena"))
		stack.add_child(b)
	var tutorial = Label.new()
	tutorial.text = "Eğitim: Aynı renkte ardışık en az üç taş veya farklı renklerde aynı sayı ile per kur. Seri açılışında gerekli puana ulaş; çift açılışında beş çift gerekir."
	tutorial.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(tutorial)
	var log = history
	if log.is_empty() and FileAccess.file_exists("user://arena_history.dat"):
		var f = FileAccess.open("user://arena_history.dat",FileAccess.READ)
		if f:
			var saved = f.get_var(false)
			if saved is Array:
				log = saved
	for entry in log:
		var line = Label.new()
		line.text = "%s • %s • Deste: %d" % [["Siz","Efe","Deniz","Mert"][entry.player],entry.action,entry.stock]
		stack.add_child(line)
	var close = Button.new()
	close.text = "Geri"
	close.pressed.connect(overlay.queue_free)
	stack.add_child(close)

func coach_hint():
	if busy or game.turn != 0 or not game.drawn or game.finished:
		return
	var index = game.bot_discard(0)
	if index >= 0:
		selected = index
		group_selection.clear()
		refresh_selection()
		opening_label.text = "Koç: İşaretli taş daha az bağlantıya sahip."
