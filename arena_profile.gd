extends RefCounted
const PATH = "user://arena_profile.dat"
const PRICES = {"Bordo":0,"Gece":500,"Zümrüt":750,"Obsidyen":1500,"Kraliyet":2000,"Ejderha":3000}
var data: Dictionary = {"xp":0,"gold":0,"wins":0,"played":0,"streak":0,"best":0,"day":"","daily_played":0,"daily_wins":0,"claimed":[],"owned":["Bordo"],"theme":"Bordo","season":"","season_xp":0,"season_claimed":[],"sound":true,"vibration":true,"speed":1.0}
func load_data():
	if FileAccess.file_exists(PATH):
		var f = FileAccess.open(PATH,FileAccess.READ)
		if f:
			var saved = f.get_var(false)
			if saved is Dictionary:
				for key in data:
					if saved.has(key) and typeof(saved[key]) == typeof(data[key]):
						data[key] = saved[key]
	rollover()
func rollover():
	var day = Time.get_date_string_from_system()
	if data.day != day:
		data.day = day
		data.daily_played = 0
		data.daily_wins = 0
		data.claimed = []
	var season = day.substr(0,7)
	if data.season != season:
		data.season = season
		data.season_xp = 0
		data.season_claimed = []
func save():
	var f = FileAccess.open(PATH,FileAccess.WRITE)
	if f:
		f.store_var(data)
func record(won: bool):
	rollover()
	var xp = 100 if won else 25
	data.xp += xp
	data.season_xp += xp
	data.gold += 40 if won else 10
	data.played += 1
	data.daily_played += 1
	if won:
		data.wins += 1
		data.daily_wins += 1
		data.streak += 1
		data.best = maxi(data.best,data.streak)
	else:
		data.streak = 0
	save()
func claim(id: String) -> bool:
	rollover()
	if id in data.claimed:
		return false
	var reward = 0
	match id:
		"login": reward = 100
		"play": reward = 150 if data.daily_played >= 3 else 0
		"win": reward = 250 if data.daily_wins >= 2 else 0
	if reward == 0:
		return false
	data.gold += reward
	data.claimed.append(id)
	save()
	return true
func buy(theme: String) -> bool:
	if not PRICES.has(theme):
		return false
	if not theme in data.owned:
		if data.gold < PRICES[theme]:
			return false
		data.gold -= PRICES[theme]
		data.owned.append(theme)
	data.theme = theme
	save()
	return true
func claim_season(tier: int) -> bool:
	rollover()
	if tier < 1 or tier > 10 or tier in data.season_claimed or data.season_xp < tier*300:
		return false
	data.season_claimed.append(tier)
	data.gold += tier*100
	save()
	return true
func level() -> int:
	return 1+int(data.xp/500)
