extends SceneTree

var failures=0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures+=1
		push_error(message)

func settle() -> void:
	for i in 6: await process_frame

func tap(view: SubViewport, point: Vector2) -> void:
	for down in [true,false]:
		var event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=point
		event.pressed=down
		view.push_input(event,true)
		await create_timer(.12).timeout

func run() -> void:
	var game=root.get_node("Game")
	game.storage_path="user://dialogue_input.json"
	game.intro_seen=true
	game.home_greeted=true
	game.pending_stage=""
	game.life=IslandLife.fresh()
	game.health=PuppyHealth.fresh()
	var view=SubViewport.new()
	root.add_child(view)
	view.size=Vector2i(720,1280)
	var main=load("res://scenes/main.tscn").instantiate()
	view.add_child(main)
	var note="Follow the footpath by the beach and meet us beside the picnic blanket. "
	for dims in [Vector2i(720,1280),Vector2i(720,1558),Vector2i(360,640)]:
		view.size=dims
		game.life.story.beacon_checked=true
		game.life.festivals.Picnic.visits=1
		game.life.festivals.Run.visits=1
		for place in main.LOCATION_PAGES:
			main.show_page(place)
			await settle()
			check(main.page==place and main.status_paper.visible,place+" opens with the shared scene header")
			var greeting=main.world_host.get_node("LocationGreeting")
			var speaker=main.habitat.clinic_station if place=="Vet Clinic" else greeting.get_child(0)
			var before=speaker.get_global_rect()
			var paws_before=main.habitat.puppy.global_position
			var dog_size=main.habitat.puppy.pose_height()*main.habitat.puppy.global_scale.y
			main.show_resident(null,greeting.character_name,"",note.repeat(7))
			await settle()
			var overlay=main.resident_overlay
			var bubble=overlay.get_node("ConversationText")
			var reader=bubble.content.get_child(0)
			# The clinic illustration also contains the table; ordinary portraits have clear side margins.
			var plate=bubble.actor.get_global_rect()
			check(before.is_equal_approx(plate),place+" holds the resident in place during dialogue")
			check(main.habitat.puppy.global_position.is_equal_approx(paws_before),place+" keeps paws planted during dialogue")
			check(is_equal_approx(dog_size,main.habitat.puppy.pose_height()*main.habitat.puppy.global_scale.y),place+" keeps the dog's scale while talking")
			var clinic=place=="Vet Clinic"
			var face=Rect2(plate.position+plate.size*Vector2(.10 if clinic else .3,.04),plate.size*Vector2(.28 if clinic else .40,.18))
			var tip=bubble.tail.to_global(bubble.tail.polygon[1])
			check(face.grow(62).has_point(tip),place+" points its speech tail toward the speaker at "+str(dims))
			check(not bubble.get_global_rect().intersects(face),place+" keeps the speaker's head clear at "+str(dims))
			check(Rect2(Vector2.ZERO,Vector2(dims)).grow(1).encloses(bubble.get_global_rect()),place+" keeps dialogue on screen at "+str(dims))
			check(overlay.find_children("*","ScrollContainer",true,false).is_empty(),"Reading a conversation never needs scrolling")
			if place=="Shop":
				main.open_navigation()
				check(not is_instance_valid(main.navigation_overlay),"A second menu cannot capture input behind the conversation")
				check(reader.pages.size()>1 and " ".join(reader.pages)==note.repeat(7).strip_edges(),"All of June’s message is available")
				await tap(view,reader.following.get_global_rect().get_center())
				check(reader.page==1,"A real tap advances the dialogue")
				await tap(view,reader.previous.get_global_rect().get_center())
				check(reader.page==0,"A real tap returns to the previous page")
			await tap(view,Vector2(4,dims.y-5))
			check(not is_instance_valid(main.resident_overlay) and game.is_processing(),"Tapping outside releases the conversation and game clock")
			check(speaker.get_global_rect().is_equal_approx(before),place+" restores the arrival framing when the dock returns")
			check(main.habitat.puppy.global_position.is_equal_approx(paws_before),place+" keeps the dog in place when the dock returns")
			if dims.x>=720:
				var talk=main.body.get_child(0).talk_button
				var head=UI.speaker_face(speaker,before)
				check(talk.get_global_rect().grow(130).intersects(head),place+" keeps Talk near the resident")
				check(not talk.get_global_rect().intersects(head),place+" keeps Talk off the face")
				await tap(view,talk.get_global_rect().get_center())
				check(is_instance_valid(main.resident_overlay),place+" opens when the nearby Talk button is tapped")
				if is_instance_valid(main.resident_overlay): await tap(view,Vector2(4,dims.y-5))
		for where in ["Life:Welcome Day","Moment:Recall","Moment:Beach","Moment:Cottage","Moment:Lighthouse"]:
			main.show_page(where)
			await settle()
			var event=main.world_host.get_child(-1)
			if where=="Life:Welcome Day":
				var head=event.portrait.get_global_rect()
				head.size.y*=.30
				check(not event.speech_panel.get_global_rect().intersects(head),"Nora’s Welcome Day instructions clear her face")
				var dog=main.habitat.puppy.sprite
				var buddy=main.habitat.playmate
				var player_rect=dog.get_global_transform()*dog.get_rect()
				var friend_rect=buddy.get_global_transform()*buddy.get_rect()
				check(not player_rect.intersects(friend_rect),"Both picnic guests have room")
				check(event.actions_panel.global_position.y>maxf(player_rect.end.y,friend_rect.end.y),"Picnic controls stay below both dogs")
				check(event.speech_panel.global_position.y>=main.header.get_global_rect().end.y,"Nora’s cue clears the header")
				if dims.y>=1500: check(main.habitat.playmate_height>=310,"Momo uses the same scale at the picnic and the beach")
				if dims.y>=1280:
					check(event.speech_panel.get_global_rect().end.y<dims.y*.46,"The picnic invitation stays in the upper scene")
			else:
				check(event.bubble.global_position.y>=main.header.get_global_rect().end.y,where+" keeps the cue below the header at "+str(dims))
				if where=="Moment:Beach":
					var dog=main.habitat.puppy.sprite
					var buddy=main.habitat.playmate
					var player_rect=dog.get_global_transform()*dog.get_rect()
					var friend_rect=buddy.get_global_transform()*buddy.get_rect()
					check(not player_rect.intersects(friend_rect),"The two beach dogs have separate space")
					check(event.panel.global_position.y>maxf(player_rect.end.y,friend_rect.end.y),"Beach actions sit below both dogs")
					check(event.primary.size.x>event.panel.size.x*.75,"Sniff together fills the action bar")
				for resident in event.residents:
					var head=resident.get_global_transform()*resident.get_rect()
					head.size.y*=.30
					check(not event.bubble.get_global_rect().intersects(head),where+" leaves each face visible")
	for dims in [Vector2i(720,1558),Vector2i(360,640)]:
		view.size=dims
		main.show_page("Vet Clinic")
		main.body.get_child(0).checkup()
		await settle()
		var result=main.resident_overlay
		result.get_node("ClinicVisit").reveal()
		await settle()
		var chart=result.get_node("CheckupCard")
		var rows=chart.find_child("CareReadings",true,false)
		check(rows.is_visible_in_tree() and rows.get_child_count()==4,"Leah reveals four labeled care readings")
		var bounds=chart.get_global_rect()
		check(Rect2(Vector2.ZERO,Vector2(dims)).grow(1).encloses(bounds),"Checkup readings fit the screen at "+str(dims))
		check(not bounds.intersects(result.get_node("ConversationText").get_global_rect()),"The chart and Leah’s speech have their own space at "+str(dims))
		main.show_page("Home")
		await settle()
	check(not main.has_open_overlay() and game.is_processing(),"Navigating away clears the former modal and restores input")
	var menu=main.menu_button.get_global_rect()
	await tap(view,Vector2(menu.end.x-1,menu.get_center().y))
	check(is_instance_valid(main.navigation_overlay),"A press held at the edge still opens Menu")
	main.close_navigation()
	await check_portrait_controls(main,view,game)
	main.queue_free()
	await process_frame
	print("Dialogue and touch checks: ","PASS" if failures==0 else "FAIL")
	quit(1 if failures else 0)

