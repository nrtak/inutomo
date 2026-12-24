extends SceneTree

var failures = 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func tap(view: Viewport, control: Control) -> void:
	var event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = control.get_global_rect().get_center()
	event.pressed = true
	view.push_input(event,true)
	event.pressed = false
	view.push_input(event,true)

func run() -> void:
	var game = root.get_node("Game")
	game.storage_path = "user://friend_games.json"
	game.life = IslandLife.fresh()
	game.health = PuppyHealth.fresh()
	game.intro_seen = true
	game.name_chosen = true
	game.home_greeted = true
	game.breed = "Shiba Inu"
	game.resting = false
	game.paused_at = 0
	game.cooldowns.clear()
	game.needs = {"Hunger":70.0,"Happiness":40.0,"Energy":95.0,"Cleanliness":80.0}
	var view = SubViewport.new()
	view.size = Vector2i(720,1558)
	root.add_child(view)
	var main = load("res://scenes/main.tscn").instantiate()
	view.add_child(main)
	await process_frame
	main.show_page("Moment:Home")
	main.world_host.get_node("IslandMomentView").start_hand_game()
	main.show_page("Island")
	await process_frame
	check(main.page=="Island" and main.habitat==null,"Exiting Which hand before its first layout leaves the map active")
	for side in [0,1]:
		game.last_stage = "Adult" if side==0 else "Tiny puppy"
		view.size = Vector2i(720,1558) if side==0 else Vector2i(720,1280)
		game.cooldowns.clear()
		game.reduce_motion = side == 1
		main.show_page("Moment:Home")
		var moment = main.world_host.get_node("IslandMomentView")
		await process_frame
		await process_frame
		var entry = moment.content.find_children("*","Button",true,false).filter(func(b): return b.text=="Which hand?")[0]
		check(moment.prop.texture.get_width()*moment.prop.global_scale.x>=view.size.x*.11,"The rollable ball is easy to see and grab")
		tap(view,entry)
		check(is_instance_valid(moment.hand_game),"Home play opens Which hand from its button")
		if not is_instance_valid(moment.hand_game): continue
		var hands = moment.hand_game
		var dog = main.habitat.puppy
		await process_frame
		await process_frame
		check(not hands.hands[0].get_global_rect().intersects(hands.hands[1].get_global_rect()),"Hand targets are separate on the portrait screen")
		for hand in hands.hands:
			check(hand.size.x>=view.size.x*.24 and hand.get_global_rect().end.y<=view.size.y,"Large hand targets fit the screen")
		var bow_height=dog.visible_size.y*dog.sprite.global_scale.y
		tap(view,hands.hands[side])
		moment.set_photo_mode(true)
		hands._process(40)
		check(hands.stage=="walk_first" and not hands.visible,"A photo pauses the scent game")
		moment.set_photo_mode(false)
		var phases = {}
		for frame in 1800:
			dog._process(1.0/60)
			if hands.stage in ["sniff_first","sniff_second"] and not phases.has(hands.stage+" checked"):
				var index=0 if hands.stage=="sniff_first" else 1
				var nose=dog.to_global(dog.sniff_offset()*Vector2(-1 if dog.sprite.flip_h else 1,1))
				check(absf(nose.x-hands.hands[index].get_global_rect().get_center().x)<12,"The snout tracks the correct hand")
				check(absf(dog.visible_size.y*dog.sprite.global_scale.y-bow_height)<bow_height*.05,"Sniffing preserves the size of the bow")
				phases[hands.stage+" checked"]=true
			hands._process(1.0/60)
			phases[hands.stage] = true
			if hands.stage=="open": break
		check(phases.has("sniff_first") and phases.has("sniff_second") and phases.has("thinking") and hands.stage=="open","The dog sniffs both hands, pauses and selects a hand")
		check(dog.trick_command=="Paw" and dog.position.distance_to(hands.SPOTS[side])<2,"The dog places a paw beside the chosen hand")
		hands.press_hand(1-side)
		check(hands.stage=="open" and not game.cooldowns.has("Play"),"Opening the other hand gives no reward")
		tap(view,hands.hands[side])
		var energy = game.needs.Energy
		hands.press_hand(side)
		check(hands.stage=="done" and game.cooldowns.Play>0 and energy==game.needs.Energy,"Only the first reveal records Play")
		moment.end_hand_game()
		moment.end_hand_game()
		check(moment.phase=="waiting" and moment.prop.visible,"Back to play restores the ball")
		check(dog.position==moment.return_point and not dog.illustrated_face_left,"Both hand choices restore the play stance beside the ball")
	game.last_stage="Adult"
	view.size=Vector2i(720,1558)
	game.reduce_motion = false
	for buddy in ["Milo","Pippin"]:
		game.life.playdate = IslandLife.fresh().playdate
		game.life.adventure.playmate = buddy
		game.cooldowns.clear()
		main.show_page("Life:Playdate")
		IslandLife.playdate_step(game)
		game.cooldowns.clear()
		IslandLife.playdate_step(game)
		var room = main.habitat
		room.animate_playdate(2)
		game.life.adventure.buddies[buddy] = {"visits":4,"bonus_day":""}
		var browser = main.body.get_child(0)
		browser.render()
		browser._process(0)
		for button in browser.content.find_children("*","Button",true,false):
			if button.has_meta("shared_buddy"):
				check(button.disabled,"Bonus games wait for the current playdate action")
		browser.shared_game(buddy,"Mirror tricks")
		check(room.shared_clock<0 and game.life.adventure.buddies[buddy].bonus_day=="","An overlapping tap cannot spend today's bonus")
		main.open_navigation()
		var before = room.buddy_time
		await process_frame
		await process_frame
		check(room.buddy_time==before,"Opening the menu pauses an ongoing playdate")
		main.close_navigation()
		var seen = {}
		for frame in 900:
			seen[room.buddy_turn] = true
			room.puppy._process(1.0/60)
			room.update_buddy_turn(1.0/60)
			if room.buddy_turn=="": break
		check(room.buddy_turn=="" and not room.ball.visible,"Both friends finish their own game")
		check(seen.has("return") if buddy=="Milo" else seen.has("follow"),"Milo receives the return and Pippin switches roles")
		if buddy=="Pippin": check(room.puppy.position.distance_to(room.chase_start)<2,"The Shiba leads Pippin back")
		browser.shared_game(buddy,"Mirror tricks")
		check(room.shared_clock>=0 and game.life.adventure.buddies[buddy].bonus_day==IslandLife.today(),"The bonus is still available after the dogs finish")
	var old_save = IslandSurprises.normalized({"found_basket":true})
	check(IslandSurprises.valid(old_save) and old_save.picnic_place=="","An older returned basket can start a picnic")
	var request: Dictionary = game.life.surprises
	request.merge({"kind":"Basket","day":IslandLife.today(),"origin":"Beach","route":"Park","accepted":true,"step":2},true)
	main.return_neighbor_item()
	await process_frame
	for button in main.resident_overlay.find_children("*","Button",true,false):
		if button.text=="Beach": button.pressed.emit()
	for button in main.resident_overlay.find_children("*","Button",true,false):
		if button.text=="Back to Beach": button.pressed.emit()
	check(main.page=="Beach" and IslandSurprises.picnic_waiting(game,"Beach") and not main.world_host.has_node("JunePicnic"),"Returning the basket offers the invitation and preserves the original event return")
	for place in IslandSurprises.PICNIC_PLACES:
		game.life.surprises = old_save.duplicate(true)
		main.show_page("Shop")
		main.world_host.get_node("LocationGreeting/ReturnedBasket").pressed.emit()
		var choose: Button
		for button in main.resident_overlay.find_children("*","Button",true,false):
			if button.text==place: choose=button
		check(is_instance_valid(choose),"June offers the chosen location from her basket")
		if not is_instance_valid(choose): continue
		choose.pressed.emit()
		for button in main.resident_overlay.find_children("*","Button",true,false):
			if button.text=="Close": button.pressed.emit()
		check(not IslandSurprises.plan_picnic(game,"Beach"),"A second tap cannot overwrite the chosen picnic")
		game.load_game()
		check(game.life.surprises.picnic_place==place,"The invitation survives a reload")
		main.show_page(place)
		var picnic = main.world_host.get_node("JunePicnic")
		picnic.explore()
		check(main.body.get_child_count()>0 and IslandSurprises.picnic_waiting(game,place),"Players can explore and picnic on a later visit")
		main.show_page(place)
		picnic = main.world_host.get_node("JunePicnic")
		check(picnic.milo.texture==Art.dog_pose("Beagle") and picnic.blanket.visible,"June's picnic has Milo and the blanket")
		await process_frame
		await process_frame
		check(not picnic.card.get_global_rect().intersects(picnic.june.get_global_transform()*picnic.june.get_rect()),"The portrait picnic leaves June visible below the dialogue")
		var portrait_bounds: Rect2 = picnic.june.get_global_transform()*picnic.june.get_rect()
		check(portrait_bounds.position.y-picnic.card.get_global_rect().end.y<=24,"June's dialogue stays beside her on a tall phone")
		check(picnic.june.is_in_group("resident_art"),"June uses her regular resident lighting at the picnic")
		game.resting = true
		game.changed.emit()
		check(picnic.share.disabled,"June keeps the picnic for later when the dog needs rest")
		game.resting = false
		game.changed.emit()
		check(not picnic.share.disabled,"Sharing becomes available after resting")
		main.open_photo_mode()
		check(not picnic.card.visible and picnic.milo.visible,"The photo includes the picnic party without the buttons")
		main.close_photo_mode()
		tap(view,picnic.share)
		check(game.life.surprises.picnic_shared and picnic.snacks[0].visible,"Tapping Share serves both dogs")
		var happiness = game.needs.Happiness
		check(not IslandSurprises.share_picnic(game,place) and happiness==game.needs.Happiness,"The picnic cannot pay twice")
		game.load_game()
		main.show_page(place)
		check(game.life.surprises.picnic_shared and not main.world_host.has_node("JunePicnic"),"The regular location returns after the picnic")
	print("Friend games and picnic checks: ",failures," failures")
	quit(1 if failures else 0)
