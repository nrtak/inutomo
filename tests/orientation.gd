extends SceneTree
var failures = 0
func _initialize(): call_deferred("run")
func check(condition: bool,message: String):
	if not condition:
		push_error(message)
		failures+=1
func in_view(item: Control,view: Vector2i,description: String):
	if not item.is_visible_in_tree(): return
	var rect = item.get_global_rect()
	check(rect.position.x>=19 and rect.position.y>=19 and rect.end.x<=view.x-19 and rect.end.y<=view.y-19,description+" "+str(rect))
func settle():
	for frame in 6: await process_frame

func touch(view, index: int, point: Vector2, pressed: bool, canceled: bool=false):
	var event=InputEventScreenTouch.new()
	event.index=index
	event.position=point
	event.pressed=pressed
	event.canceled=canceled
	view.push_input(event,true)

func drag_touch(view, index: int, point: Vector2):
	var event=InputEventScreenDrag.new()
	event.index=index
	event.position=point
	view.push_input(event,true)

func check_pinch(view, map, place: String):
	var sign: Vector2=map.pins[place].get_global_rect().get_center()
	var spacing=Vector2(70,0)
	var original=map.map_rect
	var anchor=(sign+spacing*.5-original.position)/original.size
	touch(view,2,sign,true)
	touch(view,5,sign+spacing,true)
	drag_touch(view,5,sign+spacing*2)
	check(is_equal_approx(map.zoom_level,2.0),"Two fingers starting on a sign can zoom the island")
	check((map.map_rect.position+anchor*map.map_rect.size).distance_to(sign+spacing)<1,"The island point between the fingers follows their midpoint")
	drag_touch(view,5,sign+spacing*5)
	check(is_equal_approx(map.zoom_level,map.MAX_ZOOM),"Pinch zoom stops at the detail limit")
	drag_touch(view,5,sign+spacing*.5)
	check(is_equal_approx(map.zoom_level,1),"Pinching inward returns to full-screen scale")
	drag_touch(view,5,sign+spacing*2)
	touch(view,5,sign+spacing*2,false)
	var origin: Vector2=map.map_rect.position
	drag_touch(view,2,sign+Vector2(-20,-25))
	check(map.map_rect.position.distance_to(origin)>5,"The remaining finger can pan after a pinch")
	touch(view,2,sign+Vector2(-20,-25),false)
	check(not map.travelling,"Releasing a pinch over a sign never selects that destination")
	var updated_sign: Vector2=map.pins[place].get_global_rect().get_center()
	touch(view,1,updated_sign,true)
	touch(view,1,updated_sign,false,true)
	check(not map.travelling,"An interrupted tap cannot start travel")
	touch(view,1,updated_sign,true)
	touch(view,1,updated_sign,false)
	check(map.travelling and map.target_place==place,"One fresh tap selects the building at its zoomed position")

func check_portrait_staging(main,game,view):
	var original_breed=game.breed
	game.breed="Shiba Inu"
	UI.safe_override={"left":20,"right":20,"top":120,"bottom":58}
	main.show_page("Home")
	await settle()
	var dog=main.habitat.puppy
	var width=view.size.x
	var reference=dog.pose_height()*dog.global_scale.y
	dog.set_pose(false,true)
	var seated=dog.sprite.get_global_transform()*dog.sprite.get_rect()
	check(seated.end.y<view.size.y-58,"Seated paws clear the bottom safe area")
	for step in 4:
		dog.show_meal_step(step)
		var meal=dog.sprite.get_global_transform()*dog.sprite.get_rect()
		check(meal.size.x<=width*.65 and absf(meal.size.y-seated.size.y)<reference*.1,"A step towards the bowl preserves the dog's scale")
	dog.set_pose(true)
	var sleeping=dog.sprite.get_global_transform()*dog.sprite.get_rect()
	check(sleeping.size.x<=width*.65,"Curling up does not enlarge the dog")
	main.show_page("Moment:Home")
	await settle()
	dog=main.habitat.puppy
	check(main.habitat.background.texture==Art.HOME_PORTRAIT,"Rolling the ball uses the same porch and sky as Home")
	check(absf(dog.pose_height()*dog.global_scale.y-reference)<2,"The toy game uses the same stride as Home")
	for asleep in [false,true]:
		game.resting=asleep
		main.show_page("Puppy Club")
		await settle()
		dog=main.habitat.puppy
		var neighbors=main.world_host.get_node("ClubNeighbors")
		var player=dog.sprite.get_global_transform()*dog.sprite.get_rect()
		for tick in 40:
			neighbors.clock=tick*.25
			neighbors.arrange()
			for buddy in neighbors.dogs:
				var friend=buddy.get_global_transform()*buddy.get_rect()
				check(friend.end.y<player.position.y,"No club visitor stands on the player's head")
	game.resting=false
	game.breed=original_breed

