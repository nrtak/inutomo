extends SceneTree
var failures = 0
func _initialize() -> void:
	call_deferred("run")
func check(condition: bool, description: String) -> void:
	if not condition:
		push_error(description)
		failures += 1
func run() -> void:
	var game = root.get_node("Game")
	game.set_process(false)
	game.storage_path = "user://locations_test.json"
	game.play_days = []
	game.record_play_day("2026-10-28")
	game.record_play_day("2026-10-28")
	game.record_play_day("2026-10-30")
	game.record_play_day("2026-10-29")
	check(game.play_days.size() == 2, "Days played count unique forward local dates, not skipped days or repeated visits")
	check(not game.valid_play_date("2026-02-30") and game.valid_play_date("2028-02-29"), "Play dates validate real calendar days")
	game.intro_seen = true
	game.pending_stage = ""
	game.coins = 100
	game.items = {"Treat": 0, "Toy": 0, "Brush": 0}
	game.needs = {"Hunger": 40.0, "Happiness": 40.0, "Energy": 90.0, "Cleanliness": 40.0}
	game.cooldowns = {}
	game.buy_item("Treat")
	check(game.coins == 90 and game.items.Treat == 1, "Shop charges coins and adds the treat")
	game.action("Feed")
	check(game.needs.Hunger == 70 and game.items.Treat == 0, "Feed consumes one treat and gets its bonus")
	game.buy_item("Toy")
	var paid_coins: int = game.coins
	game.buy_item("Toy")
	check(game.coins == paid_coins and game.items.Toy == 1, "Durable items cannot be purchased twice")
	game.action("Play")
	check(game.needs.Happiness == 66, "Owned toy improves Play")
	game.buy_item("Brush")
	game.action("Care")
	check(game.needs.Cleanliness == 66, "Owned brush improves Care")
	game.coins = 0
	game.buy_item("Treat")
	check(game.coins == 0 and game.items.Treat == 0, "Insufficient coins cannot buy an item")
	game.coins = 50
	game.clinic_groom()
	check(game.coins == 38 and game.needs.Cleanliness == 91, "Clinic grooming charges once and restores cleanliness")
	game.needs.Cleanliness = 100
	game.clinic_groom()
	check(game.coins == 38, "Already clean puppies are not charged")
	game.needs.Energy = 10
	check("Rest" in game.clinic_checkup(), "Leah's advice responds to the lowest need")
	game.needs.Energy = 90
	game.resting = false
	game.save_game()
	game.coins = 0
	game.items.Toy = 0
	game.load_game()
	check(game.play_days.size() >= 2, "Days played survive save and load")
	check(game.coins == 38 and game.items.Toy == 1, "Coins and purchases survive save and load")
	var before_outing: int = game.coins
	game.finish_activity("Walk")
	check(game.coins == before_outing + 10, "Completed outings award island coins")
	game.pending_stage = ""
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for place in ["Puppy Club", "Shop", "Vet Clinic", "Lighthouse"]:
		main.show_page(place)
		await process_frame
		check(main.habitat.location == place, place + " has its own scene")
		check(main.habitat.background.texture == Art.background(place), place + " uses its own art")
		var hub = main.body.get_child(0)
		check(hub.location == place, "Location actions match the scene")
	for place in ["Puppy Club", "Park", "Beach", "Shop", "Vet Clinic", "Harbor", "Keeper’s Cottage"]:
		main.show_page(place)
		await process_frame
		await process_frame
		check(main.back_button.text == "‹ Back to Island", "Each location clearly returns to the map")
		check(not main.camera_button.visible, "Photo leaves the location header clear")
		main.open_navigation()
		var photos=main.navigation_overlay.find_children("*","Button",true,false).filter(func(button):return button.text=="Take photo")
		check(photos.size()==1,"Menu contains one clearly named photo action")
		photos[0].pressed.emit()
		check(is_instance_valid(main.photo_overlay),"Taking a photo through Menu opens the actual camera")
		main.close_photo_mode()
		check(main.habitat.puppy.location_portrait and main.habitat.puppy.current_breed == game.breed, "Location shows the actual current dog")
		if place=="Vet Clinic":
			var station=main.habitat.clinic_station.get_global_rect()
			check(main.habitat.puppy.global_position.distance_to(station.position+station.size*Art.CLINIC_FLOOR)<1,"The dog waits on the floor beside Leah")
			check(main.habitat.clinic_station.texture.atlas==Art.clinic_standing().atlas and main.habitat.clinic_station.get_child_count()==0,"Leah greets arrivals standing without an exam tool")
		else:
			check(WalkArea.contains(main.habitat.puppy.walk_area, main.habitat.puppy.position), place+" dog remains on safe ground")
		var greeting = main.world_host.get_node_or_null("LocationGreeting")
		check(is_instance_valid(greeting), "Residents greet automatically without a blocking conversation")
		check(not is_instance_valid(main.resident_overlay) and main.hud.visible, "Arrival leaves activities usable")
		var portrait = greeting.get_child(0)
		var bubble = greeting.get_child(1)
		if place=="Vet Clinic":
			check(not portrait.visible and main.habitat.clinic_station.visible,"Leah and her patient share the visible exam station")
		else:
			check(portrait.get_global_rect().position.x >= UI.safe_insets(24).left and portrait.get_global_rect().end.x <= main.size.x * 0.46, "Arrival keeps the upper body and gestures inside the character area")
			check(portrait.get_global_rect().end.y >= main.size.y - 1, "Portrait reaches the screen edge without a floating cut")
		check(portrait is ResidentPortrait and not portrait.frames.is_empty(),"Each arrival has registered resident artwork")
		for frame in portrait.frames: check(frame.get_size()==portrait.frames[0].get_size(),"Arrival poses keep consistent framing for full arms")
		check(bubble.size.y < main.size.y * 0.35, "Arrival bubble hugs its short text: "+place+str(bubble.size))
		main.open_photo_mode()
		check(not greeting.visible, "Photo mode excludes arrival speech and portraits")
		main.close_photo_mode()
		check(greeting.visible and main.hud.visible, "Leaving photo mode restores the location greeting and controls")
	for texture in [Art.NORA, Art.NORA_CORAL, Art.JUNE, Art.JUNE_MINT, Art.BEN, Art.BEN_TRAINING, Art.LEAH, Art.LEAH_TUNIC, Art.OWEN, Art.OWEN_PARCEL, Art.REN, Art.REN_SWEATER, Art.KAI]:
		for view in [Vector2(1280,720), Vector2(1558,720)]:
			var framing = UI.location_portrait_rect(view, Art.resident_frames(texture,true)[0].get_size(), {"left":105,"right":105,"top":20,"bottom":25})
			check(framing.position.x >= 105 and framing.end.x <= view.x * 0.46, "Both torso wardrobe variants preserve their gestures at phone aspect ratios")
			check(framing.position.y >= 106 and framing.end.y >= view.y, "Portrait framing keeps heads visible and crops only at the screen bottom")
	main.show_page("Home")
	check(main.days_label.text=="Day %d" % game.days_played(), "Dog card includes days played")
	check(not main.camera_button.visible and main.travel.get_child_count()==2, "Home shortcuts contain only Island and Today")
	main.show_page("Beach")
	check(main.body.get_child(0).primary_actions.get_child_count() == 3, "All three beach games are on the arrival screen")
	main.open_beach_activity("Cleanup")
	check(main.body.get_child(0).beach_mode == "Cleanup", "Beach choice opens the game directly")
	main.go_back()
	check(main.page == "Beach", "Beach game returns directly to the Beach")
	main.show_page("Shop")
	main.browse_shop("Accessories")
	check(main.body.get_child(0).category == "Accessories", "Shop shelf opens its goods")
	main.go_back()
	check(main.page == "Shop", "Goods return to their Shop location")
	var locations={"Nora":"Puppy Club","Ben":"Park","June":"Shop","Leah":"Vet Clinic","Owen":"Harbor","Kai":"Beach","Ren":"Keeper’s Cottage"}
	for resident in locations:
		main.show_page(locations[resident])
		var hub = main.body.get_child(0)
		check(hub.talk_button.text=="Talk to "+resident,"The location introduces its own resident")
		hub.talk_button.pressed.emit()
		check(is_instance_valid(main.resident_overlay), resident + " opens a resident dialogue")
		check(main.resident_overlay.find_children("ConversationCharacter", "Control", true, false).size() == 1, "Residents use a large borderless portrait stage")
		check(main.resident_overlay.find_children("ConversationText", "PanelContainer", true, false).size() == 1 and not main.hud.visible, "Each conversation has one text panel and hides the HUD")
		await process_frame
		await process_frame
		var portrait_stage = main.resident_overlay.find_children("ConversationCharacter", "Control", true, false)[0]
		var portrait = portrait_stage.get_child(0)
		check(main.get_viewport_rect().grow(.1).encloses(portrait.get_global_rect()), resident + " portrait fits entirely within the screen")
		check(portrait.position.y >= -1 and portrait.position.x >= -1, resident + " artwork fits inside its stage")
		check(main.resident_overlay.find_children("SpeechTail", "Polygon2D", true, false).size() == 1, resident + " has a manga speech-bubble tail")
		var speech_panel = main.resident_overlay.find_children("ConversationText", "PanelContainer", true, false)[0]
		check(speech_panel.get_global_rect().position.y < main.get_viewport_rect().size.y * 0.25, resident + " speech bubble sits near the top")
		for button in main.resident_overlay.find_children("*", "Button", true, false):
			if button.text == "Close":
				button.pressed.emit()
				break
		await process_frame
	main.show_page("Vet Clinic")
	var save_path = game.storage_path
	game.storage_path = "user://unavailable_clinic_storage/save.json"
	check(not game.save_game(), "The clinic check simulates an unavailable save destination")
	main._process(0)
	main.body.get_child(0).checkup()
	check(is_instance_valid(main.resident_overlay), "Leah opens in a framed dialogue")
	check(not main.notice_overlay.visible, "A save warning leaves Leah's conversation readable")
	if main.resident_overlay.has_node("ClinicVisit"): main.resident_overlay.get_node("ClinicVisit").reveal()
	main.resident_overlay.find_children("*","Button",true,false)[0].pressed.emit()
	check(main.notice_overlay.visible, "An unresolved save warning returns after closing the checkup")
	game.storage_path = save_path
	check(game.save_game(), "Progress can be saved when storage returns")
	main._process(0)
	check(not is_instance_valid(main.notice_overlay), "A successful save clears the warning")
	main.queue_free()
	await process_frame
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(game.storage_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(game.storage_path + suffix))
	print("Location checks: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
