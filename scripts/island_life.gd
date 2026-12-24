class_name IslandLife
extends RefCounted

const PEOPLE = {"Kai": "Walk","Ren": "Care","Nora": "Care", "Ben": "Fetch", "June": "Feed", "Leah": "Care", "Owen": "Walk"}
const FAVOR_TITLES = {"Kai":"Beach patrol", "Ren":"Brush out the tangles", "Nora":"A brush for club day", "Ben":"Fetch practice", "June":"Mealtime helper", "Leah":"Coat care", "Owen":"Shoreline stroll"}
const FAVOR_ACTIONS = {
	"Walk":{"place":"Beach", "instruction":"Finish a walk from the Beach."},
	"Care":{"place":"Home", "instruction":"Choose Brush at Home to groom your dog."},
	"Fetch":{"place":"Park", "instruction":"Finish a game of Fetch at the Park."},
	"Feed":{"place":"Home", "instruction":"Feed your dog a meal at Home."}
}
const COMMANDS = ["Sit", "Stay", "Come", "Paw", "Spin", "Bow", "Roll Over"]
const KEEPSAKES = ["Heart leaf", "Pearl shell", "Sea glass"]
const KEEPSAKE_ICONS = ["leaf", "shell", "sea_glass"]
const PERSONALITIES = ["Curious", "Cuddly", "Playful"]
# Keep the saved activity key for progress, cooldowns and rewards.
static func action_label(kind: String) -> String:
	return "Brush" if kind=="Care" else kind

static func valid_event_origin(place: Variant) -> bool:
	return place is String and place in Art.BACKGROUNDS

static func fresh() -> Dictionary:
	return {"shop_toy":"","toy_recall_day":"","check_in":DailyCheckIn.fresh(), "surprises":IslandSurprises.fresh(), "festivals":IslandFestivals.fresh(), "memories":{}, "picture_pages":{}, "growth_paths":GrowthRoutes.fresh(), "tug_games":0, "connections":IslandConnections.fresh(), "moments":IslandMoments.fresh(), "welcome_day":WelcomeDay.fresh(), "adventure":IslandAdventure.fresh(), "beach":IslandActivities.fresh(), "bowl":true, "bowl_spot":0, "toy_spot":1, "delivery":{"origin":"Home","recipient":"", "claimed":"", "completed":0}, "playdate": {"origin":"Home", "day":"", "step":0, "claimed":"", "visits":0}, "story": {}, "accessory": "", "bed": "", "toy": "", "spot": 1, "training": {"Sit": 0, "Stay": 0, "Come": 0, "Paw":0, "Spin":0, "Bow":0, "Roll Over":0}, "friends": {}, "favors": {}, "keepsakes": [], "photos": [], "day": "", "daily": {}, "event_claimed": ""}

static func home_point(game: Node, kind: String) -> Vector2:
	match kind:
		"Rest": return Vector2([550.0, 650.0, 760.0][game.life.spot], 505)
		"Play": return Vector2([510.0, 650.0, 790.0][game.life.toy_spot], 555)
		_: return Vector2([400.0, 420.0, 870.0][game.life.bowl_spot], 580)

static func bowl_barrier(game: Node) -> Rect2:
	return Rect2(home_point(game,"Feed")+Vector2(-68,-28),Vector2(136,72))

static func feeding_point(game: Node) -> Vector2:
	# Leave room for sitting, walking and the wider sleeping pose beside the bowl.
	var breed: String = game.breed
	var height = lerpf(180,280,game.growth_fraction()) if game.is_puppy() else Art.adult_height(breed)
	var awake_width = Art.dog_pose(breed).get_width()*height/Art.dog_pose(breed).get_height()
	var width = maxf(awake_width,lerpf(200,290,game.growth_fraction()) if game.is_puppy() else Art.sleeping_width(breed))
	for region in Art.WALK_REGIONS[breed]:
		width = maxf(width,region.size.x*height/float(Art.WALK_HEIGHTS[breed]))
	var clearance = width*0.5+55.0+18.0
	var bowl = home_point(game,"Feed")
	return bowl+Vector2(clearance if bowl.x<640 else -clearance,20)