func check_portrait_controls(main,view,game) -> void:
	view.size=Vector2i(720,1564)
	UI.safe_override={"left":20,"right":20,"top":120,"bottom":58}
	game.life=IslandLife.fresh()
	game.life.surprises.day=IslandLife.today()
	game.name_chosen=true
	game.points=50
	game.resting=false
	game.needs.Hunger=65
	game.needs.Energy=80
	game.health=PuppyHealth.fresh()
	game.cooldowns.clear()
	game.life.welcome_day.merge({"started":true,"lesson":true,"momo":true,"treats":true,"beach":true,"picnic_step":1},true)
	main.show_page("Life:Welcome Day")
	await settle()
	var picnic=main.world_host.get_node("WelcomeDayView")
	picnic.enjoy_picnic()
	await settle()
	var room=main.habitat
	var grab=InputEventMouseButton.new()
	grab.button_index=MOUSE_BUTTON_LEFT
	grab.pressed=true
	grab.position=room.ball.global_position
	view.push_input(grab,true)
	var drag=InputEventMouseMotion.new()
	drag.button_mask=MOUSE_BUTTON_MASK_LEFT
	drag.position=room.world.to_global(room.buddy_origin())
	view.push_input(drag,true)
	check(room.ball_dragging and room.ball.position.distance_to(room.buddy_origin())<85,"The dragged ball reaches Momo on a portrait phone")
	main.open_navigation()
	check(not room.ball_dragging and room.ball.position==room.ball_origin and not room.is_processing(),"Opening the menu cancels an unfinished picnic throw")
	grab.pressed=false
	view.push_input(grab,true)
	main.close_navigation()
	check(room.is_processing() and room.welcome_roll_ready and game.life.welcome_day.picnic_step==1,"The picnic resumes without spending a turn")
	grab.pressed=true
	grab.position=room.ball.global_position
	view.push_input(grab,true)
	view.push_input(drag,true)
	grab.pressed=false
	grab.position=drag.position
	view.push_input(grab,true)
	check(game.life.welcome_day.picnic_step==2 and not room.welcome_roll_ready,"A second drag after closing the menu completes the picnic roll")
	game.life.welcome_day=WelcomeDay.fresh()
	game.cooldowns.clear()
	main.show_page("Beach")
	main.open_beach_activity("Cleanup")
	await settle()
	var beach=main.body.get_child(0)
	var bottle=beach.beach_props.get_child(0)
	await tap(view,bottle.get_global_rect().get_center())
	check(0 in game.life.beach.cleaned,"A direct tap collects the bottle above the action bar")
	beach.choose_beach("Sand Fetch")
	await settle()
	main.habitat.roll_sand_ball()
	main.open_navigation()
	check(not main.habitat.playdate_tween.is_running() and not main.habitat.puppy.is_processing(),"The menu pauses the ball and dog together on the sand")
	main.close_navigation()
	check(main.habitat.playdate_tween.is_running() and main.habitat.puppy.is_processing(),"The sand roll resumes after closing the menu")
	for activity in ["Training","Playdate"]:
		main.show_page("Life:"+activity)
		await settle()
		var panel=main.body.get_child(0).get_child(0).get_global_rect()
		var puppy=main.habitat.puppy.sprite
		var paws=puppy.get_global_transform()*puppy.get_rect()
		check(panel.position.y>paws.end.y and paws.size.y>200,activity+" keeps the dog large and clear of the controls")
		if activity=="Playdate":
			var friend=main.habitat.playmate
			var guest=friend.get_global_transform()*friend.get_rect()
			check(guest.size.y>200 and not guest.intersects(paws) and panel.position.y>guest.end.y,"Playdate dogs fit side by side")
	main.show_page("Home")
	await settle()
	await tap(view,main.meters.Hunger.get_global_rect().get_center())
	check(is_instance_valid(main.meter_tip) and main.meter_tip.size.y<90,"One tap opens a single-line reading")
	await tap(view,main.dismiss_task.get_global_rect().get_center())
	check(not main.daily_button.visible and main.page=="Home","Dismissing today's prompt leaves the dog on screen")
	await tap(view,main.menu_button.get_global_rect().get_center())
	check(is_instance_valid(main.navigation_overlay) and not is_instance_valid(main.meter_tip),"Menu clears the care reading")
	if main.navigation_overlay:
		var dog=main.habitat.puppy.sprite
		var puppy_bounds=dog.get_global_transform()*dog.get_rect()
		check(puppy_bounds.end.y<=main.navigation_overlay.get_child(1).global_position.y,"The menu sits below the puppy's paws")
		var grid=main.navigation_overlay.find_children("*","GridContainer",true,false)[0]
		await tap(view,grid.get_child(-1).get_global_rect().get_center())
		check(not grid.visible and not main.travel.is_visible_in_tree(),"Settings opens without inactive navigation underneath")
		await tap(view,Vector2(240,400))
		check(not is_instance_valid(main.navigation_overlay) and main.world_host.position.y==0 and main.travel.is_visible_in_tree(),"Tap outside dismisses the menu and restores Home framing")
		main.close_navigation()
	game.items.TugRope=0
	game.coins=50
	main.show_page("Shop")
	await settle()
	var hub=main.body.get_child(0)
	var toy=hub.stage_space.get_node("ShelfToy")
	await tap(view,toy.get_global_transform()*(toy.size*.5))
	var offer=hub.get_node("ShelfOffer")
	check(offer.is_visible_in_tree() and not hub.dock_panel.visible and game.coins==50,"Inspecting the toy shows the price without spending")
	await tap(view,offer.get_child(0).get_node("BuyToy").get_global_rect().get_center())
	check(game.items.TugRope==1 and game.coins==50-game.PRICES.TugRope and hub.dock_panel.visible,"Buying from the shelf restores the dock and charges once")
	game.life.surprises.kind="Basket"
	main.show_page("Shop")
	await settle()
	hub=main.body.get_child(0)
	await tap(view,hub.talk_button.get_global_rect().get_center())
	check(is_instance_valid(main.resident_overlay),"Tapping the speech marker opens the request")
	if main.resident_overlay:
		var choices=main.resident_overlay.get_node("ConversationText").content.get_child(-1)
		await tap(view,choices.get_child(0).get_global_rect().get_center())
		check(main.page=="Surprise" and game.life.surprises.accepted and game.life.surprises.origin=="Shop","June's request goes directly to her search and remembers the shop")
	UI.safe_override={}
