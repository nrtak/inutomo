extends Node

signal stage_reached(stage: String)
signal care_performed(kind: String)
signal changed
signal notice(message: String)

const SAVE_PATH = "user://puppy_island.json"
const NEEDS = ["Hunger", "Happiness", "Energy", "Cleanliness"]
const DECAY = [0.008, 0.005, 0.006, 0.0065]
const OFFLINE_DECAY_FACTOR = 0.15
const EVOLUTION_POINTS = 40
const EVOLUTION_SECONDS = 3600.0
const STAGE_POINTS = [0, 8, 20, 40]
const STAGE_SECONDS = [0.0, 600.0, 1800.0, 3600.0]
const STAGE_NAMES = ["Tiny puppy", "Young puppy", "Growing puppy", "Adult"]
var needs: Dictionary = {"Hunger": 80.0, "Happiness": 80.0, "Energy": 90.0, "Cleanliness": 85.0}
var puppy_name = "Mochi"
var name_chosen = false
var haptics_enabled = true
var reduce_motion = false
var sound_enabled = true
var visit_reminder_enabled = false
var effects_volume = 0.7
var ambience_volume = 0.45
var active_outing: Dictionary = {}
var saved_outings: Dictionary = {}
var nap_actor: WeakRef
var home_greeted = false
var first_home_visit_today = false
var welcome_away_seconds = 0.0
var pending_home_reaction = ""
var pending_stage = ""
var coins = 50
var items: Dictionary = {"Treat": 0, "Toy": 0, "Brush": 0, "TrainingTreat": 0, "Shampoo": 0, "Bed": 0}
var PRICES = Goods.prices()
var life = IslandLife.fresh()
var health = PuppyHealth.fresh()
var walking = PuppySteps.fresh()
var last_food = ""
var breed = GrowthRoutes.PLAYER_BREED
var points = 0
var fetches = 0
var walks = 0
var intro_seen = false
var first_day: Dictionary = {"Care": false, "Nora": false, "Outing": false}
var resting = false
var age_seconds = 0.0
var play_days: Array = []
var active_seconds = 0.0
var last_stage = "Tiny puppy"
var last_growth_visit = ""
var collection: Array = []
var journal: Array = []
var cooldowns: Dictionary = {}
var save_clock = 0.0
var save_error = ""
var unreadable_progress = false
var storage_path = SAVE_PATH
var paused_at = 0.0

func _ready() -> void:
	DisplayServer.window_set_title(ProjectSettings.get_setting("application/config/name"))
	load_game()
	begin_growth_visit()
	record_play_day()

func _process(delta: float) -> void:
	if paused_at > 0:
		return
	advance(delta)
	save_clock += delta
	if save_clock >= 15.0:
		save_clock = 0.0
		save_game(true)

func advance(seconds: float, active: bool = true) -> void:
	PuppyHealth.advance(self, seconds, active, resting)
	age_seconds += seconds
	if active:
		active_seconds += seconds
	for i in NEEDS.size():
		var key: String = NEEDS[i]
		needs[key] = clampf(float(needs[key]) - seconds * DECAY[i] * (1.0 if active else OFFLINE_DECAY_FACTOR), 0, 100)
	if resting:
		var comfortable = items.get("Bed", 0) > 0 or items.get("CloudBed", 0) > 0 or items.get("CoolingMat", 0) > 0 or items.get("Blanket", 0) > 0
		needs.Energy = minf(100.0, float(needs.Energy) + seconds * (0.85 if comfortable else 0.65))
		if needs.Energy >= 100.0:
			resting = false
	elif active and nap_actor != null and is_instance_valid(nap_actor.get_ref()) and nap_actor.get_ref().napping:
		needs.Energy = minf(100.0, float(needs.Energy) + seconds * 0.12)
	for key in cooldowns.keys():
		cooldowns[key] = maxf(0, cooldowns[key] - seconds)
	changed.emit()