static func today() -> String:
	return Time.get_date_string_from_system(false)

static func personality(game: Node) -> String:
	return PERSONALITIES[absi(game.puppy_name.hash()) % PERSONALITIES.size()]

static func favorite(game: Node, category: String) -> String:
	var choices: Array = {"Food": ["Treat", "TrainingTreat", "CelebrationTreat"], "Toys": ["Toy", "PlushToy", "TugRope"]}.get(category, [])
	return choices[absi((game.puppy_name + category).hash()) % choices.size()] if not choices.is_empty() else ""

static func refresh_day(game: Node) -> void:
	if game.life.day != today():
		game.life.day = today()
		game.life.daily = {}
		game.life.connections.recent_greetings.clear()

static func record(game: Node, action: String) -> void:
	IslandAdventure.record_task(game,action)
	refresh_day(game)
	var before: int = game.life.daily.get(action, 0)
	game.life.daily[action] = mini(1000, before + 1)
	var recent: Dictionary = game.life.connections.recent_greetings
	# Queue each neighbor's reaction once per day, even outside a formal favor.
	if before==0:
		for person in IslandConnections.RECENT_LINES:
			if IslandConnections.RECENT_LINES[person].has(action):
				recent[person]=action
	for person in game.life.favors:
		var task: Dictionary = game.life.favors[person]
		if PEOPLE[person]==action and task.day==game.life.day and task.start==before and before<1000:
			recent[person] = action

static func talk(game: Node, person: String) -> void:
	if not PEOPLE.has(person):
		return
	var friend: Dictionary = game.life.friends.get(person, {"hearts": 0, "talked": ""})
	if today() > friend.talked:
		friend.hearts = mini(20, friend.hearts + 1)
		friend.talked = today()
		game.life.friends[person] = friend
		IslandMemories.unlock(game,"first_friend")
		game.save_game()

static func favor(game: Node, person: String) -> String:
	if not PEOPLE.has(person):
		return "Meet an island friend first."
	refresh_day(game)
	var task: Dictionary = game.life.favors.get(person, {})
	if task.get("claimed", "") >= today():
		return "Thank you! Come back another day."
	var instruction: String = FAVOR_ACTIONS[PEOPLE[person]].instruction
	if task.get("day", "") != today():
		task = {"day": today(), "start": game.life.daily.get(PEOPLE[person], 0), "claimed": task.get("claimed", "")}
		game.life.favors[person] = task
		game.save_game()
		return instruction + " Then find me in Friends for your thank-you."
	if int(game.life.daily.get(PEOPLE[person], 0)) <= int(task.start):
		return instruction + " I'll have a thank-you waiting."
	task.claimed = today()
	game.life.favors[person] = task
	var friend: Dictionary = game.life.friends.get(person, {"hearts": 0, "talked": ""})
	var previous_hearts: int = friend.hearts
	friend.hearts = mini(20, friend.hearts + 2)
	game.life.friends[person] = friend
	var earned = mini(8,1000000-game.coins)
	game.coins += earned
	game.remember("Helped " + person + " with a little favor.")
	game.changed.emit()
	game.save_game()
	var thanks = person + " says thank you! " + coin_reward_text(earned)
	return thanks + " Your friendship grew." if friend.hearts > previous_hearts else thanks

static func coin_reward_text(earned: int) -> String:
	return "You earned %d %s." % [earned,"coin" if earned==1 else "coins"] if earned>0 else "Your coin purse is full."

static func favor_status(game: Node, person: String) -> Dictionary:
	refresh_day(game)
	var task: Dictionary = game.life.favors.get(person, {})
	if task.get("claimed", "") >= today():
		return {"state": "claimed", "button": "Done today"}
	if task.get("day", "") != today():
		return {"state": "ask", "button": "Accept favor"}
	var done = int(game.life.daily.get(PEOPLE[person], 0)) > int(task.start)
	return {"state": "ready" if done else "active", "button": "Collect reward" if done else "Go to " + FAVOR_ACTIONS[PEOPLE[person]].place}

