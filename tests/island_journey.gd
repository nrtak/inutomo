extends SceneTree

var failures=0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures+=1
		push_error(message)

func prepare(game: Node, action: String) -> void:
	game.cooldowns.clear()
	match action:
		"Training": IslandLife.train(game,"Come")
		"Fetch","Walk": game.finish_activity(action)
		"Beach": IslandMoments.complete(game,"Beach")
		"Care": game.action("Care")
		"Play": IslandMoments.complete(game,"Home")
		_: check(false,"Missing activity "+action)

func run() -> void:
	var game=root.get_node("Game")
	game.set_process(false)
	game.storage_path="user://journey-test.json"
	game.life=IslandLife.fresh()
	game.health=PuppyHealth.fresh()
	game.needs={"Hunger":85.0,"Energy":88.0,"Cleanliness":80.0,"Happiness":85.0}
	game.cooldowns.clear()
	game.active_outing={}
	game.saved_outings={}
	game.intro_seen=true
	game.home_greeted=true
	game.name_chosen=true
	game.resting=false
	game.paused_at=0
	game.breed="Shiba Inu"
	game.puppy_name="Sora"
	game.pending_stage=""
	game.last_stage="Adult"
	var old=game.life.duplicate(true)
	old.adventure.erase("hosting")
	old.adventure.erase("host_step")
	check(IslandLife.valid(old) and IslandLife.normalized(old).adventure.hosting=="","Old saves start with no hosting obligation")
	for bad in [{"hosting":true},{"hosting":"missing"},{"host_step":1},{"hosting":"spring","host_step":3},{"hosting":"winter","host_step":.5}]:
		check(not IslandAdventure.valid(bad),"Reject broken seasonal progress")
	check(not IslandJourney.start_hosting(game),"The fair needs two events and a reunion")
	IslandLife.record(game,"Feed")
	IslandLife.record(game,"Fetch")
	check(IslandJourney.next(game).place=="Festival:Run","Fetch leads to Ben’s race")
	IslandFestivals.begin(game,"Run")
	IslandFestivals.advance(game,"Run",0)
	game.needs.Hunger=12
	check(IslandJourney.next(game).focus=="Feed","Care comes first even during a race")
	game.needs.Hunger=86
	var cleanliness=game.needs.Cleanliness
	game.needs.Cleanliness=12
	var brushing=IslandJourney.next(game)
	check(brushing.short_title=="Brush" and brushing.focus=="Care","Brush suggestion routes to the original grooming action")
	game.needs.Cleanliness=cleanliness
	check(IslandJourney.next(game).place=="Festival:Run","The race is saved")
	for step in [1,2]: IslandFestivals.advance(game,"Run",step)
	check(IslandJourney.next(game).place=="Life:Welcome Day","The runners introduce Nora")
	WelcomeDay.begin(game)
	check(IslandJourney.next(game).place=="Moment:Recall","Ben teaches recall for the picnic")
	IslandLife.train(game,"Come")
	check(IslandJourney.next(game).place=="Moment:Beach","Momo is next")
	IslandMoments.complete(game,"Beach")
	check(IslandJourney.next(game).place=="Shop","Finding a shell with Momo counts as two preparations")
	WelcomeDay.pack_treats(game)
	for i in 3:
		game.cooldowns.clear()
		WelcomeDay.picnic_action(game)
	check(IslandJourney.next(game).place=="Harbor","The picnic leads to Owen")
	for action in ["welcome","kit","meet","deliver","lantern","repair_supplies","path_repaired"]:
		IslandStory.advance(game,action)
	check(IslandJourney.next(game).place=="Moment:Cottage","Ren has a scent to follow")
	game.cooldowns.clear()
	IslandMoments.complete(game,"Cottage")
	IslandStory.advance(game,"lens_polished")
	IslandStory.advance(game,"beacon_checked")
	check(IslandJourney.next(game).place=="Moment:Lighthouse","Bring the picnic friends to the beacon")
	game.cooldowns.clear()
	IslandMoments.complete(game,"Lighthouse")
	check(IslandJourney.next(game).place=="Festival:Lanterns","Restoration leads to the lantern walk")
	IslandFestivals.begin(game,"Picnic")
	for step in 3: IslandFestivals.advance(game,"Picnic",step)
	game.last_stage="Growing puppy"
	check(IslandJourney.available_season(game)=="","Puppies can attend without hosting")
	game.last_stage="Adult"
	check(IslandJourney.next(game).place=="Fairground","The first hosting offer follows the reunion and second festival")
	var base=game.life.duplicate(true)
	check(IslandJourney.start_hosting(game) and not IslandJourney.start_hosting(game),"Hosting starts once")
	for season in IslandJourney.SEASONS:
		game.life=base.duplicate(true)
		game.life.adventure.hosting=season
		game.life.festivals=IslandFestivals.fresh()
		game.life.festivals.Tidy.visits=1
		game.life.festivals.Picnic.visits=1
		game.needs.Energy=85
		var steps=IslandJourney.SEASONS[season]
		IslandAdventure.record_task(game,steps[1])
		check(game.life.adventure.host_step==0,"Out of order actions leave the story alone")
		prepare(game,steps[0])
		check(game.life.adventure.host_step==1 and IslandJourney.project(game).place==IslandJourney.ACTIONS[steps[1]][2],"Next task is playable in "+season)
		game.life.day="2020-01-01"
		check(game.save_game(),"Hosting progress saves")
		game.life=IslandLife.fresh()
		game.load_game()
		IslandLife.refresh_day(game)
		check(game.life.adventure.hosting==season and game.life.adventure.host_step==1,"Progress survives relaunch and calendar changes")
		prepare(game,steps[1])
		var id=steps[2]
		game.life.festivals[id].claimed=IslandLife.today()
		check(IslandJourney.next(game).place=="Life:Events" and game.life.adventure.host_step==2,"Already played today, keep the plans without a loop")
		game.life.festivals[id].claimed=""
		check(IslandJourney.next(game).place=="Festival:"+id,"Host the correct gathering")
		IslandFestivals.begin(game,id)
		for step in 3: IslandFestivals.advance(game,id,step)
		check(game.life.adventure.hosting=="" and game.life.picture_pages.has(season),"Hosted event earns a picture")
		if not game.life.picture_pages.has(season): continue
		var page=game.life.picture_pages[season]
		check(page.name=="Sora" and IslandLife.valid(game.life),"Keep the original name on the page")
		var strip=load("res://scripts/memory_strip.gd").new()
		root.add_child(strip)
		strip.illustrate(season,page)
		check(strip.get_child_count()==2,"Both panels draw for "+season)
		strip.queue_free()
		check(not IslandFestivals.advance(game,id,2).ok and IslandJourney.finish_hosting(game,id)=="","Double taps cannot duplicate the memory")
		if season==Art.season(): check(not IslandJourney.start_hosting(game),"Only one page for the current season")
	game.life=base
	game.life.delivery.recipient="Leah"
	check(IslandJourney.next(game).place=="Vet Clinic","Finish the parcel before starting a new story")
	IslandLife.deliver_parcel(game,"Vet Clinic")
	game.points=20
	game.life.surprises.door_intro=true
	check(IslandSurprises.offer(game) and game.life.surprises.buddy=="Pippin" and "Owen" in IslandSurprises.info(game).text,"Owen and Pippin remember the delivery")
	game.life.surprises=IslandSurprises.fresh()
	game.clinic_checkup()
	check(game.life.memories.has("water_stop"),"Leah remembers the checkup")
	var main=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.show_page("Fairground")
	await process_frame
	var hub=main.body.get_child(0)
	hub.host_gathering()
	await process_frame
	check(main.page=="Life:Daily","Starting at the gate opens one playable task")
	main.show_page("Home")
	check(main.daily_button.text==IslandJourney.project(game).title,"Home refreshes when returning from a story")
	game.life.adventure.hosting="winter"
	game.life.adventure.host_step=0
	game.life.connections.recall_day=""
	game.reduce_motion=false
	var dog=main.habitat.puppy
	dog.expression_time=0
	dog.action_item_time=0
	check(main.dog_invitation.show_story_cue() and dog.expression_kind=="Offer ball","The puppy brings a ball to start winter preparations")
	dog.show_expression()
	dog.update_action_item(0)
	check(dog.action_item.visible and dog.contact_frame==7,"Ball is held in the mouth")
	check(not main.dog_invitation.show_story_cue(),"Story hints only once per day")
	game.life.adventure.host_step=2
	game.life.connections.recall_day=""
	dog.expression_time=0
	check(main.dog_invitation.show_story_cue() and dog.action_item_kind=="Memory","Lantern hints at the finale")
	main.show_page("Journal")
	await process_frame
	main.queue_free()
	await process_frame
	print("Island journey: ","PASS" if failures==0 else "FAIL")
	quit(1 if failures else 0)