func action(kind: String, announce_success: bool = true) -> void:
	if kind == "Play" and PuppyHealth.unwell(self):
		say("Mochi needs gentle care while recovering. Visit Vet Clinic or Rest at Home.")
		return
	if kind == "Rest":
		resting = not resting
		if resting: IslandLife.record(self,"Rest")
		say("A cozy nap under the island breeze." if resting else "Mochi is ready to explore!")
	else:
		if cooldowns.get(kind, 0.0) > 0:
			say("Give Mochi a moment before another " + IslandLife.action_label(kind).to_lower() + ".")
			return
		var target = {"Feed": "Hunger", "Play": "Happiness", "Care": "Cleanliness"}.get(kind, "")
		if target == "":
			return
		if float(needs[target]) >= 99.0:
			if kind == "Feed":
				say("Mochi is full. Try Play or Brush for a little bonding time.")
			elif kind == "Play" and not can_explore():
				say("A little rest first. Mochi needs at least 15 energy.")
			else:
				resting = false
				cooldowns[kind] = 6.0
				first_day.Care = true
				IslandLife.record(self, kind)
				care_performed.emit(kind)
				if announce_success: say("A little Play, just for fun!" if kind == "Play" else "A gentle brush, just for the cuddles!")
				changed.emit()
				save_game()
			return
		if kind == "Play" and not can_explore():
			say("A little rest first. Mochi needs at least 15 energy.")
			return
		resting = false
		var bonus = 0.0
		if kind == "Feed" and items.get("Treat",0) > 0 and needs.Hunger < 78.0:
			items.Treat -= 1
			bonus = 8.0
		elif kind == "Play" and (items.get("Toy", 0) > 0 or items.get(life.toy, 0) > 0):
			bonus = 4.0
		elif kind == "Care" and items.get("Brush",0) > 0:
			bonus = 4.0
		needs[target] = minf(100, needs[target] + 22.0 + bonus)
		if kind == "Care": GrowthRoutes.record(self,"Grooming")
		if kind == "Play":
			needs.Energy = maxf(0, needs.Energy - 6.0)
			PuppyHealth.exertion(self)
		cooldowns[kind] = 6.0
		grow({"Care":"Brushed Mochi’s coat until it was soft and fluffy.", "Feed":"Shared a meal with Mochi at home.", "Play":"Played together at home with Mochi."}[kind])
		first_day.Care = true
		IslandLife.record(self, kind)
		if kind != "Feed" and announce_success:
			say("Happy paws, happy heart!" if kind=="Play" else "All clean and fluffy!")
	care_performed.emit(kind)
	changed.emit()
	save_game()

func personalize(text: String) -> String:
	return text.replace("Mochi", puppy_name)

func meet_nora() -> void:
	if not first_day.get("Nora", false):
		first_day.Nora = true
		remember("Met Nora at the Puppy Club.")
		changed.emit()
		save_game()

func pet_puppy() -> bool:
	if paused_at > 0 or not is_processing() or cooldowns.get("Pet", 0) > 0:
		return false
	cooldowns.Pet = 12.0
	needs.Happiness = minf(100, needs.Happiness + 2)
	care_performed.emit("Pet")
	IslandLife.record(self, "Pet")
	if PuppyHealth.unwell(self):
		say("Mochi accepts a gentle pat. A quiet moment while recovering.")
	elif is_puppy_napping():
		say("A sleepy little nuzzle. Let Mochi keep dreaming.")
	elif IslandLife.personality(self) == "Playful":
		say("Mochi gives a happy little wiggle!")
	else:
		say("Mochi leans into your hand. A little moment together.")
	changed.emit()
	save_game()
	return true

func island_moment(place: String) -> String:
	if place not in ["Park", "Beach", "Puppy Club"]:
		return "Choose a little island activity."
	if not can_explore():
		return personalize("A little rest first. Mochi needs at least 15 energy.")
	if cooldowns.get("IslandMoment", 0) > 0:
		return "Take a little breather before another activity."
	cooldowns.IslandMoment = 30.0
	needs.Happiness = minf(100, needs.Happiness + 3)
	needs.Energy = maxf(0, needs.Energy - 1)
	var text: String = {"Park": "Mochi tries a little sit beside Ben. Well done, little paws!", "Beach": "Mochi sniffs the salty breeze and watches a shell sparkle.", "Puppy Club": "Mochi greets the club with a shy little tail wag."}[place]
	remember(text)
	care_performed.emit("Pet" if place == "Puppy Club" else ("Sniff" if place == "Beach" else "Sit"))
	changed.emit()
	save_game()
	return personalize(text)

