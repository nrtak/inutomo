extends SceneTree

var failures=0

func _initialize():
	call_deferred("run")

func check(value: bool, message: String):
	if not value:
		push_error(message)
		failures+=1

func settle():
	for frame in 8: await process_frame

func run():
	var game=root.get_node("Game")
	game.storage_path="user://shop_visit_test.json"
	game.set_process(false)
	game.life=IslandLife.fresh()
	game.intro_seen=true
	game.name_chosen=true
	game.home_greeted=true
	game.pending_stage=""
	game.paused_at=0
	game.breed="Shiba Inu"
	game.items={}
	game.health=PuppyHealth.fresh()
	game.resting=false
	game.set_reduce_motion(false,false)
	game.needs={"Hunger":80,"Happiness":80,"Energy":90,"Cleanliness":85}
	var old: Dictionary=game.life.duplicate(true)
	old.erase("shop_toy")
	old.erase("toy_recall_day")
	check(IslandLife.valid(old) and IslandLife.normalized(old).shop_toy=="","Earlier saves gain an empty toy memory")

	var view=SubViewport.new()
	view.size=Vector2i(720,1120)
	root.add_child(view)
	var main=load("res://scenes/main.tscn").instantiate()
	view.add_child(main)
	main.show_page("Shop")
	main.browse_shop("Toys")
	await settle()
	var shelf=main.body.get_child(0)
	game.coins=0
	shelf.perform("TugRope")
	check(not is_instance_valid(shelf.toy_greeting) and game.life.shop_toy=="","A declined purchase never shows a handoff")
	game.coins=100
	shelf.show_details("TugRope")
	shelf.perform("TugRope")
	await settle()
	var visit=main.habitat.world.get_node("ShopToyVisit")
	visit.set_process(false)
	visit.elapsed=.65
	visit._process(0)
	check(visit.resident.frame_index==2,"June offers the toy from the bag")
	visit.elapsed=2.5
	visit._process(0)
	check(visit.texture==Goods.picture("TugRope") and visit.offset.y>0,"June offers the chosen shelf item")
	check(visit.visible and visit.dog.shop_grip and visit.dog.sprite.flip_h and visit.position.distance_to(visit.dog.fetch_muzzle())<1,"The Shiba lifts the rope by the muzzle")
	check(game.coins==72 and game.items.TugRope==1,"Presenting the toy charges once")
	visit.elapsed=4
	visit._process(0)
	await settle()
	check(shelf.detail_overlay.visible and shelf.detail_action.disabled and main.page=="Shop Goods","The purchase returns to the same item details")
	shelf.close_details()
	main.go_back()
	await settle()
	check(not main.habitat.world.has_node("ShopToyVisit"),"Returning from the shelf is still the same visit")
	main.show_page("Island")
	game.life.day=IslandLife.today()
	game.life.connections.recent_greetings.June="Feed"
	main.show_page("Shop")
	await settle()
	visit=main.habitat.world.get_node("ShopToyVisit")
	check(visit.recall and visit.toy=="TugRope" and game.life.toy_recall_day==IslandLife.today(),"June and the dog remember the purchased toy on a later visit")
	check(game.life.connections.recent_greetings.has("June"),"Toy recognition preserves June’s pending meal greeting")
	main.show_page("Island")
	main.show_page("Shop")
	await settle()
	check(not main.habitat.world.has_node("ShopToyVisit"),"Recognition does not repeat on every arrival")
	var greeting=main.world_host.get_node("LocationGreeting")
	check(greeting.text.contains("meal"),"June gives the saved greeting on the next visit")
	if main.size.y>main.size.x:
		check(game.life.connections.recent_greetings.has("June"),"A hidden arrival line stays available until conversation")
		greeting.talk.call()
		await settle()
		check(main.resident_overlay.get_node("ConversationText").content.get_child(0).message.contains("meal"),"June remembers the meal on the first tap")
		main.release_resident.call()
	check(not game.life.connections.recent_greetings.has("June"),"June only delivers the memory once")
	main.browse_shop("Toys")
	await settle()
	shelf=main.body.get_child(0)
	game.resting=true
	game.set_reduce_motion(true,false)
	shelf.perform("PlushToy")
	check(game.life.shop_toy=="PlushToy" and game.life.toy_recall_day==IslandLife.today(),"Buying a second toy updates the memory without resetting today's limit")
	await settle()
	visit=main.habitat.world.get_node("ShopToyVisit")
	visit._process(.1)
	check(visit.visible and not visit.dog.shop_grip and game.resting,"A resting dog receives a quiet delivery")
	shelf.continue_button.pressed.emit()
	await settle()
	check(shelf.get_child(0).visible and not main.habitat.world.has_node("ShopToyVisit"),"Keep browsing skips the scene cleanly")
	game.resting=false
	main.show_page("Vet Clinic")
	await settle()
	var clinic=main.body.get_child(0)
	check(clinic.primary_actions.get_child(0)==clinic.health_button and clinic.primary_actions.get_child(1)==clinic.groom_button,"Checkup and grooming lead the clinic")
	check(clinic.beach_scroll.get_global_rect().encloses(clinic.groom_button.get_global_rect()),"The complete first row fits a short phone")
	PuppyHealth.start(game,"Sore paw")
	PuppyHealth.checkup(game)
	await settle()
	check(clinic.health_button.text=="Free treatment" and clinic.feedback.get_parsed_text().contains("tender paw"),"Leah explains the new treatment action")
	check(clinic.beach_scroll.get_global_rect().encloses(clinic.health_button.get_global_rect()),"Diagnosis leaves the first row visible")
	check(main.back_button.text=="‹ Island" and main.back_target()=="Island","The compact Back label names its destination")
	main.queue_free()
	view.queue_free()
	await process_frame
	print("Shop visit and clinic presentation: ","PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