static func delete_photo(game: Node, filename: String) -> String:
	if filename not in game.life.photos or "/" in filename or "\\" in filename or ".." in filename:
		return "That photo is not in this album."
	var path = "user://photos/" + filename
	var index = game.life.photos.find(filename)
	game.life.photos.remove_at(index)
	if not game.save_game():
		game.life.photos.insert(index, filename)
		return "Photo kept. " + game.save_error
	if FileAccess.file_exists(path) and DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK:
		game.life.photos.insert(index, filename)
		if not game.save_game(): return "Photo kept on this device. " + game.save_error
		return "Photo could not be deleted. Your album is unchanged."
	return "Photo deleted. There is room for another memory."

static func train(game: Node, command: String) -> String:
	if command not in COMMANDS:
		return "Choose a lesson with Ben."
	if not game.can_explore():
		return "A checkup or recovery first. Visit Vet Clinic." if PuppyHealth.unwell(game) else "A little rest first. Training needs 15 Energy."
	if game.cooldowns.get("Training", 0) > 0:
		return "Let those paws take a breather before another lesson."
	if game.life.training[command] >= 5:
		IslandMemories.unlock(game,"first_trick")
		GrowthRoutes.record(game,"Training")
		game.cooldowns.Training = 20.0
		game.care_performed.emit(command)
		IslandAdventure.record_task(game,"Training")
		game.changed.emit()
		game.save_game()
		return "A lovely " + command.to_lower() + "! This command is already learned."
	GrowthRoutes.record(game,"Training")
	game.cooldowns.Training = 20.0
	game.life.training[command] += 1
	if game.life.training[command]==5: IslandMemories.unlock(game,"first_trick")
	IslandAdventure.record_task(game,"Training")
	game.needs.Energy = maxf(0, game.needs.Energy - 2)
	game.needs.Happiness = minf(100, game.needs.Happiness + 3)
	game.care_performed.emit(command)
	game.remember("Practiced " + command.to_lower() + " with Ben.")
	game.changed.emit()
	game.save_game()
	return ("Wonderful! " + command + " is now learned." if game.life.training[command] == 5 else "Good " + command.to_lower() + "! " + str(game.life.training[command]) + " of 5 practices.")

static func playdate_step(game: Node, origin: String = "Home") -> String:
	if not game.can_explore():
		return "Visit Leah and recover first." if PuppyHealth.unwell(game) else "Wake up and rest first. Playdates need 15 Energy."
	var date = today()
	var visit: Dictionary = game.life.playdate
	if visit.claimed >= date:
		return "Today's playdate is complete. Come play again tomorrow!"
	if game.cooldowns.get("Playdate", 0) > 0:
		return "Give your new friend a moment."
	if visit.day != date:
		visit.day = date
		visit.step = 0
	if visit.step == 0:
		visit.origin = origin
		game.life.adventure.active_playmate = game.life.adventure.playmate
	visit.step += 1
	GrowthRoutes.record(game,"Playdate")
	game.cooldowns.Playdate = 3.0
	var replies = ["A gentle sniff and a friendly hello!", "You rolled the ball together. Happy little tails!", "A calm rest together. New friends already!"]
	var reply: String = replies[visit.step - 1]
	var buddy = IslandAdventure.companion(game)
	if visit.step == 2 and buddy in ["Milo","Pippin"]:
		reply = "Milo nudges the ball over and waits for a return." if buddy=="Milo" else "Pippin leads the chase. On the way back, it's your dog's turn to lead!"
	else:
		game.care_performed.emit("Sniff" if visit.step == 1 else ("Play" if visit.step == 2 else "Sit"))
	if visit.step == 3:
		visit.claimed = date
		visit.visits = mini(1000, visit.visits + 1)
		game.needs.Happiness = minf(100, game.needs.Happiness + 8)
		game.needs.Energy = maxf(0, game.needs.Energy - 6)
		var earned = mini(5,1000000-game.coins)
		game.coins += earned
		talk(game, "Nora")
		game.remember("Shared a playdate with " + IslandAdventure.companion(game) + ".")
		reply += " " + IslandAdventure.finish_playdate(game)
		reply += (" You earned %d %s and happiness." % [earned,"coin" if earned==1 else "coins"]) if earned>0 else " Your coin purse is full. Enjoy the happiness!"
	game.changed.emit()
	game.save_game()
	return reply