func say(text: String) -> void:
	notice.emit(personalize(text))

func choose_name(text: String) -> void:
	var clean = ""
	for character in text.strip_edges():
		if character.unicode_at(0) >= 32 and character.unicode_at(0) != 127:
			clean += character
	puppy_name = clean.left(16) if not clean.is_empty() else "Mochi"
	name_chosen = true

func can_explore() -> bool:
	return needs.Energy >= 15.0 and not resting and not PuppyHealth.unwell(self)

func finish_activity(kind: String, score: int = 0) -> void:
	first_day.Outing = true
	IslandLife.record(self, kind)
	if kind == "Fetch":
		fetches += 1
		needs.Happiness = minf(100, needs.Happiness + 12 + score * 2)
	else:
		walks += 1
		needs.Happiness = minf(100, needs.Happiness + 15)
	needs.Energy = maxf(0, needs.Energy - 10)
	needs.Cleanliness = maxf(0, needs.Cleanliness - 8)
	PuppyHealth.exertion(self)
	coins = mini(1000000, coins + 10 + (score if kind == "Fetch" else 0))
	grow("Finished " + kind + " together.")
	changed.emit()
	save_game()

func buy_item(kind: String) -> String:
	if not PRICES.has(kind):
		return "Choose an item from the shelves."
	var limit = Goods.ITEMS[kind].limit
	if items.get(kind, 0) >= limit:
		return "Your treat jar is full." if kind == "Treat" else "You already have this."
	if coins < PRICES[kind]:
		return "A few more coins first. Finish a Walk or Fetch to earn some."
	coins -= PRICES[kind]
	items[kind] = items.get(kind, 0) + 1
	if Goods.ITEMS[kind].category=="Toys":
		life.shop_toy=kind
	get_node("/root/Sound").feedback("purchase")
	remember("Picked up " + Goods.ITEMS[kind].name.to_lower() + (" at Leah's clinic." if Goods.ITEMS[kind].get("vet_only", false) else " at June's shop."))
	changed.emit()
	save_game()
	return Goods.ITEMS[kind].name + " added to your Bag. " + Goods.ITEMS[kind].description

func use_item(kind: String) -> String:
	if kind in ["Medicine", "Bandage"]:
		return PuppyHealth.treat(self, kind)
	if Goods.ITEMS.has(kind) and Goods.ITEMS[kind].has("need"):
		return use_extra_food(kind)
	if kind not in ["Treat", "TrainingTreat", "Shampoo"] or items.get(kind, 0) <= 0:
		return "That item is not available."
	if cooldowns.get("Goods", 0) > 0:
		return personalize("Give Mochi a moment before another item.")
	var need = {"Treat": "Hunger", "TrainingTreat": "Happiness", "Shampoo": "Cleanliness"}[kind]
	if needs[need] >= 99:
		return "Already feeling great. Your item stays in the Bag."
	items[kind] -= 1
	last_food = kind
	needs[need] = minf(100, needs[need] + {"Treat": 8, "TrainingTreat": 12, "Shampoo": 25}[kind])
	if kind == "Treat":
		needs.Happiness = minf(100, needs.Happiness + 4)
		IslandLife.record(self,"Feed")
	if kind == "Shampoo":
		resting = false
		GrowthRoutes.record(self,"Grooming")
		IslandLife.record(self,"Care")
	else:
		pending_home_reaction = "Treat"
	cooldowns.Goods = 12.0
	remember("Enjoyed " + Goods.ITEMS[kind].name.to_lower() + ".")
	care_performed.emit({"Treat": "Treat", "TrainingTreat": "Treat", "Shampoo": "Care"}[kind])
	changed.emit()
	save_game()
	return Goods.ITEMS[kind].name + " used. " + need_label(need) + " restored."

