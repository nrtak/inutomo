extends SceneTree
var failures = 0
func _initialize() -> void:
	call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1
func visible_button(screen: Node, caption: String) -> Button:
	for button in screen.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.text == caption:
			return button
	return null

func parcel_button(main: Node, person: String) -> Button:
	var place: String = IslandLife.DELIVERY_PLACES[person]
	main.show_page(place)
	await process_frame
	var hub = main.body.get_child(0)
	var direct := visible_button(hub,"Deliver parcel")
	if direct!=null: return direct
	var plans := visible_button(hub, "Club events & stories" if person=="Nora" else hub.plans_title(place))
	if plans == null:
		return null
	plans.pressed.emit()
	await process_frame
	return visible_button(main.body, "Deliver Nora’s parcel" if person == "Nora" else "Deliver parcel")

func run() -> void:
	var game = root.get_node("Game")
	game.set_process(false)
	game.storage_path = "user://expansion_test.json"
	game.life = IslandLife.fresh()
	game.items = {}
	for kind in Goods.ITEMS:
		game.items[kind] = 0
	game.coins = 1000
	game.cooldowns = {}
	game.resting = false
	game.needs = {"Hunger": 40.0, "Happiness": 40.0, "Energy": 80.0, "Cleanliness": 80.0}
	game.intro_seen = true
	game.pending_stage = ""
	var practice_points = game.points
	game.needs.Happiness = 100
	game.needs.Cleanliness = 100
	game.items.Treat = 2
	game.action("Play")
	game.action("Care")
	check(game.points == practice_points and game.needs.Happiness == 100 and game.needs.Cleanliness == 100 and game.items.Treat == 2, "Full-need bonding does not grant growth or consume supplies")
	check(game.cooldowns.Play == 6 and game.cooldowns.Care == 6, "Practice still respects action cooldowns")
	game.cooldowns = {}
	game.needs.Happiness = 40
	game.needs.Cleanliness = 80
	game.buy_item("PuppyMeal")
	game.use_item("PuppyMeal")
	check(game.needs.Hunger == 64 and game.items.PuppyMeal == 0, "Purchased meals restore Hunger and are consumed")
	var points = game.points
	var favorite = IslandLife.favorite(game, "Food")
	check(favorite == IslandLife.favorite(game, "Food"), "Favorites stay consistent")
	game.buy_item("CoralBandana")
	game.life.accessory = "CoralBandana"
	game.buy_item("CloudBed")
	game.life.bed = "CloudBed"
	game.life.spot = 2
	var coins = game.coins
	IslandLife.talk(game, "Nora")
	IslandLife.talk(game, "Nora")
	check(game.life.friends.Nora.hearts == 1, "Friendship from chatting is awarded once per day")
	IslandLife.favor(game, "Nora")
	check(IslandLife.favor_status(game, "Nora").state == "active", "Accepted favors display incomplete progress")
	IslandLife.record(game, "Care")
	check(IslandLife.favor_status(game, "Nora").state == "ready", "Completed favors display a ready reward")
	IslandLife.favor(game, "Nora")
	IslandLife.favor(game, "Nora")
	check(game.coins == coins + 8 and game.life.friends.Nora.hearts == 3, "Favors reward once and grow friendship")
	check(IslandLife.favor_status(game, "Nora").state == "claimed", "Collected favors display done today")
	IslandLife.train(game, "Sit")
	IslandLife.train(game, "Sit")
	check(game.life.training.Sit == 1 and game.points == points, "Training has a cooldown and does not rush growth")
	for index in 3:
		IslandLife.discover(game, index)
		IslandLife.discover(game, index)
	check(game.life.keepsakes.size() == 3, "Keepsakes are collected once")
	for action in IslandLife.event_info().tasks:
		IslandLife.record(game, action)
	coins = game.coins
	IslandLife.claim_event(game)
	IslandLife.claim_event(game)
	check(game.coins == coins + 15, "Daily events award coins only once")
	game.save_game()
	var data = game.read_data(game.storage_path)
	check(game.valid_save(data), "The expanded state survives JSON number conversion")
	game.life = IslandLife.fresh()
	game.load_game()
	check(game.life.training.Sit == 1 and game.life.accessory == "CoralBandana" and game.life.spot == 2, "Training, accessories and decorating survive reload")
	check(game.life.keepsakes.size() == 3 and game.life.friends.Nora.hearts == 3, "Keepsakes and friendships survive reload")
	check(game.life.friends.Nora.hearts is int and game.life.spot is int, "Reloaded counts and positions use whole numbers")
	var legacy = data.duplicate(true)
	legacy.erase("life")
	check(game.valid_save(legacy), "Pre-expansion saves still load")
	var broken = data.duplicate(true)
	broken.life.photos = ["../private.png"]
	check(not game.valid_save(broken), "Album filenames cannot escape app storage")
	broken = data.duplicate(true)
	broken.life.keepsakes = ["Heart leaf", "Heart leaf"]
	check(not game.valid_save(broken), "Duplicate keepsakes cannot fill the collection with repeated entries")
	broken = data.duplicate(true)
	broken.life.photos = ["puppy_photo_1.png", "puppy_photo_1.png"]
	check(not game.valid_save(broken), "Duplicate photo references cannot fill the album")
	broken = data.duplicate(true)
	broken.life.accessory = "LavenderBandana"
	broken.items.LavenderBandana = 0
	var fixture = FileAccess.open(game.storage_path, FileAccess.WRITE)
	fixture.store_string(JSON.stringify(broken))
	fixture.close()
	game.load_game()
	check(game.life.accessory.is_empty(), "Unowned accessory selections are cleared while preserving the rest of the save")
	game.life.accessory = "CoralBandana"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://photos"))
	var photo_name = "puppy_photo_delete_test.png"
	var photo_file = FileAccess.open("user://photos/" + photo_name, FileAccess.WRITE)
	photo_file.store_string("disposable test fixture")
	photo_file.close()
	game.life.photos = [photo_name]
	IslandLife.delete_photo(game, "puppy_photo_not_in_album.png")
	check(game.life.photos.size() == 1 and FileAccess.file_exists("user://photos/" + photo_name), "Deletion refuses photos outside the album")
	var working_path = game.storage_path
	game.storage_path = "user://missing_photo_test_directory/save.json"
	IslandLife.delete_photo(game, photo_name)
	check(game.life.photos==[photo_name] and FileAccess.file_exists("user://photos/"+photo_name), "A failed save keeps the photo and its album entry")
	game.storage_path = working_path
	IslandLife.delete_photo(game, photo_name)
	check(game.life.photos.is_empty() and not FileAccess.file_exists("user://photos/" + photo_name), "Deleting a photo removes its file and frees an album slot")
	for person in Art.WARDROBES:
		var source = Art.WARDROBES[person][0]
		var outfits = {}
		for edge in [["2026-03-01","2026-05-31"],["2026-06-01","2026-08-31"],["2026-09-01","2026-11-30"],["2026-12-01","2027-02-28"]]:
			var frames = Art.resident_frames(source,false,edge[0])
			check(frames[0] == Art.resident_frames(source,false,edge[1])[0],person+" wears one outfit throughout the season")
			outfits[frames[0].atlas] = true
			var wardrobe = Art.season(edge[0])
			if person in Art.STANDING_RESIDENTS:
				for close_up in Art.resident_frames(source,true,edge[0]):
					check(close_up.atlas.resource_path.ends_with(person+"_close_"+wardrobe+".webp") and close_up.region.size.y>=600 and Rect2(Vector2.ZERO,close_up.atlas.get_size()).encloses(close_up.region),"Conversations have a sharp, correctly framed portrait in every season")
			if person == "leah":
				check(Art.clinic_texture(false,edge[1]).get_size()==Art.CLINIC_CHECK.get_size(),"The exam table stays registered")
			elif person=="nora":
				var standing=Art.floor_work_frames("Nora",edge[1])
				check(standing==[Art.standing_frame("nora","full",edge[0]),Art.standing_frame("nora","full",edge[0],true)],"Nora stands and waves in her matching seasonal outfit")
			elif person in Art.STANDING_RESIDENTS:
				check(Art.floor_work_frames(person.capitalize(),edge[1])[0].atlas==frames[0].atlas,"Arrivals and conversation use the same seasonal character art")
			elif wardrobe != "summer":
				check(Art.work_frames(person,edge[1])[0].atlas == frames[0].atlas,"Work and conversation share seasonal clothing")
		check(outfits.size()==4,person+" has four distinct seasonal looks")
	for portrait in [Art.NORA_CORAL, Art.JUNE_MINT, Art.BEN_TRAINING, Art.LEAH_TUNIC, Art.OWEN_PARCEL, Art.REN_SWEATER]:
		check(portrait.get_image().get_pixel(0,0).a == 0, "Alternate portraits preserve transparent backgrounds")
	IslandLife.talk(game,"Kai")
	check(game.life.friends.has("Kai") and IslandLife.valid(game.life), "Kai joins saved friendships")
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for section in ["Dog", "Wardrobe", "Training", "Friends", "Finds", "Home", "Events", "Photos", "Playdate", "Health Record", "Deliveries"]:
		main.show_page("Life:" + section)
		await process_frame
		check(main.body.get_child(0).mode == section, "Island life opens " + section)
	main.show_page("Life:Training")
	var lessons = main.body.get_child(0)
	lessons.select_lesson("Stay")
	await process_frame
	check(lessons.lesson_command == "Stay" and lessons.training_buttons.has("Stay"), "Selecting a lesson shows its focused practice screen")
	game.resting = false
	game.cooldowns.clear()
	game.needs.Energy = 90
	game.health = PuppyHealth.fresh()
	var before_lesson = int(game.life.training.Stay)
	lessons.practice_lesson()
	check(game.life.training.Stay == before_lesson + 1, "Guided practice advances the selected command once")
	lessons.practice_lesson()
	check(game.life.training.Stay == before_lesson + 1, "Guided practice respects the breather")
	lessons.select_lesson("")
	check(lessons.lesson_command == "" and lessons.training_buttons.is_empty(), "Players can return to the lesson picker")
	game.life.playdate = {"day":"", "step":0, "claimed":"", "visits":0}
	game.cooldowns.clear()
	var playdate_coins = game.coins
	IslandLife.playdate_step(game)
	IslandLife.playdate_step(game)
	check(game.life.playdate.step == 1, "Playdate steps cannot be rushed")
	game.save_game()
	game.life.playdate = {}
	game.load_game()
	check(game.life.playdate.step == 1, "An unfinished playdate survives reload")
	for turn in 2:
		game.cooldowns.clear()
		IslandLife.playdate_step(game)
	check(game.life.playdate.visits == 1 and game.coins == playdate_coins + 5, "Completing three playdate steps rewards once")
	game.cooldowns.clear()
	IslandLife.playdate_step(game)
	check(game.life.playdate.visits == 1 and game.coins == playdate_coins + 5, "Daily playdate rewards cannot be collected twice")
	game.life.playdate = {"day":"", "step":0, "claimed":"", "visits":0}
	PuppyHealth.start(game, "Sore paw")
	IslandLife.playdate_step(game)
	check(game.life.playdate.step == 0, "Injured puppies recover before playdates")
	game.health = PuppyHealth.fresh()
	main.show_page("Life:Playdate")
	await process_frame
	check(main.body.get_child(0).mode == "Playdate", "Puppy Club playdate screen opens")
	check(is_instance_valid(main.habitat.playmate), "Playdates show a second puppy in the world")
	main.habitat.ball.rotation = TAU
	main.habitat.animate_playdate(2)
	check(is_zero_approx(main.habitat.ball.rotation), "Repeated playdate ball animations start with a fresh roll")
	check(main.habitat.ball.visible, "Shared play animates a visible ball")
	main.habitat.animate_playdate(3)
	check(main.habitat.playmate.texture == Art.dog_pose(IslandAdventure.BUDDIES[IslandAdventure.companion(game)].breed,true) and not main.habitat.ball.visible, "Resting playmates settle down and put the ball away")
	var playdate_view = main.body.get_child(0)
	playdate_view.shown_day = "2000-01-01"
	playdate_view._process(0)
	check(playdate_view.shown_day == IslandLife.today(), "Open daily activities refresh after the local date changes")
	check(not IslandLife.valid({"playdate":{"day":"2026-10-28", "step":3}}), "A finished playdate without its claimed date cannot load")

	check(Goods.featured("2026-10-28") == Goods.featured("2026-10-28"), "Daily picks stay consistent throughout a day")
	check(Goods.featured("2026-10-28") != Goods.featured("2026-10-29"), "Daily picks rotate on a new local date")
	main.browse_shop()
	var shop_preview = main.body.get_child(0)
	shop_preview.select_category("Featured")
	check(shop_preview.rows.size() == 3, "June offers three featured goods")
	var original_accessory = game.life.accessory
	game.items.SunshineBandana = 0
	var preview_coins = game.coins
	shop_preview.show_details("SunshineBandana")
	check(main.has_open_overlay() and not shop_preview.detail_wear.visible, "An unowned preview offers a purchase and waits for a choice")
	var accessory_picture = shop_preview.detail_overlay.find_children("*","TextureRect",true,false)[0]
	check(accessory_picture.texture == Art.dog_pose(game.breed,false,true),"Shop previews display the bandana being offered rather than a bare-neck dog")
	shop_preview.wear_preview("SunshineBandana")
	check(game.coins == preview_coins and game.life.accessory == original_accessory and game.items.SunshineBandana == 0, "Unowned accessory previews do not buy or equip")
	game.coins = 100
	shop_preview.select_category("Accessories")
	shop_preview.perform("SunshineBandana")
	check(game.items.SunshineBandana == 1 and game.life.accessory == original_accessory, "Buying an accessory leaves the current outfit unchanged")
	check(shop_preview.detail_wear.visible and not shop_preview.detail_wear.disabled, "Wear becomes available after purchase")
	shop_preview.detail_wear.pressed.emit()
	check(shop_preview.detail_wear.disabled and shop_preview.detail_wear.text == "Wearing", "The preview shows the active outfit")
	check(game.life.accessory == "SunshineBandana", "Wear equips the purchased preview")
	main.go_back()
	check(not is_instance_valid(shop_preview.detail_overlay) and main.body.get_child(0)==shop_preview, "Back closes the preview on the current shelf")
	await process_frame
	shop_preview.show_details("PuppyMeal")
	var meal_picture = shop_preview.detail_overlay.find_children("*","TextureRect",true,false)[0]
	check(meal_picture.material == UI.art_cutout(),"Item details use the same clean cutout as the shop cards")
	shop_preview.close_details()
	game.life.accessory = original_accessory
	main.show_page("Bag")
	var bag = main.body.get_child(0)
	bag.select_category("Accessories")
	for frame in 5: await process_frame
	for reading in bag.need_readouts.values():
		check(reading.size.x >= reading.get_theme_font("font").get_string_size("Cleanliness",HORIZONTAL_ALIGNMENT_LEFT,-1,24).x, "Bag stat labels have room to read horizontally")
	bag.show_details("SunshineBandana")
	check(not is_instance_valid(bag.detail_wear) and bag.detail_action.text=="Wear", "The Bag has one equip action")
	bag.detail_action.pressed.emit()
	check(game.life.accessory=="SunshineBandana" and main.page=="Bag" and bag.detail_action.disabled, "Equipping from the Bag updates in place")
	bag.close_details()
	var old_medicine=game.items.get("Medicine",0)
	var goods_wait=game.cooldowns.get("Goods",0)
	game.items.Medicine=1
	game.cooldowns.Goods=4
	bag.select_category("Care")
	bag.show_details("Medicine")
	check(not bag.detail_action.disabled, "A recent snack does not prevent using clinic supplies")
	bag.close_details()
	game.items.Medicine=old_medicine
	game.cooldowns.Goods=goods_wait
	game.life.accessory = original_accessory
	game.items.SunshineBandana = 0
	game.life.delivery = {"recipient":"", "claimed":"", "completed":0}
	var welcome_before = game.life.story.get("welcome", false)
	game.life.story.welcome = false
	IslandLife.collect_delivery(game)
	check(game.life.delivery.recipient == "", "Parcels require meeting Owen first")
	game.life.story.welcome = true
	IslandLife.collect_delivery(game)
	var recipient = game.life.delivery.recipient
	var destination = IslandLife.delivery_info(game).place
	IslandLife.collect_delivery(game)
	check(game.life.delivery.recipient == recipient, "Collecting again preserves the pending parcel")
	var delivery_coins = game.coins
	IslandLife.deliver_parcel(game, "Harbor")
	check(game.coins == delivery_coins and game.life.delivery.recipient == recipient, "A wrong destination cannot claim delivery rewards")
	game.save_game()
	game.life.delivery = {}
	game.load_game()
	check(game.life.delivery.recipient == recipient, "Pending parcels survive reload")
	for person in IslandLife.DELIVERY_PLACES:
		game.life.delivery.recipient = person
		var delivery_button = await parcel_button(main, person)
		check(delivery_button != null, "Parcel handoff is reachable for " + person)
	game.life.delivery.recipient = recipient
	main.show_page("Life:Lantern")
	await process_frame
	check(main.body.get_child(0).mode=="Lantern" and main.body.get_child(0).content.get_child_count()==3,"Harbor story presents one task and one action")
	main.show_page("Life:Deliveries")
	await process_frame
	var handoff = main.body.get_child(0).content.get_child(-1)
	check(handoff is Button and handoff.text=="Deliver to "+recipient,"One action names the recipient and completes handoff")
	game.items.Treat = Goods.ITEMS.Treat.limit
	if handoff != null:
		handoff.pressed.emit()
	await process_frame
	check(game.coins == delivery_coins + 6 and game.life.delivery.completed == 1 and game.items.Treat == Goods.ITEMS.Treat.limit, "Delivery pays once without overflowing a full Bag")
	if is_instance_valid(main.resident_overlay):
		visible_button(main.resident_overlay,"Back to Home").pressed.emit()
		await process_frame
	IslandLife.deliver_parcel(game, destination)
	IslandLife.collect_delivery(game)
	check(game.coins == delivery_coins + 6 and game.life.delivery.recipient == "", "Daily delivery rewards cannot repeat")
	game.life.story.welcome = welcome_before
	main.show_page("Life:Deliveries")
	await process_frame
	check(main.body.get_child(0).mode == "Deliveries", "Harbor parcel board opens")
	check(not IslandLife.valid({"delivery":{"recipient":"Unknown"}}), "Unknown delivery recipients are rejected")
	main.show_page("Life:Friends")
	var friend_browser = main.body.get_child(0)
	var favors_before: Dictionary = game.life.favors.duplicate(true)
	game.life.favors.clear()
	IslandLife.favor(game,"Ben")
	IslandLife.record(game,"Fetch")
	IslandLife.favor(game,"Owen")
	friend_browser.render()
	var reward = visible_button(friend_browser,"Collect reward")
	var next = visible_button(friend_browser,"Go to Beach")
	check(reward!=null and next!=null,"Friends shows the reward and the destination as direct actions")
	if reward and next:
		check(reward.get_parent().get_parent().get_index()<next.get_parent().get_parent().get_index(),"Ready rewards appear before unfinished favors")
		next.pressed.emit()
		await process_frame
		check(main.page=="Beach","An accepted walking favor opens the Beach")
		main.show_page("Life:Friends")
		friend_browser=main.body.get_child(0)
	game.life.favors.Owen={"day":"2000-01-01","start":0,"claimed":"2000-01-01"}
	friend_browser.shown_day="2000-01-01"
	friend_browser._process(0)
	check(visible_button(friend_browser,"Go to Beach")==null and IslandLife.favor_status(game,"Owen").state=="ask","Yesterday's favor refreshes while Friends stays open")
	game.life.favors=favors_before
	for person in IslandLife.PEOPLE:
		var portrait = {"Kai": Art.KAI, "Nora": Art.NORA, "Ben": Art.BEN, "June": Art.JUNE, "Leah": Art.LEAH, "Owen": Art.OWEN, "Ren": Art.REN}[person]
		for asking in [false, true]:
			friend_browser.friend_conversation(person, portrait, asking)
			check(is_instance_valid(main.resident_overlay) and main.hud.visible and main.habitat.puppy.visible, "Friend greetings and favors keep the scene for " + person)
			for button in main.resident_overlay.find_children("*", "Button", true, false):
				if button.text == "Close":
					button.pressed.emit()
					break
			await process_frame
	main.show_page("Home")
	main.open_photo_mode()
	check(not main.hud.visible and is_instance_valid(main.photo_overlay), "Photo mode hides the HUD")
	main.close_photo_mode()
	check(main.hud.visible and not is_instance_valid(main.photo_overlay), "Closing photo mode restores controls")
	main.show_page("Life:Wardrobe")
	var browser = main.body.get_child(0)
	browser.choose("Dog")
	check(is_zero_approx(main.habitat.view_offset.x), "Full-width Island Life screens reset the preview camera")
	browser=main.body.get_child(0)
	var food=IslandLife.favorite(game,"Food")
	browser.show_favorite(food)
	check(main.page=="Shop Goods" and main.body.get_child(0).detail_kind==food,"The puppy's favorite opens its matching shop details")
	main.go_back()
	main.go_back()
	check(main.page=="Life:Dog","Back from the favorite shelf restores the dog profile")
	main.body.get_child(0).choose("Wardrobe")
	browser=main.body.get_child(0)
	check(main.habitat.view_offset.x < 0, "Switching to Wardrobe reframes the puppy beside the panel")
	browser.preview("SunshineBandana")
	check(game.life.accessory == "CoralBandana" and main.habitat.puppy.preview_accessory == "SunshineBandana", "Previewing an unowned accessory does not equip or buy it")
	var before_wardrobe=game.coins
	game.coins=100
	browser.wear("SunshineBandana")
	check(game.items.SunshineBandana==1 and game.coins==100-Goods.ITEMS.SunshineBandana.price and game.life.accessory=="CoralBandana", "Buying in Wardrobe waits for Wear before changing the outfit")
	browser.wear("SunshineBandana")
	check(game.life.accessory=="SunshineBandana" and game.coins==100-Goods.ITEMS.SunshineBandana.price,"Wearing a purchase never charges twice")
	game.life.accessory="CoralBandana"
	game.items.SunshineBandana=0
	game.coins=before_wardrobe
	main.show_page("Life:Photos")
	var album=main.body.get_child(0)
	album.confirm_delete("puppy_photo_test.png")
	main.open_navigation()
	check(main.has_open_overlay() and not is_instance_valid(main.navigation_overlay),"Album confirmation blocks other menus")
	main.go_back()
	check(not main.has_open_overlay() and main.page=="Life:Photos","Back cancels deletion and stays in the album")
	main.open_photo_mode()
	main.close_photo_mode()
	check(main.page=="Life:Photos","Leaving the camera returns to the album")
	main.show_page("Home")
	game.resting = true
	main.habitat.puppy.react_to_care("Rest")
	for step in 360:
		main.habitat.puppy._process(1.0 / 60)
	check(main.habitat.puppy.position.distance_to(Vector2(760, 505)) < 1, "Rest walks the puppy to the chosen bed spot")
	check(not main.habitat.puppy.settling_for_rest, "Arriving at the bed finishes settling and allows sleep")
	game.resting = false
	game.cooldowns.clear()
	game.needs.Hunger = 30
	game.life.bowl = true
	game.life.bowl_spot = 2
	game.life.toy_spot = 0
	game.life.toy = "Toy"
	game.items.Toy = 1
	game.save_game()
	game.load_game()
	check(game.life.bowl_spot == 2 and game.life.toy_spot == 0 and game.life.bowl, "Bowl and toy positions survive reload")
	main.show_page("Home")
	var room = main.habitat
	check(room.decor_targets.has("Feed") and room.decor_targets.has("Play"), "Placed bowl and toy have Home interactions")
	await process_frame
	var bowl_tap = InputEventMouseButton.new()
	bowl_tap.button_index = MOUSE_BUTTON_LEFT
	bowl_tap.pressed = true
	bowl_tap.position = room.get_global_transform().affine_inverse() * room.world.to_global(room.decor_targets.Feed + Vector2(45,0))
	room._gui_input(bowl_tap)
	check(game.needs.Hunger > 30, "Tapping the visible edge of the enlarged bowl feeds the puppy")
	check(room.puppy.pending_decor_action == "Feed", "Feeding sends the puppy toward its bowl")
	for frame in 1500:
		room.puppy._process(1.0 / 60)
		if room.puppy.pending_decor_action == "":
			break
	check(room.puppy.pending_decor_action == "" and room.puppy.reaction_kind == "Feed", "Puppy reaches the bowl before its feeding reaction: "+str(room.puppy.position)+" -> "+str(room.puppy.target)+" route "+str(room.puppy.route_points)+" pending "+room.puppy.pending_decor_action+" napping "+str(room.puppy.napping))
	check(WalkArea.contains(room.puppy.walk_area, room.puppy.position), "Bowl approach remains on safe ground")
	game.resting = true
	room.interact_decor("Rest")
	check(game.resting, "Tapping an occupied bed does not wake the puppy")
	check(not IslandLife.valid({"bowl_spot":4}), "Invalid decoration positions are rejected")
	main.queue_free()
	await process_frame
	UI.safe_override = {"left": 105, "right": 105, "top": 20, "bottom": 25}
	for width in [1280, 1558]:
		var phone = SubViewport.new()
		phone.size = Vector2i(width, 720)
		root.add_child(phone)
		main = load("res://scenes/main.tscn").instantiate()
		phone.add_child(main)
		for section in ["Dog", "Wardrobe", "Training", "Friends", "Finds", "Home", "Events", "Photos", "Playdate", "Health Record", "Deliveries"]:
			main.show_page("Life:" + section)
			await process_frame
			await process_frame
			var view = main.body.get_child(0)
			var compact = section in ["Wardrobe", "Home", "Training", "Playdate"]
			var panel: Control = view.get_child(1 if compact else 0)
			var bounds = panel.get_global_rect()
			check(bounds.position.x >= 105 and bounds.end.x <= width - 105, "Island life clears phone cutouts: " + section)
			check(bounds.end.y <= 695, "Island life stays above the phone bottom edge: " + section)
		main.queue_free()
		phone.queue_free()
		await process_frame
	UI.safe_override = {}
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(game.storage_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(game.storage_path + suffix))
	print("Expansion checks: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