const DELIVERY_PLACES = {"Nora":"Puppy Club", "Ben":"Park", "Leah":"Vet Clinic", "Ren":"Keeper’s Cottage"}
static func delivery_info(game: Node) -> Dictionary:
	var delivery: Dictionary = game.life.delivery
	if delivery.recipient != "":
		return {"person":delivery.recipient, "place":DELIVERY_PLACES[delivery.recipient], "text":"Deliver the parcel to " + delivery.recipient + " at " + DELIVERY_PLACES[delivery.recipient] + "."}
	if delivery.claimed >= today():
		return {"person":"", "place":"Harbor", "text":"Today's delivery is complete. Owen will have another parcel tomorrow."}
	var people = DELIVERY_PLACES.keys()
	var day = int(Time.get_unix_time_from_datetime_string(today()) / 86400)
	var person: String = people[posmod(day, people.size())]
	return {"person":person, "place":DELIVERY_PLACES[person], "text":"Owen has a parcel for " + person + ". Collect it at the Harbor."}

static func collect_delivery(game: Node, origin: String = "Home") -> String:
	if not game.life.story.get("welcome", false):
		return "Meet Owen at the Harbor first."
	if game.life.delivery.recipient != "":
		return delivery_info(game).text
	if game.life.delivery.claimed >= today():
		return delivery_info(game).text
	game.life.delivery.origin = origin
	game.life.delivery.recipient = delivery_info(game).person
	game.remember("Collected a Harbor parcel for " + game.life.delivery.recipient + ".")
	game.changed.emit()
	game.save_game()
	return delivery_info(game).text

static func deliver_parcel(game: Node, place: String) -> String:
	var delivery: Dictionary = game.life.delivery
	if delivery.recipient == "":
		return "Collect a parcel from Owen at the Harbor first."
	if place != DELIVERY_PLACES[delivery.recipient]:
		return delivery_info(game).text
	var person: String = delivery.recipient
	delivery.recipient = ""
	delivery.claimed = today() if delivery.claimed < today() else delivery.claimed
	delivery.completed = mini(1000, delivery.completed + 1)
	IslandAdventure.record_task(game,"Delivery")
	var earned = mini(6,1000000-game.coins)
	game.coins += earned
	talk(game, person)
	var bonus = ""
	if game.items.get("Treat",0) < Goods.ITEMS.Treat.limit:
		game.items.Treat = game.items.get("Treat",0) + 1
		bonus = " A puppy biscuit was added to your Bag."
	if delivery.completed==1: bonus+=" Pippin followed the parcel cart. Owen will bring him by to say hello!"
	game.remember("Delivered a Harbor parcel to " + person + ".")
	game.changed.emit()
	game.save_game()
	return person + " received the parcel. Thank you! " + coin_reward_text(earned) + bonus

static func discover(game: Node, index: int, place: String = "Seashell cove") -> void:
	game.get_node("/root/Sound").feedback("discovery")
	var item: String = KEEPSAKES[clampi(index, 0, 2)]
	if item not in game.life.keepsakes:
		game.life.keepsakes.append(item)
		if item=="Pearl shell":
			game.life.moments.shell_day=game.days_played()
			game.life.moments.shell_place=place
		game.remember("Collected a " + item.to_lower() + " for Home.")
	IslandMemories.unlock(game,"first_find")

static func event_info() -> Dictionary:
	var weekday = int(Time.get_datetime_dict_from_system(false).weekday)
	if weekday in [0, 1]:
		return {"name": "Puppy Club picnic", "tasks": ["Feed", "Pet", "Walk"]}
	if weekday in [2, 3]:
		return {"name": "Beach playdate", "tasks": ["Walk", "Fetch", "Pet"]}
	return {"name": "Puppy celebration", "tasks": ["Care", "Play", "Feed"]}