func use_extra_food(kind: String) -> String:
	var item: Dictionary = Goods.ITEMS[kind]
	if items.get(kind, 0) <= 0:
		return "Your Bag has none left."
	if cooldowns.get("Goods", 0) > 0:
		return "Give those paws a moment before another snack."
	if needs[item.need] >= 99:
		return "Already feeling great. Your item stays in the Bag."
	items[kind] -= 1
	last_food = kind
	needs[item.need] = minf(100, needs[item.need] + item.amount)
	if kind == "PicnicPack" or kind == IslandLife.favorite(self, "Food"):
		needs.Happiness = minf(100, needs.Happiness + 4)
	cooldowns.Goods = 12.0
	pending_home_reaction = "Treat"
	IslandLife.record(self, "Feed" if item.need == "Hunger" else "Pet")
	care_performed.emit("Treat")
	remember("Enjoyed " + item.name.to_lower() + ".")
	changed.emit()
	save_game()
	return "A favorite!" if kind == IslandLife.favorite(self, "Food") else "A tasty little moment together."

func begin_outing(kind: String) -> Dictionary:
	if kind not in ["Fetch", "Walk"]:
		return {}
	if active_outing.get("kind", "") != kind:
		if not active_outing.is_empty():
			saved_outings[active_outing.kind] = active_outing.duplicate()
		active_outing = saved_outings.get(kind, {"kind": kind, "checkpoint": 0, "score": 0}).duplicate()
		if kind=="Fetch" and not active_outing.has("variant"):
			active_outing.variant = fetches%3 if active_outing.checkpoint==0 else 0
		saved_outings[kind] = active_outing.duplicate()
		save_game()
	return active_outing.duplicate()

func has_outing(kind: String) -> bool:
	return active_outing.get("kind", "") == kind or saved_outings.has(kind)

func checkpoint_outing(checkpoint: int, score: int = 0) -> void:
	if active_outing.is_empty():
		return
	var candidate = {"kind": active_outing.kind, "checkpoint": checkpoint, "score": score}
	if not valid_outing(candidate) or checkpoint < int(active_outing.checkpoint) or score < int(active_outing.score):
		return
	active_outing.checkpoint = checkpoint
	active_outing.score = score
	saved_outings[active_outing.kind] = active_outing.duplicate()
	save_game()

func complete_outing(kind: String, score: int = 0) -> bool:
	if active_outing.get("kind", "") != kind or int(active_outing.get("checkpoint", 0)) < 3:
		return false
	var earned_score = int(active_outing.score) if kind == "Fetch" else 0
	saved_outings.erase(kind)
	active_outing = {}
	finish_activity(kind, earned_score)
	return true

func clinic_checkup() -> String:
	if PuppyHealth.unwell(self):
		return personalize(PuppyHealth.checkup(self))
	var first_water_stop=IslandMemories.unlock(self,"water_stop")
	if first_water_stop:
		changed.emit()
		save_game()
	var lowest = NEEDS[0]
	for key in NEEDS:
		if needs[key] < needs[lowest]:
			lowest = key
	var advice = {"Hunger": "A meal at Home would feel lovely.", "Happiness": "A little Play, Fetch or a Walk would brighten the day.", "Energy": "A cozy Rest at Home is a good next step.", "Cleanliness": "Try Brush at Home, or a gentle grooming here."}[lowest]
	return personalize("Let's check on Mochi! ") + ("All four needs look comfortable. Keep up the gentle care!" if needs[lowest] >= 75 else advice)+(" I’ll set out water for the pups at Nora’s picnic." if first_water_stop else "")

func need_label(key: String) -> String:
	return "Fullness" if key == "Hunger" else key

func clinic_groom() -> String:
	if needs.Cleanliness >= 99:
		return personalize("Mochi already feels clean and fluffy!")
	if coins < 12:
		return "Grooming costs 12 coins. Brush at Home is always free."
	coins -= 12
	needs.Cleanliness = minf(100, needs.Cleanliness + 25)
	GrowthRoutes.record(self,"Grooming")
	IslandLife.record(self,"Care")
	remember("A gentle grooming at Leah's clinic.")
	life.connections.recent_greetings.Leah = "Groom"
	care_performed.emit("Care")
	changed.emit()
	save_game()
	return "Fresh and fluffy! Cleanliness restored."

