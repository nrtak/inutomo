extends SceneTree
var failures=0
func _initialize(): call_deferred("run")
func check(value: bool,message: String):
	if not value:
		push_error(message)
		failures+=1
func settle():
	for frame in 10: await process_frame
func run():
	var game=root.get_node("Game")
	game.set_process(false)
	game.storage_path="user://location_flow_checks.json"
	game.life=IslandLife.fresh()
	game.health=PuppyHealth.fresh()
	game.items={}
	game.resting=false
	game.intro_seen=true
	game.name_chosen=true
	game.home_greeted=true
	game.pending_stage=""
	game.paused_at=0
	game.breed="Puppy"
	game.needs={"Hunger":80.0,"Happiness":80.0,"Energy":90.0,"Cleanliness":85.0}
	var view=SubViewport.new()
	view.size=Vector2i(1558,720)
	root.add_child(view)
	var main=load("res://scenes/main.tscn").instantiate()
	view.add_child(main)
	for dimensions in [Vector2i(1152,648),Vector2i(1558,720),Vector2i(720,1558)]:
		view.size=dimensions
		UI.safe_override={"left":20 if dimensions.y>dimensions.x else 105,"right":20 if dimensions.y>dimensions.x else 105,"top":60 if dimensions.y>dimensions.x else 20,"bottom":45 if dimensions.y>dimensions.x else 25}
		for advanced in [false,true]:
			game.life=IslandLife.fresh()
			game.life.story={"welcome":true,"met_keeper":true,"kit":true,"delivered":true,"lantern":true,"repair_supplies":true,"path_repaired":true,"lens_polished":true,"beacon_checked":true} if advanced else {}
			if advanced:
				game.life.welcome_day.started=true
				game.life.delivery.recipient="Ben"
				game.life.connections.mystery=1
			if advanced:
				game.life.festivals.Picnic.visits=1
				game.life.festivals.Run.visits=1
			for place in main.LOCATION_PAGES:
				if place=="Fairground" and not advanced: continue
				if place=="Lighthouse Room" and not advanced: continue
				main.show_page(place)
				await settle()
				var hub=main.body.get_child(0)
				if dimensions.y>dimensions.x:
					check(hub.portrait_dock and hub.primary_actions.columns==mini(4,hub.primary_actions.get_child_count()),"Arrival activities share one row of icons: "+place)
					check(hub.beach_scroll.global_position.y>=dimensions.y*.55 and hub.beach_scroll.size.x>dimensions.x*.80,"Activities span the bottom of the phone: "+place)
					check(hub.talk_button.get_global_rect().end.y<=hub.dock_panel.global_position.y,"Talk stays outside the activity list: "+place)
					if place=="Puppy Club":
						var festivals = hub.primary_actions.get_children().filter(func(b): return b.text=="Neighbor festivals")
						check(festivals.size()==1 and hub.beach_scroll.get_global_rect().grow(1).encloses(festivals.front().get_global_rect()),"Festivals are visible on arrival")
					var captions=[]
					for button in hub.primary_actions.get_children()+hub.choices.get_children():
						check(button.text not in captions and button.text!=hub.plans_title(place),"Each option opens directly and appears once: "+place+" "+button.text)
						captions.append(button.text)
					for button in hub.primary_actions.get_children():
						check(hub.beach_scroll.get_global_rect().grow(1).encloses(button.get_global_rect()),"Every primary action is immediately reachable: "+place)
					if hub.choices.get_child_count()>0:
						var more=main.header.get_node("LocalPlans")
						more.pressed.emit()
						await settle()
						for item in hub.choices.get_children():
							check(item.is_visible_in_tree() and Rect2(Vector2.ZERO,Vector2(dimensions)).encloses(item.get_global_rect()),"Extra actions open in Today: "+place)
						more.pressed.emit()
					continue
				check(hub.primary_actions.get_child_count()<=3 and hub.choices.get_child_count()<=1,"Every arrival keeps at most three main cards and one grouped option: "+place)
				check(is_instance_valid(hub.talk_button) and hub.talk_button.is_visible_in_tree(),"Every destination has a separate Talk action: "+place)
				check(hub.beach_scroll.get_global_rect().grow(1).encloses(hub.talk_button.get_global_rect()),"All Talk buttons remain reachable without scrolling: "+place+str(dimensions))
				var secondary=hub.secondary_store.get_children()
				if secondary.is_empty() or place=="Puppy Club": continue
				var expected=[]
				for button in secondary: expected.append(button.text)
				main.show_page("Plans:"+place)
				await settle()
				var plans=main.body.get_child(0)
				check(plans.plans_mode and main.back_target()==place,"Every grouped page names its return destination: "+place)
				var actual=[]
				for button in plans.primary_actions.get_children(): actual.append(button.text)
				for caption in expected: check(caption in actual,"Grouping preserves secondary actions: "+place+" "+caption)
				main.go_back()
				await settle()
				check(main.page==place,"Back returns to the correct arrival screen: "+place)
	for dimensions in [Vector2i(1558,720),Vector2i(720,1558)]:
		view.size=dimensions
		UI.safe_override={"left":20 if dimensions.y>dimensions.x else 105,"right":20 if dimensions.y>dimensions.x else 105,"top":60 if dimensions.y>dimensions.x else 20,"bottom":45 if dimensions.y>dimensions.x else 25}
		for place in ["Shop","Vet Clinic","Keeper’s Cottage","Lighthouse Room"]:
			for breed in Art.BREED_FILES:
				game.breed=breed
				main.show_page(place)
				await settle()
				var hub=main.body.get_child(0)
				var dog=main.habitat.puppy
				var bounds: Rect2=dog.sprite.get_global_transform()*dog.sprite.get_rect()
				check(Rect2(Vector2.ZERO,Vector2(view.size)).encloses(bounds),"Every dog breed fits its location presentation: "+place+" "+breed)
				for button in hub.primary_actions.get_children()+hub.choices.get_children(): check(not bounds.intersects(button.get_global_rect()),"Location activities stay clear of wide dog breeds: "+place+" "+breed)
	view.size=Vector2i(720,1558)
	game.breed="Shiba Inu"
	var detail_pages = {"Vet Clinic":["Vet Supplies","Life:Health Record","Plans:Vet Clinic"],"Harbor":["Life:Deliveries","Life:Lantern"],"Puppy Club":["Life:Dog Friends","Life:Club Plans"],"Shop":["Shop Goods"]}
	for asleep in [false,true]:
		game.resting=asleep
		for place in detail_pages:
			main.show_page(place)
			await settle()
			var arrival = main.habitat.puppy
			var feet: Vector2 = arrival.global_position
			var height: float = arrival.pose_height()*arrival.global_scale.y
			for detail in detail_pages[place]:
				main.show_page(detail)
				await settle()
				var dog=main.habitat.puppy
				if place=="Vet Clinic": check(not main.habitat.clinic_station.visible,"Clinic subpages avoid a half-covered vet")
				check(dog.location_portrait and dog.napping==asleep,"%s keeps the visiting dog's awake/resting state" % detail)
				check(dog.global_position.is_equal_approx(feet) and is_equal_approx(dog.pose_height()*dog.global_scale.y,height),"%s keeps the arrival scale and floor position" % detail)
	var saved_points=game.points
	game.points=50
	for height in [1280,1564]:
		view.size=Vector2i(720,height)
		for asleep in [true,false]:
			game.resting=asleep
			game.health=PuppyHealth.fresh()
			if not asleep: PuppyHealth.start(game,"Sore paw")
			for place in ["Park","Beach","Vet Clinic","Puppy Club","Lighthouse"]:
				main.show_page(place)
				await settle()
				var hub=main.body.get_child(0)
				var sprite=main.habitat.puppy.sprite
				var paws: Rect2=sprite.get_global_transform()*sprite.get_rect()
				check(paws.end.y<hub.dock_panel.global_position.y,"Care notices leave the paws visible at "+place)
				check(not hub.beach_scroll.get_v_scroll_bar().visible,"Care and lock instructions fit without scrolling at "+place)
	game.points=saved_points
	game.resting=false
	game.breed="Puppy"
	for dimensions in [Vector2i(1152,648),Vector2i(1558,720),Vector2i(720,1558)]:
		view.size=dimensions
		for condition in PuppyHealth.CONDITIONS:
			game.health=PuppyHealth.fresh()
			PuppyHealth.start(game,condition)
			main.show_page("Vet Clinic")
			await settle()
			var clinic=main.body.get_child(0)
			check(Rect2(Vector2.ZERO,Vector2(dimensions)).encloses(clinic.talk_button.get_global_rect()),"Illness details keep the vet's Talk action reachable: "+condition+str(dimensions)+str(clinic.beach_scroll.get_global_rect())+str(clinic.talk_button.get_global_rect()))
	game.health=PuppyHealth.fresh()
	game.life=IslandLife.fresh()
	main.show_page("Shop")
	await settle()
	var stocked = {}
	for shelf in 3:
		main.body.get_child(0).primary_actions.get_child(shelf).pressed.emit()
		await settle()
		var goods=main.body.get_child(0)
		check(main.page=="Shop Goods" and goods.category_buttons.is_empty(),"Shelf opens directly to goods")
		stocked.merge(goods.rows)
		main.go_back()
		await settle()
		check(main.page=="Shop","One Back returns to the storefront")
	for kind in Goods.ITEMS:
		check(stocked.has(kind)!=Goods.ITEMS[kind].get("vet_only",false),"Correct store stocks "+kind)
	main.show_page("Plans:Shop")
	await settle()
	var plans=main.body.get_child(0)
	for button in plans.primary_actions.get_children():
		if button.text=="Daily picks": button.pressed.emit(); break
	await settle()
	check(main.page=="Shop Goods" and main.body.get_child(0).category=="Featured","Daily picks remain usable after grouping")
	main.go_back()
	await settle()
	check(main.page=="Plans:Shop","Browsing shop goods returns to the grouped shop page")
	main.show_page("Plans:Vet Clinic")
	await settle()
	plans=main.body.get_child(0)
	for button in plans.primary_actions.get_children():
		if button.text=="Health history": button.pressed.emit(); break
	await settle()
	check(main.page=="Life:Health Record","The vet's health history remains easy to open")
	main.go_back()
	await settle()
	check(main.page=="Plans:Vet Clinic","Health history returns to the vet's grouped care page")
	game.breed="Shiba Inu"
	game.active_outing={}
	game.saved_outings={}
	main.show_page("Park")
	await settle()
	var arrival=main.world_host.get_node("LocationGreeting/FetchInvitation")
	check(arrival.visible and arrival.get_global_rect().has_area(),"The Park ball is available on arrival")
	var greeter=main.habitat.puppy
	for reduced in [false,true]:
		game.set_reduce_motion(reduced,false)
		greeter._process(2.0)
		main.body.get_child(0)._process(2.0)
		check(greeter.action_item.visible and greeter.upper_lip.visible and greeter.action_item.global_position.distance_to(main.habitat.world.to_global(greeter.fetch_muzzle()))<1,"The Park dog keeps the invitation in its mouth")
		check(arrival.get_global_rect().get_center().distance_to(greeter.action_item.global_position)<1,"The tap target follows the held ball")
	game.set_reduce_motion(false,false)
	arrival.pressed.emit()
	await settle()
	var roll=main.body.get_child(0)
	check(absf(roll.landing.x-roll.launch.x)>main.habitat.ball.texture.get_width()*main.habitat.ball.scale.x,"The invitation rolls more than one ball width")
	check(main.page=="Fetch" and main.body.get_child(0).rolling and main.body.get_child(0).rounds==1,"Tapping the ball rolls the first fetch")
	main.show_page("Park")
	await settle()
	check(main.world_host.get_node_or_null("LocationGreeting/FetchInvitation")==null,"A saved game offers Resume Fetch without starting a throw")
	game.life.moments.shell=true
	main.show_page("Puppy Club")
	await settle()
	var room=main.habitat
	var visitors=main.world_host.get_node("ClubNeighbors")
	check(visitors.dogs.size()==2 and not is_instance_valid(room.playmate),"The shell memory still shows exactly two club friends")
	for visitor in visitors.dogs:
		var breed=visitor.get_meta("breed")
		check(breed==IslandAdventure.BUDDIES[str(visitor.name)].breed and breed!=game.breed,"Club friends keep their own breeds")
		var friend_rect=visitor.get_global_transform()*visitor.get_rect()
		check(Rect2(Vector2.ZERO,Vector2(view.size)).encloses(friend_rect),"Both friends fit the club floor")
		check(friend_rect.size.y>=room.puppy.pose_height()*.63,"%s stays proportional while greeting: %.1f vs player %.1f" % [visitor.name,friend_rect.size.y,room.puppy.pose_height()])
	# Sample the actual club presentation through a lap, including both air and ground contact.
	game.set_process(true)
	game.resting=false
	game.needs.Energy=90
	visitors.set_process(false)
	visitors.clock=0
	var frames_seen=[{},{}]
	var airborne=[false,false]
	var depths=[{},{}]
	var shiba_joined=false
	for tick in 200:
		visitors._process(.05)
		shiba_joined=shiba_joined or room.puppy.expression_kind=="Club hop"
		for i in visitors.dogs.size():
			var buddy=visitors.dogs[i]
			depths[i][buddy.z_index]=true
			if buddy.region_enabled: frames_seen[i][buddy.region_rect]=true
			if buddy.get_rect().end.y*buddy.scale.y < -4: airborne[i]=true
			var box=buddy.get_global_transform()*buddy.get_rect()
			check(Rect2(Vector2.ZERO,Vector2(view.size)).encloses(box),"Club lap stays on screen")
	for i in visitors.dogs.size():
		check(frames_seen[i].size()>=4 and airborne[i] and depths[i].size()==2,"Each club friend strides, jumps and passes on both sides of Nora")
	check(shiba_joined,"The visiting dog takes a turn between dashes")
	game.set_reduce_motion(true,false)
	visitors._process(.1)
	var calm=visitors.dogs[0].position
	visitors._process(3.0)
	check(visitors.dogs[0].position==calm and not visitors.dogs[0].region_enabled,"Reduce Motion holds a grounded club pose")
	game.set_reduce_motion(false,false)
	game.set_process(false)
	game.items.Toy=1
	game.life.toy="Toy"
	game.needs.Energy=90
	main.show_page("Home")
	await settle()
	room=main.habitat
	var puppy=room.puppy
	var shelf=room.home_toy.position
	check(puppy.begin_toy_visit(),"A placed toy starts a voluntary visit")
	var carried=false
	for frame in 1200:
		puppy._process(1.0/60)
		room._process(1.0/60)
		carried=carried or puppy.carrying_toy
		if carried and not puppy.carrying_toy: break
	check(carried and not puppy.carrying_toy and room.home_toy.visible and shelf.distance_to(room.home_toy.position)>2,"The Shiba picks up the toy and leaves it at the delivery spot")
	game.needs.Energy=38
	check(puppy.begin_toy_visit() and puppy.pending_decor_action=="ToyNap","A tired Shiba can rest beside the placed toy")
	main.queue_free()
	view.queue_free()
	await process_frame
	print("Location flow checks: ","PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