static func claim_event(game: Node) -> String:
	refresh_day(game)
	if game.life.event_claimed >= today():
		return "Today's celebration is complete. Enjoy the island!"
	for action in event_info().tasks:
		if game.life.daily.get(action, 0) == 0:
			return "Enjoy each activity on today's event card first."
	game.life.event_claimed = today()
	var earned = mini(15,1000000-game.coins)
	game.coins += earned
	game.remember("Enjoyed the " + event_info().name.to_lower() + ".")
	game.changed.emit()
	game.save_game()
	return "A day to remember! " + coin_reward_text(earned)

static func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var shop_toy=data.get("shop_toy","")
	if shop_toy!="" and (not Goods.ITEMS.has(shop_toy) or Goods.ITEMS[shop_toy].category!="Toys"): return false
	if not IslandAdventure.date(data.get("toy_recall_day","")): return false
	if not IslandFestivals.valid(data.get("festivals",{})) or not IslandMemories.valid(data.get("memories",{})): return false
	if not IslandSurprises.valid(data.get("surprises",{})): return false
	if not IslandMemories.valid_pages(data.get("picture_pages",{})): return false
	if not DailyCheckIn.valid(data.get("check_in",{})): return false
	if not GrowthRoutes.valid(data.get("growth_paths",{})) or not IslandAdventure.integer(data.get("tug_games",0),100000):
		return false
	if not IslandConnections.valid(data.get("connections",{})):
		return false
	if not IslandMoments.valid(data.get("moments", {})):
		return false
	if not WelcomeDay.valid(data.get("welcome_day", {})):
		return false
	if not IslandStory.valid(data.get("story", {})):
		return false
	if data.get("moments",{}).get("glass",false) and not data.get("story",{}).get("path_repaired",false):
		return false
	if data.get("moments",{}).get("gathered",false) and (not data.get("story",{}).get("beacon_checked",false) or not data.get("welcome_day",{}).get("celebrated",false)):
		return false
	if not IslandAdventure.valid(data.get("adventure", {})):
		return false
	var season=data.get("adventure",{}).get("hosting","")
	if season!="" and (season in data.get("picture_pages",{}) or not data.get("moments",{}).get("gathered",false)): return false
	if data.get("adventure",{}).get("tower_visited",false) and not data.get("story",{}).get("beacon_checked",false):
		return false
	if not IslandActivities.valid(data.get("beach", {})):
		return false
	var delivery = data.get("delivery", {"recipient":"", "claimed":"", "completed":0})
	if not delivery is Dictionary or not valid_event_origin(delivery.get("origin","Home")) or not delivery.get("claimed", "") is String or delivery.get("recipient", "") not in ["", "Nora", "Ben", "Leah", "Ren"]:
		return false
	var deliveries = delivery.get("completed", 0)
	if not (deliveries is int or deliveries is float) or not is_finite(float(deliveries)) or deliveries < 0 or deliveries > 1000 or deliveries != floorf(deliveries):
		return false
	var visit = data.get("playdate", {"day":"", "step":0, "claimed":"", "visits":0})
	if not visit is Dictionary or not valid_event_origin(visit.get("origin","Home")) or not visit.get("day", "") is String or not visit.get("claimed", "") is String:
		return false
	for key in ["step", "visits"]:
		var count = visit.get(key, 0)
		if not (count is int or count is float) or not is_finite(float(count)) or count < 0 or count > (3 if key == "step" else 1000) or count != floorf(count):
			return false
	if visit.get("claimed", "") != "" and visit.get("claimed", "") == visit.get("day", "") and visit.get("step", 0) != 3:
		return false
	if visit.get("step", 0) > 0 and visit.get("day", "") == "":
		return false
	if visit.get("step", 0) == 3 and visit.get("claimed", "") != visit.get("day", ""):
		return false
	for key in ["accessory", "bed", "toy", "day", "event_claimed"]:
		if not data.get(key, "") is String:
			return false
	for pair in [["accessory", "Accessories"], ["bed", "Comfort"], ["toy", "Toys"]]:
		var item: String = data.get(pair[0], "")
		if item != "" and (not Goods.ITEMS.has(item) or Goods.ITEMS[item].category != pair[1]):
			return false
	if not data.get("bowl", true) is bool:
		return false
	for key in ["bowl_spot", "toy_spot"]:
		var position = data.get(key, 1)
		if not (position is int or position is float) or position < 0 or position > 2 or position != floorf(position):
			return false
	var spot = data.get("spot", 1)
	if not (spot is int or spot is float) or spot < 0 or spot > 2 or spot != floorf(spot):
		return false
	for key in ["training", "friends", "favors", "daily"]:
		if not data.get(key, {}) is Dictionary:
			return false
	for command in COMMANDS:
		var level = data.get("training", {}).get(command, 0)
		if not (level is int or level is float) or level < 0 or level > 5 or level != floorf(level):
			return false
	for person in data.get("friends", {}):
		var friend = data.friends[person]
		if not PEOPLE.has(person) or not friend is Dictionary or not friend.get("talked") is String:
			return false
		var hearts = friend.get("hearts")
		if not (hearts is int or hearts is float) or hearts < 0 or hearts > 20 or hearts != floorf(hearts):
			return false
	for person in data.get("favors", {}):
		var task = data.favors[person]
		if not PEOPLE.has(person) or not task is Dictionary or not task.get("day") is String or not task.get("claimed", "") is String:
			return false
		var start = task.get("start")
		if not (start is int or start is float) or start < 0 or start > 1000 or start != floorf(start):
			return false
	for action in data.get("daily", {}):
		var count = data.daily[action]
		if action not in ["Feed", "Play", "Care", "Pet", "Walk", "Fetch", "Rest", "Discovery"] or not (count is int or count is float) or count < 0 or count > 1000 or count != floorf(count):
			return false
	for key in ["keepsakes", "photos"]:
		if not data.get(key, []) is Array or data.get(key, []).size() > (3 if key == "keepsakes" else 20):
			return false
		var unique = {}
		for entry in data.get(key, []):
			if not entry is String or unique.has(entry):
				return false
			unique[entry] = true
	for item in data.get("keepsakes", []):
		if item not in KEEPSAKES:
			return false
	for photo in data.get("photos", []):
		if not photo is String or not photo.begins_with("puppy_photo_") or "/" in photo or "\\" in photo or ".." in photo or not photo.ends_with(".png"):
			return false
	return true