func is_puppy() -> bool:
	return last_stage != "Adult"

func stage_index() -> int:
	return STAGE_NAMES.find(last_stage)

func earned_stage_index() -> int:
	for index in [3, 2, 1]:
		if points >= STAGE_POINTS[index] and active_seconds >= STAGE_SECONDS[index]:
			return index
	return 0

func growth_stage() -> String:
	return STAGE_NAMES[stage_index()]

func growth_fraction() -> float:
	if not is_puppy():
		return 1.0
	return minf(clampf(float(points) / EVOLUTION_POINTS, 0, 1), clampf(active_seconds / EVOLUTION_SECONDS, 0, 1))

func next_growth_hint() -> String:
	if not is_puppy():
		return "Keep making little memories together."
	var next = stage_index() + 1
	var care_left = maxi(0, STAGE_POINTS[next] - points)
	var minutes_left = ceili(maxf(0, STAGE_SECONDS[next] - active_seconds) / 60.0)
	if care_left==0 and minutes_left==0:
		return "Nora will visit when you return on a new day."
	return "Next: %s. %d more care moments and %d more minutes together." % [STAGE_NAMES[next], care_left, minutes_left]

func remember(entry: String) -> void:
	var minutes = int(active_seconds / 60)
	journal.push_front("[%02d:%02d] %s" % [minutes / 60, minutes % 60, personalize(entry)])
	journal = journal.slice(0, 32)

func grow(entry: String) -> void:
	points += 1
	remember(entry)

func begin_growth_visit(date: String = "") -> void:
	if date.is_empty(): date=Time.get_date_string_from_system(false)
	if not LocalDate.valid(date) or date<=last_growth_visit: return
	if intro_seen and not last_growth_visit.is_empty():
		first_home_visit_today=true
		home_greeted=false
	last_growth_visit=date
	if intro_seen and is_puppy() and pending_stage.is_empty() and earned_stage_index()>stage_index():
		pending_stage=STAGE_NAMES[earned_stage_index()]
	if intro_seen or name_chosen:
		save_game(true)

func reveal_growth() -> void:
	if pending_stage.is_empty() or pending_stage==growth_stage(): return
	if STAGE_NAMES.find(pending_stage)<=stage_index(): return
	if pending_stage=="Adult":
		collection.append({"name": puppy_name, "breed": breed})
		IslandMemories.keep_page(self,"growth")
		remember("Mochi reached adulthood!")
	else:
		remember("Nora celebrated Mochi becoming a " + pending_stage.to_lower() + ".")
	last_stage=pending_stage
	save_game()
	stage_reached.emit(last_stage)
	changed.emit()

func save_game(automatic: bool = false) -> bool:
	if automatic and unreadable_progress:
		return false
	record_play_day()
	var data = {"version": 1, "health": health, "needs": needs, "name": puppy_name, "breed": breed,
		"walking": walking, "first_day": first_day, "play_days": play_days,
		"coins": coins, "items": items, "cooldowns": cooldowns, "active_outing": active_outing, "saved_outings": saved_outings, "life": life,
		"reduce_motion": reduce_motion, "effects_volume": effects_volume, "ambience_volume": ambience_volume,
		"name_chosen": name_chosen, "sound_enabled": sound_enabled, "haptics_enabled": haptics_enabled, "pending_stage": pending_stage,
		"visit_reminder_enabled": visit_reminder_enabled, "growth_stage":growth_stage(), "last_growth_visit":last_growth_visit,
		"active_seconds": active_seconds, "points": points, "fetches": fetches, "walks": walks, "intro_seen": intro_seen,
		"resting": resting, "age_seconds": age_seconds, "collection": collection,
		"journal": journal, "saved_at": Time.get_unix_time_from_system()}
	if not valid_save(data):
		save_error = "Could not save the current progress. Your previous save is preserved."
		return false
	var file = FileAccess.open(storage_path + ".tmp", FileAccess.WRITE)
	if file == null:
		save_error = "Could not save. Your progress is still in memory."
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var write_error = file.get_error()
	file.close()
	if write_error != OK:
		save_error = "Could not finish saving. Your progress is still in memory."
		return false
	var absolute = ProjectSettings.globalize_path(storage_path)
	if FileAccess.file_exists(storage_path) and valid_save(read_data(storage_path)):
		DirAccess.copy_absolute(absolute, absolute + ".bak")
	var result = DirAccess.rename_absolute(absolute + ".tmp", absolute)
	save_error = "" if result == OK else "Could not replace the save file."
	if result == OK:
		unreadable_progress = false
		var reminders = get_node_or_null("/root/Reminders")
		if is_instance_valid(reminders):
			reminders.sync_preference()
		var widgets = get_node_or_null("/root/Widgets")
		if is_instance_valid(widgets):
			widgets.sync_saved_game(float(data.saved_at))
	return result == OK