func run():
	var game = root.get_node("Game")
	game.storage_path = "user://orientation_checks.json"
	game.life = IslandLife.fresh()
	game.health = PuppyHealth.fresh()
	game.intro_seen=true
	game.name_chosen=true
	game.home_greeted=true
	game.pending_stage=""
	game.resting=false
	game.set_process(false)
	UI.safe_override={"left":20,"right":20,"top":60,"bottom":45}
	var view = SubViewport.new()
	view.size=Vector2i(720,1558)
	root.add_child(view)
	var main = load("res://scenes/main.tscn").instantiate()
	view.add_child(main)
	await check_portrait_staging(main,game,view)
	UI.safe_override={"left":20,"right":20,"top":60,"bottom":45}
	for dimensions in [Vector2i(720,1558),Vector2i(1280,720),Vector2i(720,1280)]:
		view.size=dimensions
		main.show_page("Home")
		await settle()
		main.arrange_screen()
		await settle()
		for item in [main.identity_card,main.needs_card,main.menu_button,main.island_button,main.daily_button,main.camera_button]: in_view(item,dimensions,"Home control fits "+str(dimensions))
		for button in main.action_buttons.values(): in_view(button,dimensions,"Care action fits "+str(dimensions))
		var travel_position=main.travel.position
		game.changed.emit()
		check(main.travel.position==travel_position,"Needs updates do not move the portrait navigation row")
		if dimensions.y>dimensions.x:
			check(main.habitat.background.texture==Art.HOME_PORTRAIT,"Home uses the illustrated portrait terrace")
			check(main.habitat.background.get_global_rect().grow(0.1).encloses(Rect2(Vector2.ZERO,Vector2(dimensions))),"Home scenery fills the portrait screen beneath the safe area")
			check(main.needs_card.get_global_rect().position.y>=main.identity_card.get_global_rect().end.y,"Portrait needs have their own row")
			for detail in [main.age_label,main.days_label]:
				check(abs(detail.get_global_rect().get_center().y-main.name_label.get_global_rect().get_center().y)<=1,"Name, growth and day share one row")
			check(not main.identity_card.get_global_rect().intersects(main.menu_button.get_global_rect()),"Menu stays clear of dog details")
			var care_pairs = {"Feed":"Hunger","Play":"Happiness","Care":"Cleanliness","Rest":"Energy"}
			for action in care_pairs:
				var meter_rect: Rect2 = main.meters[care_pairs[action]].get_global_rect()
				var button_rect: Rect2 = main.action_buttons[action].get_global_rect()
				check(absf(meter_rect.get_center().x-button_rect.get_center().x)<20,"Care meter aligns with "+action)
				check(meter_rect.position.y>=button_rect.end.y-4 and meter_rect.position.y-button_rect.end.y<44,"Care meter sits immediately below "+action)
			check(main.action_dock.get_global_rect().get_center().y>dimensions.y*.65,"Care actions sit within thumb reach")
			var previous: Control
			for button in main.action_buttons.values():
				if previous!=null: check(previous.get_global_rect().end.x<=button.get_global_rect().position.x,"Portrait care controls share one row")
				previous=button
		main.open_navigation()
		await settle()
		in_view(main.navigation_overlay.get_child(1).get_child(0),dimensions,"Navigation menu fits")
		var menu_grid=main.navigation_overlay.find_children("*","GridContainer",true,false)[0]
		check(menu_grid.columns==3,"The portrait menu pairs compact destinations")
		check(menu_grid.get_child_count()==6 and menu_grid.get_child(0).text=="My Puppy" and menu_grid.get_child(1).text=="Island Map" and menu_grid.get_child(-1).text=="Settings" and main.navigation_overlay.find_children("*","Button",true,false).any(func(b):return b.text=="Take photo" and b.is_visible_in_tree()),"Optional photo control leaves the first destinations in place")
		for row in menu_grid.get_children():
			in_view(row,dimensions,"Each menu row is fully on screen")
		main.close_navigation()
		for flag in IslandStory.FLAGS: game.life.story[flag]=true
		for page in ["Island","Beach","Park","Puppy Club","Shop","Vet Clinic","Harbor","Keeper’s Cottage","Lighthouse","Lighthouse Room","Journal","Bag","Life:Events"]:
			main.show_page(page)
			main.arrange_screen()
			await settle()
			for item in [main.back_button,main.page_label,main.menu_button]: in_view(item,dimensions,page+" navigation fits")
			if main.body.get_child_count()>0:
				check(main.body.get_child(0).get_global_rect().end.x<=dimensions.x-19,page+" content fits horizontally")
			if dimensions.y>dimensions.x and page in main.LOCATION_PAGES:
				var dog=main.habitat.puppy
				if page=="Beach":
					main.body.get_child(0).shell_cue("Sniff",2)
					dog._process(.1)
					check(dog.expression_time>0 and dog.sprite.texture==MomentArt.dog(game.breed,"Sniff",dog.outfit_equipped()),"The portrait Shiba lowers its nose to the shell")
				dog._process(0)
				var bounds=dog.sprite.get_global_transform()*dog.sprite.get_rect()
				check(bounds.size.x>100 and bounds.size.y>100,"Location dog remains visible in portrait")
				check(Rect2(Vector2.ZERO,Vector2(dimensions)).encloses(bounds),"Location dog fits the portrait stage: "+page+" "+str(dimensions)+" "+str(bounds))
				var greeting=main.world_host.get_node_or_null("LocationGreeting")
				if greeting:
					var speaker=greeting.get_child(0)
					var bubble=main.body.get_child(0).talk_button if dimensions.y>dimensions.x else greeting.get_child(1)
					var grounded=greeting.character_name!="Leah"
					var actor=speaker if grounded else main.habitat.clinic_station
					check(not actor.get_global_rect().intersects(greeting.activity_tray.get_global_rect()),page+" activities leave the full resident visible")
					if page=="Harbor":
						check(not bounds.grow(8).intersects(speaker.get_global_rect()),"Owen leaves space above the dog's ears")
					if page=="Vet Clinic":
						var station=main.habitat.clinic_station.get_global_rect()
						check(station.end.y<=greeting.activity_tray.global_position.y,"The standing vet and patient share the floor in front of the counter")
						check(dog.global_position.distance_to(station.position+station.size*Art.CLINIC_FLOOR)<1,"The clinic dog waits beside the standing vet")
						check(not bounds.intersects(main.body.get_child(0).beach_scroll.get_global_rect()),"The patient clears the clinic controls")
					elif grounded:
						if page!="Puppy Club":
							check(absf(dog.global_position.y-speaker.get_global_rect().end.y)<=dimensions.y*.06 and bounds.get_center().x>speaker.get_global_rect().get_center().x,page+" dog stands beside the resident on the same floor")
						if page in ["Harbor","Park"]:
							check(speaker.size.y<=dimensions.y*({"Harbor":.335,"Park":.36}[page])+1,"Crouching residents keep a seated figure's scale")
						check(absf(speaker.get_rect().end.y-BeachStyle.resident_floor(page,dimensions))<1 and speaker.size.x>=dimensions.x*.18,page+" resident is grounded in front of the scenery")
						var face=UI.speaker_face(speaker,speaker.get_rect())
						check(not bubble.get_global_rect().intersects(face) and bubble.get_global_rect().grow(30).intersects(face),page+" speech sits immediately beside or above the visible head")
					else:
						var gap=bubble.position.x-speaker.get_rect().end.x
						check(speaker.size.x>=dimensions.x*.30 and speaker.size.y>=dimensions.x*.32,page+" greeting gives the resident a prominent portrait")
						check(speaker.is_visible_in_tree() and gap>=0 and gap<=22,"The arriving resident stands beside the speech bubble")
					check(not bubble.get_global_rect().intersects(main.body.get_child(0).beach_scroll.get_global_rect()),page+" greeting clears the activity buttons on "+str(dimensions))
					if page in Art.ROOM_PORTRAITS:
						check(main.habitat.background.texture==Art.background(page,true),page+" uses its portrait interior")
				if page=="Shop":
					main.body.get_child(0).talk_to_june()
					await settle()
					var talk=main.resident_overlay
					check(dog.is_visible_in_tree() and greeting.visible,"The dog and June stay in the shop during speech")
					var bubble=talk.get_node("ConversationText")
					check(not talk.has_node("ConversationCharacter") and not talk.has_node("ConversationInterior"),"Speaking keeps one room and one June")
					check(not bubble.get_global_rect().intersects(bounds),"Shop dialogue leaves the dog visible")
					in_view(bubble,dimensions,"Shop dialogue fits inside the safe area")
					var close_button=bubble.find_children("*","Button",true,false)[0]
					close_button.pressed.emit()
					await settle()
					check(dog.is_visible_in_tree(),"The dog returns to the shop after talking")
	view.size=Vector2i(360,640)
	main.show_page("Home")
	main.open_navigation()
	await settle()
	var short_menu=main.navigation_overlay
	var scroll=short_menu.find_children("*","ScrollContainer",true,false)[0]
	check(scroll.get_child(0).columns==2,"Small phones use two icon columns")
	var last_row=scroll.get_child(0).get_child(-1)
	check(scroll.vertical_scroll_mode!=ScrollContainer.SCROLL_MODE_DISABLED,"Short phones allow scrolling when needed")
	scroll.ensure_control_visible(last_row)
	await settle()
	check(scroll.get_global_rect().grow(2).encloses(last_row.get_global_rect()),"Settings is reachable by scrolling")
	in_view(short_menu.get_child(1).get_child(0),view.size,"Short phone menu fits inside the safe area")
	main.close_navigation()
	view.size=Vector2i(720,1280)
	main.current_place="Home"
	main.show_page("Island")
	await settle()
	var island=main.world_host.get_child(-1)
	check(island.map_image.texture==island.PORTRAIT_ART,"Portrait uses the tall illustrated island")
	UI.safe_override={"left":20,"right":20,"top":120,"bottom":58}
	for height in [1280,1558]:
		view.size=Vector2i(720,height)
		main.arrange_screen()
		await settle()
		island.place_pins()
		check(island.landmark_rect("Lighthouse").position.y>main.menu_button.get_global_rect().end.y,"The menu clears the top of the painted beacon")
		check(island.pins["Beach"].get_global_rect().end.y<=height-58,"The Beach caption stays above the home indicator")
		check(island.signs["Lighthouse"].get_global_rect().position.y>main.menu_button.get_global_rect().end.y,"The lighthouse sign clears the menu on a notched phone")
		check(island.pins["Harbor"].get_global_rect().end.y<=height-58,"Harbor is reachable above the home indicator")
	UI.safe_override={"left":20,"right":20,"top":60,"bottom":45}
	view.size=Vector2i(720,1280)
	await settle()
	for pin in island.pins.values(): in_view(pin,view.size,"All nine destinations fit on the overview")
	island.zoom_level=2.5
	island.view_origin.x=-island.map_rect.size.x
	island.place_pins()
	check(island.locate.visible,"A player who pans away can find their dog again")
	island.locate.pressed.emit()
	check(not island.locate.visible and island.zoom_level==1 and Rect2(Vector2.ZERO,Vector2(view.size)).has_point(island.map_dog.position),"Find my dog restores the full island overview")
	for phone in [Vector2i(720,1558),Vector2i(720,1280),Vector2i(768,1024)]:
		view.size=phone
		for place in island.PLACES.keys():
			main.current_place="Harbor" if place!="Harbor" else "Home"
			main.show_page("Island")
			await settle()
			island=main.world_host.get_child(0)
			var pin=island.pins[place]
			in_view(pin,phone,place+" is visible before panning")
			var caption=island.signs[place].get_global_rect()
			for other in island.pins:
				if other!=place:
					check(not pin.get_rect().intersects(island.pins[other].get_rect()),"%s and %s have separate tap areas on %s" % [place,other,phone])
			for building in island.landmarks:
				var art=island.landmark_rect(building)
				check(not caption.intersects(art),"%s leaves %s visible on %s" % [place,building,phone])
			var point:Vector2=pin.get_global_rect().get_center()
			touch(view,1,point,true)
			touch(view,1,point,false)
			check(island.travelling and island.target_place==place,"One tap on the portrait overview selects "+place)
			island._process(island.travel_duration+.1)
	main.show_page("Park")
	view.size=Vector2i(720,1558)
	game.life.bowl=true
	for breed in GrowthRoutes.BREEDS:
		game.breed=breed
		main.show_page("Home")
		await settle()
		var dog=main.habitat.puppy
		dog.set_process(false)
		dog.napping=false
		dog.nap_remaining=0
		dog.awake_remaining=90
		dog.set_breed()
		for point in dog.walk_area:
			dog.position=point
			dog.set_pose(false)
			var bounds=dog.sprite.get_global_transform()*dog.sprite.get_rect()
			check(bounds.position.x>=-1 and bounds.end.x<=721,"Portrait walking keeps the whole dog visible: "+breed)
		dog.position=WalkArea.nearest(dog.walk_area,Vector2(640,550))
		dog.react_to_care("Feed")
		for frame in 900:
			dog._process(1.0/60)
			if dog.pending_decor_action.is_empty(): break
		check(dog.pending_decor_action.is_empty(),"Portrait feeding reaches the bowl: "+breed)
		if breed=="Shiba Inu":
			dog._process(.85)
			var before=dog.reaction_time
			var cell=dog.sprite.region_rect
			main.habitat._resize_world()
			check(dog.sprite.texture==dog.meal_steps and dog.sprite.region_rect==cell and dog.reaction_time==before,"A room layout refresh keeps the current bite")
			check(dog.position.distance_to(dog.meal_approach())<2,"The meal remains aligned with the bowl after a layout refresh")
		var bowl=main.habitat.decor_sprites.Feed
		var bowl_rect=bowl.get_global_transform()*bowl.get_rect()
		check(bowl_rect.size.x<=view.size.x*.16+1,"The home bowl stays proportional to the foreground dog")
		check(Rect2(Vector2.ZERO,Vector2(view.size)).encloses(bowl_rect),"Portrait feeding bowl stays on screen")
	game.breed="Puppy"
	main.show_page("Park")
	game.needs.Energy=90
	game.set_process(true)
	main.start_activity("Fetch")
	var fetch=main.body.get_child(0)
	fetch.rounds=1
	fetch.score=1
	fetch._throw()
	for dimensions in [Vector2i(1280,720),Vector2i(720,1558),Vector2i(1280,720)]:
		view.size=dimensions
		await settle()
		check(main.body.get_child(0)==fetch and fetch.rounds==2 and fetch.busy and fetch.leg=="out","Rotation keeps the active Fetch throw")
		in_view(fetch.throw_button,dimensions,"Fetch controls stay reachable after rotation")
		if dimensions.y>dimensions.x:
			var runner=main.habitat.puppy
			var half_stride=runner.pose_height()*runner.widest_travel_ratio*main.habitat.world.scale.x*.5
			for corner in runner.walk_area:
				var x=main.habitat.world.to_global(corner).x
				check(x-half_stride>=0 and x+half_stride<=dimensions.x,"The largest Fetch stride fits at every turn")
			check(runner.pose_height()*main.habitat.world.scale.y>dimensions.x*.32,"Fetch keeps the dog prominent in portrait")
			var diameter = main.habitat.ball.texture.get_width()*main.habitat.ball.global_scale.x
			check(diameter>=dimensions.x*.10,"The tennis ball stays readable through a portrait resize")
			check(main.page_label.visible and not main.identity_card.visible and not main.needs_card.visible and main.status_paper.visible,"Portrait Fetch keeps a single header")
	view.size=Vector2i(720,1558)
	await settle()
	for frame in 800:
		fetch._process(1.0/60)
		main.habitat.puppy._process(1.0/60)
		if fetch.leg=="handoff": break
	fetch._process(0)
	var take=InputEventMouseButton.new()
	take.button_index=MOUSE_BUTTON_LEFT
	take.pressed=true
	take.position=main.habitat.ball.global_position
	view.push_input(take,true)
	check(fetch.leg=="drop","Tap the ball directly on the portrait Fetch screen")
	take.pressed=false
	view.push_input(take,true)
	game.breed="Shiba Inu"
	main.show_page("Park")
	main.start_activity("Fetch")
	await settle()
	var shiba = main.habitat.puppy
	check(shiba.travel_height()*main.habitat.world.scale.y>=view.size.x*.44,"The player's Shiba stays large on the portrait Fetch field")
	var coach=main.body.get_child(0).trainer
	check(is_instance_valid(coach),"Ben joins the park handoff")
	if is_instance_valid(coach):
		var crouch_height=coach.get_rect().size.y*coach.scale.y
		var height_ratio=shiba.travel_height()/crouch_height
		check(height_ratio>=.40 and height_ratio<=.65,"Ben and the Shiba keep their relative size at the handoff")
	main.show_page("Island")
	await settle()
	var map=main.world_host.get_child(0)
	map.zoom_level=2
	map.place_pins()
	var before=map.map_rect.position.x
	var press=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.pressed=true
	press.position=Vector2(300,500)
	map.pan_input(press)
	var drag=InputEventMouseMotion.new()
	drag.position=Vector2(40,500)
	map.pan_input(drag)
	check(map.map_rect.position.x<before,"Portrait map can be dragged to other locations")
	map.travel_to("Beach")
	map._process(map.travel_duration*0.5)
	check(map.map_dog.position.x>=0 and map.map_dog.position.x<=720,"Portrait trip shows the starting dog")
	map._process(map.travel_duration)
	check(main.page=="Beach","Portrait travel still arrives after one location tap")
	for dimensions in [Vector2i(1280,720),Vector2i(720,1558)]:
		view.size=dimensions
		main.current_place="Park"
		main.show_page("Island")
		await settle()
		map=main.world_host.get_child(0)
		check_pinch(view,map,"Puppy Club")
		map._process(map.travel_duration*.45)
		check(Rect2(Vector2.ZERO,Vector2(dimensions)).has_point(map.map_dog.position),"Zoomed trips return to the overview")
		map._process(map.travel_duration)
		check(main.page=="Puppy Club","Zoomed travel arrives at the tapped building")
	view.size=Vector2i(720,1558)
	main.show_page("Beach")
	main.open_beach_activity("Cleanup")
	await settle()
	var beach=main.body.get_child(0)
	check(beach.beach_panel.size.x>550 and beach.beach_panel.global_position.y>main.habitat.puppy.global_position.y,"Beach choices sit below the dog")
	for button in beach.content.find_children("*","Button",true,false):
		if button.has_meta("caption"):
			check(button.get_meta("caption").size.x>=95,"Beach labels have space to read")
	game.cooldowns.Beach=2
	beach._process(0)
	check(beach.beach_props.get_child_count()>0,"Cleanup offers tappable objects on the sand")
	for prop in beach.beach_props.get_children():
		check(not prop.get_global_rect().intersects(beach.beach_panel.get_global_rect()),"The dock leaves each beach find tappable")
		check(prop.disabled and prop.self_modulate.a<1,"Beach objects show the same cooldown as the tray")
	game.cooldowns.Beach=0
	beach._process(0)
	for prop in beach.beach_props.get_children():
		check(prop.disabled==not game.can_explore(),"Beach objects recover with the tray")
	beach.choose_beach("Sand Fetch")
	await settle()
	var room=main.habitat
	var paws=room.puppy.position
	var standing_height=room.puppy.pose_height()
	room.roll_sand_ball()
	room._resize_world()
	check(is_equal_approx(room.puppy.travel_height(),standing_height),"Starting a sand roll keeps the player's standing scale")
	check(room.ball.get_rect().size.x*room.ball.global_scale.x>=view.size.x*.10,"Sand fetch uses a clearly visible ball")
	check(room.puppy.target.distance_to(paws)>50,"Refreshing the beach tray preserves the sand fetch route")
	check(is_equal_approx(room.puppy.target.y,paws.y),"The sand roll stays on the dog's original ground line")
	main.queue_free()
	view.queue_free()
	await process_frame
	UI.safe_override={}
	print("Orientation checks: ","PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
