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
	game.storage_path="user://festival_checks.json"
	game.life=IslandLife.fresh()
	game.health=PuppyHealth.fresh()
	game.items={}
	game.coins=0
	game.points=0
	game.active_seconds=0
	game.intro_seen=true
	game.name_chosen=true
	game.home_greeted=true
	game.pending_stage=""
	game.resting=false
	game.breed="Puppy"
	game.paused_at=0
	game.needs={"Hunger":80.0,"Happiness":80.0,"Energy":90.0,"Cleanliness":85.0}
	var legacy=game.life.duplicate(true)
	legacy.erase("festivals")
	legacy.erase("memories")
	check(IslandLife.valid(legacy),"Existing saves accept the optional festival and memory fields")
	check(IslandLife.normalized(legacy).festivals.size()==IslandFestivals.EVENTS.size(),"Older saves receive every gathering")
	check(not IslandFestivals.valid({"Run":{"step":4}}),"Impossible progress cannot enter saved events")
	check(not IslandFestivals.valid({"Run":{"step":1,"score":2}}),"Festival score cannot exceed completed steps")
	check(not IslandFestivals.valid({"Run":{"step":3}}),"A completed event needs a saved reward date")
	check(not IslandFestivals.valid({"Tidy":{"picked":7,"step":1}}),"Saved toys must match the completed count")
	check(IslandFestivals.valid({"Tidy":{"picked":4,"step":1}}),"Players may pick the last toy first")
	check(not IslandMemories.valid({"unknown":"2026-11-17"}),"Unknown memories cannot enter the save")
	check(not IslandFestivals.fairground_open(game),"The fairground is a discovery for new players")
	game.life.festivals.Picnic.visits=4
	check(not IslandFestivals.fairground_open(game),"Repeats of the same gathering do not open the gate")
	game.life.festivals.Run.visits=1
	check(IslandFestivals.fairground_open(game),"Past participation in two different festivals counts immediately")
	game.life.festivals=IslandFestivals.fresh()
	for i in 3: IslandConnections.record_outing(game,"Beach")
	check(IslandConnections.favorite_place(game)=="Beach","Three recent trips establish a favorite")
	for i in 3: IslandConnections.record_outing(game,"Shop")
	check(IslandConnections.favorite_place(game)=="","A tied preference has no special greeting")
	for i in 5: IslandConnections.record_outing(game,"Shop")
	check(IslandConnections.favorite_place(game)=="Shop" and game.life.connections.outings.size()==8,"A new routine gradually replaces earlier preferences")
	check(IslandConnections.valid(game.life.connections) and IslandConnections.normalized({}).outings.is_empty(),"New and existing saves accept place memories")
	var rotation={}
	for day in ["2026-11-01","2026-11-02","2026-11-03","2026-11-04","2026-11-05","2026-11-06"]: rotation[IslandFestivals.featured(day)]=true
	check(rotation.size()==IslandFestivals.EVENTS.size(),"The featured gathering rotates through every event")
	for id in IslandFestivals.EVENTS:
		IslandFestivals.begin(game,id)
		check(not IslandFestivals.advance(game,id,2).ok,"Out-of-order event steps cannot grant progress")
		var first=2 if id in ["Picnic","Lanterns","Tidy"] else 0
		check(IslandFestivals.advance(game,id,0,true,first).ok,"A neighbor gathering begins with its first activity")
		game.save_game()
		game.load_game()
		check(game.life.festivals[id].step==1,"Leaving and reloading preserves a festival checkpoint")
		if id in ["Tidy","Lanterns","Picnic"]:
			check(int(game.life.festivals[id].picked)==4 and not IslandFestivals.advance(game,id,1,true,first).ok,"Reload remembers used props")
		game.resting=true
		check(not IslandFestivals.advance(game,id,1).ok,"Resting dogs keep their event progress without being forced to play")
		game.resting=false
		IslandFestivals.advance(game,id,1,false)
		var before=game.coins
		check(IslandFestivals.advance(game,id,2,false,2-first).ok and game.coins==before+15,"Participation receives the same thank-you even without perfect timing")
		IslandFestivals.begin(game,id)
		check(not IslandFestivals.advance(game,id,2).ok and game.coins==before+15,"Reloading or rejoining cannot duplicate a festival reward")
	check(game.life.memories.has("first_festival") and game.life.memories.has("festival_tour"),"A first gathering and all five gatherings leave distinct memories")
	check(game.life.friends.size()>=6,"Celebrations bring different neighbors into the player's friendships")
	game.life.training.Sit=5
	game.cooldowns.Training=0
	IslandLife.train(game,"Sit")
	check(game.life.memories.has("first_trick"),"Already trained dogs can also record their learned-trick memory")
	game.needs.Hunger=10
	check(IslandMemories.suggestion(game).get("focus","")=="Feed","Optional suggestions prioritize a meal over a festival invitation")
	game.needs.Hunger=80
	var view=SubViewport.new()
	view.size=Vector2i(1558,720)
	root.add_child(view)
	var main=load("res://scenes/main.tscn").instantiate()
	view.add_child(main)
	await settle()
	main.show_page("Fairground")
	await settle()
	check(main.page=="Fairground" and main.back_target()=="Puppy Club","Experienced players can enter the new meadow from the club")
	main.body.get_child(0).hang_pennant()
	await settle()
	check(game.life.memories.has("fair_pennant") and main.habitat.background.has_node("SignedPawPrint"),"Signing the pennant leaves a visible permanent pawprint")
	game.save_game()
	game.load_game()
	check(game.life.memories.has("fair_pennant") and IslandConnections.favorite_place(game)=="Shop","The pennant and favorite survive a reload")
	var fair_id=IslandFestivals.featured()
	game.life.festivals[fair_id]=IslandFestivals.fresh()[fair_id]
	view.size=Vector2i(720,1558)
	await settle()
	main.show_page("Festival:"+fair_id)
	await settle()
	check(game.life.festivals[fair_id].origin=="Fairground" and main.back_target()=="Fairground","Fairground gatherings retain their entry point")
	check(main.back_button.text=="‹ Fairground","The portrait return button names the Fairground on entry")
	main.show_page("Home")
	for dimensions in [Vector2i(1152,648),Vector2i(720,1558)]:
		view.size=dimensions
		UI.safe_override={"left":20 if dimensions.y>dimensions.x else 105,"right":20 if dimensions.y>dimensions.x else 105,"top":60 if dimensions.y>dimensions.x else 20,"bottom":45 if dimensions.y>dimensions.x else 25}
		for id in IslandFestivals.EVENTS:
			game.life=IslandLife.fresh()
			var origin="Home" if dimensions.y>dimensions.x else IslandFestivals.EVENTS[id].place
			main.show_page(origin)
			main.show_page("Festival:"+id)
			await settle()
			var festival=main.world_host.get_node("IslandFestivalView")
			festival.set_process(false)
			var dog=main.habitat.puppy
			dog.set_process(false)
			check(main.back_target()=="Life:Events","Every gathering has a consistent return to Festivals")
			check(not festival.speaker_card.get_rect().intersects(festival.footer.get_rect()),"Neighbor speech and activities do not overlap: "+id+str(dimensions)+str(festival.speaker_card.get_rect())+str(festival.footer.get_rect()))
			check(Rect2(Vector2.ZERO,Vector2(dimensions)).encloses(festival.footer.get_global_rect()),"Festival controls stay on screen: "+id+str(dimensions)+str(festival.footer.get_global_rect()))
			for button in festival.targets:
				check(Rect2(Vector2.ZERO,Vector2(dimensions)).encloses(button.get_global_rect()),"Scene props remain reachable: "+id+str(dimensions)+str(button.get_global_rect()))
			for stage in 3:
				if id=="Run":
					check(festival.buddies[0].material.get_shader_parameter("black_coat")==true,"Momo is distinct from the player's Shiba at the race")
					if dimensions.y>dimensions.x:
						var player_box: Rect2=dog.sprite.get_global_transform()*dog.sprite.get_rect()
						for other in festival.buddies:
							check(not player_box.intersects(other.get_global_transform()*other.get_rect()),"Race lanes keep paws clear of the player "+str(player_box)+" vs "+str(other.get_global_transform()*other.get_rect()))
					festival.press_action()
					festival.meter.value=50
					festival.press_action()
				elif festival.free_choice():
					if stage>0:
						festival.choose_prop(stage%3)
						check(festival.phase=="ready","A used prop cannot count twice")
					festival.choose_prop((stage+1)%3)
				else:
					festival.choose_prop((stage+1)%3)
					check(festival.phase=="ready","A different picnic or trick choice gives guidance without losing progress")
					festival.choose_prop(stage)
				if stage==0:
					main.open_navigation()
					var position=dog.position
					await settle()
					check(not festival.is_processing() and not dog.is_processing() and dog.position==position,"Menu pauses both the gathering and the dog")
					main.close_navigation()
					festival.set_process(false)
					dog.set_process(false)
				for frame in 900:
					festival._process(1.0/60)
					dog._process(1.0/60)
					if game.life.festivals[id].step>stage: break
				check(game.life.festivals[id].step==stage+1,"The actual "+id+" activity completes and checkpoints its step")
			check(festival.phase=="done","All three festival activities reach their shared celebration")
			main.go_back()
			await settle()
			check(main.page==origin,"The festival returns to its starting place")
	game.resting=true
	main.show_page("Festival:Run")
	await settle()
	check(game.resting and not main.habitat.puppy.controlled,"Opening a gathering never wakes a resting dog")
	game.resting=false
	game.life.delivery.recipient="Nora"
	main.show_page("Puppy Club")
	await settle()
	var club=main.body.get_child(0)
	check(club.primary_actions.get_child_count()==4 and club.talk_button.is_visible_in_tree(),"Club play, festivals and stories are immediately available alongside a separate conversation")
	var available={}
	for button in club.primary_actions.get_children()+club.choices.get_children(): available[button.text]=button
	for title in ["Island Welcome Day","Neighbor festivals","Island stories","Deliver parcel"]:
		check(available.has(title),"The Club offers "+title+" on arrival")
	available["Neighbor festivals"].pressed.emit()
	await settle()
	check(main.page=="Life:Events" and main.back_target()=="Puppy Club","Festivals open directly and return to the club")
	main.go_back()
	await settle()
	club=main.body.get_child(0)
	for button in club.choices.get_children():
		if button.has_meta("mystery"): button.pressed.emit(); break
	await settle()
	check(main.page=="Puppy Club" and game.life.connections.mystery==1 and is_instance_valid(main.resident_overlay),"The grouped story action still starts Nora's missing-star story")
	main.resident_overlay.find_children("*","Button",true,false)[0].pressed.emit()
	await settle()
	var neighbors=main.world_host.get_node_or_null("ClubNeighbors")
	check(is_instance_valid(neighbors) and neighbors.dogs.size()==2,"Nora's Club already has two familiar dogs on arrival")
	for dog in neighbors.dogs:
		var rect: Rect2=dog.get_global_transform()*dog.get_rect()
		check(Rect2(Vector2.ZERO,Vector2(view.size)).encloses(rect),"Club friends stay visible on portrait screens")
	game.life.festivals=IslandFestivals.fresh()
	# Changing pages before the first frame must cancel queued stage layouts.
	for event_page in ["Life:Welcome Day","Festival:Run","Festival:Picnic"]:
		main.show_page(event_page)
		main.show_page("Island")
		await settle()
		check(main.page=="Island" and main.habitat==null,"Quick exit leaves the island map active from "+event_page)
	main.show_page("Festival:Run")
	await settle()
	var active=main.world_host.get_node("IslandFestivalView")
	active.set_process(false)
	main.habitat.puppy.set_process(false)
	active.press_action()
	active._process(0.5)
	view.size=Vector2i(1152,648)
	await settle()
	check(active.phase=="racing" and active.elapsed==0.5,"Rotating during a race preserves the current lap and timing")
	check(main.back_button.text=="‹ Back to Festivals","Rotation restores a readable landscape return button")
	for origin in ["Home","Puppy Club"]:
		main.show_page("Home")
		if origin=="Puppy Club":
			main.show_page(origin)
			main.show_page("Life:Club Plans")
		var previous: String = main.page
		main.show_page("Life:Events")
		main.open_navigation()
		await settle()
		var tiles=main.navigation_overlay.find_children("*","GridContainer",true,false)[0]
		for tile in tiles.get_children():
			if tile.text=="Events": tile.pressed.emit()
		check(not is_instance_valid(main.navigation_overlay) and main.event_origin==origin and main.back_target()==previous,"Reopening Events from the menu keeps the original return path")
		for attempt in 2:
			main.show_page("Festival:Run")
			await settle()
			main.go_back()
			await settle()
			check(main.page=="Life:Events" and main.back_target()==previous,"Leaving a festival does not trap Back in a loop")
			check(main.event_origin==origin,"Browsing another festival preserves the starting location")
		main.go_back()
		await settle()
		check(main.page==previous,"Back from Festivals returns to its entry screen")
	main.queue_free()
	view.queue_free()
	await process_frame
	print("Festival checks: ","PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