func read_data(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var parser = JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	return parser.data

func valid_save(data: Variant) -> bool:
	if not data is Dictionary or data.get("version") != 1:
		return false
	if not PuppyHealth.valid(data.get("health", {})):
		return false
	if not IslandLife.valid(data.get("life", {})):
		return false
	if not data.get("needs") is Dictionary:
		return false
	for key in NEEDS:
		var value = data.needs.get(key)
		if not (value is float or value is int) or not is_finite(float(value)):
			return false
	if data.get("breed") not in GrowthRoutes.BREEDS:
		return false
	for key in ["points", "fetches", "walks", "age_seconds", "saved_at"]:
		var value = data.get(key)
		if not (value is float or value is int) or not is_finite(float(value)) or value < 0:
			return false
	if not data.get("reduce_motion", false) is bool or not data.get("name_chosen", false) is bool or not data.get("sound_enabled", true) is bool or not data.get("haptics_enabled", true) is bool:
		return false
	if not data.get("visit_reminder_enabled",false) is bool:
		return false
	if not PuppySteps.valid(data.get("walking", {})):
		return false
	var saved_days = data.get("play_days", [])
	if not saved_days is Array or saved_days.size() > 36500:
		return false
	var previous_day = ""
	for day in saved_days:
		if not valid_play_date(day) or day <= previous_day:
			return false
		previous_day = day
	var goals = data.get("first_day", {})
	if not goals is Dictionary:
		return false
	for key in ["Care", "Nora", "Outing"]:
		if not goals.get(key, false) is bool:
			return false
	if data.get("pending_stage", "") not in ["", "Young puppy", "Growing puppy", "Adult"]:
		return false
	if data.has("growth_stage") and data.growth_stage not in STAGE_NAMES: return false
	if data.has("last_growth_visit") and data.last_growth_visit!="" and not valid_play_date(data.last_growth_visit): return false
	var saved_coins = data.get("coins", 50)
	if not (saved_coins is int or saved_coins is float) or not is_finite(float(saved_coins)) or saved_coins < 0 or saved_coins > 1000000 or float(saved_coins) != floorf(saved_coins):
		return false
	var saved_items = data.get("items", {"Treat": 0, "Toy": 0, "Brush": 0})
	if not saved_items is Dictionary:
		return false
	for kind in PRICES:
		var count = saved_items.get(kind, 0)
		if not (count is int or count is float) or not is_finite(float(count)) or count < 0 or count > Goods.ITEMS[kind].limit or float(count) != floorf(count):
			return false
	for key in ["effects_volume", "ambience_volume"]:
		var level = data.get(key, 0.7 if key == "effects_volume" else 0.45)
		if not (level is float or level is int) or not is_finite(float(level)) or level < 0 or level > 1:
			return false
	var saved_cooldowns = data.get("cooldowns", {})
	if not saved_cooldowns is Dictionary:
		return false
	for key in saved_cooldowns:
		var remaining = saved_cooldowns[key]
		if key not in ["Feed", "Play", "Care", "Goods", "Pet", "IslandMoment", "Training", "Playdate", "Beach", "Scent", "WelcomePicnic"] or not (remaining is float or remaining is int) or not is_finite(float(remaining)) or remaining < 0 or remaining > (30 if key in ["IslandMoment", "Training"] else 12):
			return false
	var outings = data.get("saved_outings", {})
	if not outings is Dictionary:
		return false
	for kind in outings:
		if kind not in ["Fetch", "Walk"] or not valid_outing(outings[kind]) or outings[kind].get("kind", "") != kind:
			return false
	if not valid_outing(data.get("active_outing", {})):
		return false
	var active_time = data.get("active_seconds", 0.0)
	if not (active_time is float or active_time is int) or not is_finite(float(active_time)) or active_time < 0:
		return false
	if not data.get("intro_seen") is bool or not data.get("resting") is bool:
		return false
	if not data.get("collection") is Array or not data.get("journal") is Array:
		return false
	for dog in data.collection:
		if not dog is Dictionary or not dog.get("name") is String or dog.get("breed") not in Art.BREED_FILES:
			return false
	for entry in data.journal:
		if not entry is String:
			return false
	return data.get("name") is String

func valid_outing(outing: Variant) -> bool:
	if not outing is Dictionary:
		return false
	if not outing.is_empty():
		if outing.get("kind") not in ["Fetch", "Walk"]:
			return false
		for key in ["checkpoint", "score"]:
			var number = outing.get(key)
			if not (number is float or number is int) or not is_finite(float(number)) or number < 0 or number > 3 or float(number) != floorf(number):
				return false
		if outing.score > outing.checkpoint or (outing.kind == "Walk" and outing.score != 0):
			return false
		if not IslandAdventure.integer(outing.get("variant",0),2) or (outing.kind=="Walk" and outing.get("variant",0)!=0):
			return false
	return true

func load_game() -> void:
	var data = read_data(storage_path)
	if not valid_save(data):
		data = read_data(storage_path + ".bak")
		if not valid_save(data):
			unreadable_progress = FileAccess.file_exists(storage_path) or FileAccess.file_exists(storage_path + ".bak")
			save_error = "Save could not be read. Starting a fresh island." if unreadable_progress else ""
			return
	unreadable_progress = false
	save_error = ""
	for key in NEEDS:
		needs[key] = clampf(float(data.needs[key]), 0, 100)
	walking = PuppySteps.normalized(data.get("walking", {}))
	play_days = data.get("play_days", []).duplicate()
	last_growth_visit=data.get("last_growth_visit",play_days.back() if not play_days.is_empty() else "")
	puppy_name = data.name.left(16)
	life = IslandLife.normalized(data.get("life", {}))
	record_play_day()
	health = PuppyHealth.normalized(data.get("health", {}))
	coins = int(data.get("coins", 50))
	items = {}
	for kind in PRICES:
		items[kind] = int(data.get("items", {}).get(kind, 0))
	for slot in ["accessory", "bed", "toy"]:
		if items.get(life[slot], 0) <= 0:
			life[slot] = ""
	cooldowns = data.get("cooldowns", {}).duplicate()
	active_outing = data.get("active_outing", {}).duplicate()
	saved_outings = data.get("saved_outings", {}).duplicate(true)
	if not active_outing.is_empty():
		saved_outings[active_outing.kind] = active_outing.duplicate()
	effects_volume = float(data.get("effects_volume", 0.7))
	ambience_volume = float(data.get("ambience_volume", 0.45))
	name_chosen = data.get("name_chosen", data.intro_seen)
	sound_enabled = data.get("sound_enabled", true)
	visit_reminder_enabled = data.get("visit_reminder_enabled",false)
	haptics_enabled = data.get("haptics_enabled", true)
	set_reduce_motion(data.get("reduce_motion", false), false)
	pending_stage = data.get("pending_stage", "")
	breed = GrowthRoutes.PLAYER_BREED
	points = mini(int(data.points), 100000)
	fetches = mini(int(data.fetches), 100000)
	walks = mini(int(data.walks), 100000)
	intro_seen = data.intro_seen
	var goals = data.get("first_day", {"Care": points > 0, "Nora": false, "Outing": walks + fetches > 0})
	for key in ["Care", "Nora", "Outing"]:
		first_day[key] = goals.get(key, false)
	resting = data.resting
	age_seconds = float(data.age_seconds)
	active_seconds = float(data.get("active_seconds", 0.0))
	# Older saves already displayed the stage earned under the immediate-growth rules.
	last_stage = data.get("growth_stage","Adult" if data.breed!="Puppy" else STAGE_NAMES[mini(2,earned_stage_index())])
	if not pending_stage.is_empty() and STAGE_NAMES.find(pending_stage)<stage_index():
		pending_stage=""
	collection = data.collection.slice(0, 32)
	journal = data.journal.slice(0, 32)
	IslandMemories.recover_pages(self)
	if not life.surprises.found_basket:
		for entry in journal:
			if "Helped June find the picnic basket with our dog's nose." in str(entry):
				life.surprises.found_basket=true
				break
	# Offline needs are gentle and capped at two hours; no death or punishment.
	var away = maxf(0,Time.get_unix_time_from_system()-float(data.saved_at))
	record_return(away)
	advance(clampf(away,0,7200),false)
	var reminders = get_node_or_null("/root/Reminders")
	if is_instance_valid(reminders):
		reminders.sync_preference()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and paused_at <= 0.0:
		paused_at = Time.get_unix_time_from_system()
		save_game(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED and paused_at > 0:
		var away = maxf(0,Time.get_unix_time_from_system()-paused_at)
		record_return(away)
		advance(clampf(away,0,7200),false)
		paused_at = 0.0
		begin_growth_visit()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game(true)

func record_return(seconds: float) -> void:
	# Presentation only: a clock change must never grant rewards or extra growth.
	if not is_finite(seconds) or seconds < 1800: return
	welcome_away_seconds = minf(seconds,86400)
	home_greeted = false

func record_play_day(date: String = "") -> void:
	if date.is_empty():
		date = Time.get_date_string_from_system(false)
	if not valid_play_date(date) or play_days.size() >= 36500:
		return
	if play_days.is_empty() or date > play_days.back():
		play_days.append(date)
	DailyCheckIn.record(self,date)

func days_played() -> int:
	record_play_day()
	return maxi(1, play_days.size())

static func valid_play_date(value: Variant) -> bool:
	return LocalDate.valid(value)

func activity_block_reason() -> String:
	if PuppyHealth.unwell(self):
		return "Visit Vet first"
	if resting:
		return "Wake at Home first"
	if needs.Energy < 15:
		return "Needs a nap"
	return ""

func set_reduce_motion(enabled: bool, persist: bool = true) -> void:
	reduce_motion = enabled
	var daylight = get_node_or_null("/root/Daylight")
	if is_instance_valid(daylight):
		daylight.set_reduced_motion(enabled)
	changed.emit()
	if persist:
		save_game()

func is_puppy_napping() -> bool:
	var actor = nap_actor.get_ref() if nap_actor != null else null
	return resting or (is_instance_valid(actor) and not actor.location_portrait and actor.napping)

func outing_result(before: Dictionary) -> String:
	return "%d coins earned.\nHappiness +%d.\nGrowth: +%d care moment." % [maxi(0,coins-int(before.coins)),maxi(0,roundi(needs.Happiness-float(before.happiness))),maxi(0,points-int(before.points))]

func growth_milestone() -> Dictionary:
	if not is_puppy():
		return {"name":"Adult", "progress":100.0, "hint":"All grown up! Keep sharing care, outings, and island memories."}
	var current = stage_index()
	var next = current+1
	var care_left = maxi(0,STAGE_POINTS[next]-points)
	var minutes_left = ceili(maxf(0,STAGE_SECONDS[next]-active_seconds)/60.0)
	var care_progress = clampf(float(points-STAGE_POINTS[current])/float(STAGE_POINTS[next]-STAGE_POINTS[current]),0,1)
	var time_progress = clampf((active_seconds-STAGE_SECONDS[current])/(STAGE_SECONDS[next]-STAGE_SECONDS[current]),0,1)
	var hint = ""
	if care_left > 0:
		hint = "%d more care moments. Feed, Play, and Brush all help." % care_left
	if minutes_left > 0:
		hint += ("\n" if not hint.is_empty() else "") + "%d more minutes together in the game. There is no rush." % minutes_left
	if hint.is_empty(): hint="Nora will visit when you return on a new day."
	return {"name":STAGE_NAMES[next],"progress":minf(care_progress,time_progress)*100,"hint":hint}