static func normalized(data: Dictionary) -> Dictionary:
	var result = fresh()
	for key in result:
		if data.has(key):
			result[key] = data[key].duplicate(true) if data[key] is Dictionary or data[key] is Array else data[key]
	result.growth_paths = GrowthRoutes.normalized(result.growth_paths)
	result.tug_games = int(result.tug_games)
	result.adventure = IslandAdventure.normalized(result.adventure)
	result.welcome_day = WelcomeDay.normalized(result.welcome_day)
	result.moments = IslandMoments.normalized(result.moments)
	if "Pearl shell" in result.keepsakes and not data.get("moments",{}).has("shell_on_display"):
		result.moments.shell_on_display=true
	result.connections = IslandConnections.normalized(result.connections)
	result.beach = IslandActivities.normalized(result.beach)
	result.festivals = IslandFestivals.normalized(result.festivals)
	result.surprises = IslandSurprises.normalized(result.surprises)
	result.check_in = DailyCheckIn.normalized(result.check_in)
	result.delivery = {"origin":result.delivery.get("origin","Home"),"recipient": result.delivery.get("recipient", ""), "claimed": result.delivery.get("claimed", ""), "completed": int(result.delivery.get("completed", 0))}
	for key in ["day", "claimed"]:
		result.playdate[key] = result.playdate.get(key, "")
	for key in ["step", "visits"]:
		result.playdate[key] = int(result.playdate.get(key, 0))
	for command in COMMANDS:
		result.training[command] = int(result.training.get(command, 0))
	result.spot = int(result.spot)
	result.bowl_spot = int(result.bowl_spot)
	result.toy_spot = int(result.toy_spot)
	for person in result.friends:
		result.friends[person].hearts = int(result.friends[person].hearts)
	for person in result.favors:
		result.favors[person].start = int(result.favors[person].start)
	for action in result.daily:
		result.daily[action] = int(result.daily[action])
	return result
