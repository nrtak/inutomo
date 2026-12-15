extends SceneTree
var failures=0
func _initialize(): call_deferred("run")
func check(value: bool,message: String):
	if not value:
		push_error(message)
		failures+=1
func settle():
	for frame in 8: await process_frame
func close_conversation(main):
	main.resident_overlay.find_children("*","Button",true,false)[0].pressed.emit()
func run():
	var game=root.get_node("Game")
	game.set_process(false)
	game.storage_path="user://ui_polish_checks.json"
	game.life=IslandLife.fresh()
	game.health=PuppyHealth.fresh()
	game.intro_seen=true
	game.name_chosen=true
	game.home_greeted=true
	game.pending_stage=""
	game.resting=false
	game.breed="Puppy"
	game.points=0
	game.active_seconds=0
	game.paused_at=0
	game.cooldowns.clear()
	game.set_reduce_motion(false,false)
	var view=SubViewport.new()
	view.size=Vector2i(1558,720)
	root.add_child(view)
	var main=load("res://scenes/main.tscn").instantiate()
	view.add_child(main)
	for dimensions in [Vector2i(1152,648),Vector2i(1558,720),Vector2i(720,1558)]:
		view.size=dimensions
		UI.safe_override={"left":20 if dimensions.y>dimensions.x else 105,"right":20 if dimensions.y>dimensions.x else 105,"top":60 if dimensions.y>dimensions.x else 20,"bottom":45 if dimensions.y>dimensions.x else 25}
		main.show_page("Home")
		await settle()
		var icons=main.needs_card.find_children("*","Button",true,false)
		if dimensions.y>dimensions.x:
			check(icons[0].get_parent()==main.meters.Hunger and icons[0].accessibility_name=="Fullness details","The food meter has a spoken label for Fullness")
			check(icons[1].get_parent()==main.meters.Happiness and icons[1].size.y>=40,"Care details are available by tapping the bar")
		else:
			check(icons[1].icon==UI.care_icon("Happiness") and UI.CARE_ICONS.Happiness=="heart","The game and widget share a clear heart for happiness")
		for key in main.meter_labels:
			var value=main.meter_labels[key]
			check(is_equal_approx(value.get_global_rect().end.x,value.get_parent().get_global_rect().end.x),"Need values align with the right edge of their own row")
		main.open_navigation()
		await settle()
		var buttons=main.navigation_overlay.find_children("*","Button",true,false)
		var title_button: Button
		for button in buttons:
			if button.text=="Title screen": title_button=button
		check(title_button!=null and title_button.size.y<90,"Title screen is a secondary menu action")
		check(title_button.get_parent() is BoxContainer,"Leaving the game is separated from the main menu pictures")
		main.close_navigation()
		for location in ["Puppy Club","Park","Beach","Shop","Vet Clinic","Harbor","Keeper’s Cottage"]:
			main.show_page(location)
			await settle()
			var hub=main.body.get_child(0)
			check(hub.talk_button.is_visible_in_tree(),"Conversation is discoverable in both orientations: "+location)
			var bounds=hub.talk_button.get_global_rect()
			check(Rect2(Vector2.ZERO,Vector2(dimensions)).encloses(bounds) and (not hub.portrait_dock or not hub.beach_scroll.get_global_rect().intersects(bounds)),"The welcome Talk action fits beside the activity cards: "+location+" "+str(dimensions))
			var style=hub.talk_button.get_theme_stylebox("normal") as StyleBoxFlat
			check(style.bg_color==(BeachStyle.PAPER if hub.portrait_dock else Color("e7dff2")),"Talking uses a paper marker on phones")
			hub.talk_button.pressed.emit()
			check(is_instance_valid(main.resident_overlay),"The Talk action opens the current resident")
			close_conversation(main)
			await process_frame
		for kind in ["Fetch","Walk"]:
			main.show_page("Park" if kind=="Fetch" else "Beach")
			main.start_activity(kind)
			await settle()
			for control in [main.back_button,main.needs_card,main.menu_button]:
				var bounds=control.get_global_rect()
				check(bounds.end.x<=dimensions.x-UI.safe_insets().right+1,"Active outing header remains inside the phone safe area: "+kind+" "+str(dimensions))
			main.show_page("Home")
	main.show_page("Shop")
	main.browse_shop("Food")
	check(main.back_button.text=="‹ Back to Shop","Shop browsing says exactly where Back will go")
	main.go_back()
	check(main.page=="Shop","The Back label matches the actual destination")
	main.show_page("Home")
	var action=main.action_buttons.Feed
	UI.press_feedback(action,.97)
	await create_timer(.12).timeout
	check(action.self_modulate.v<1 and action.scale==Vector2.ONE,"An enabled button provides a gentle press response")
	action.mouse_exited.emit()
	await create_timer(.12).timeout
	check(is_equal_approx(action.self_modulate.v,1) and action.scale==Vector2.ONE,"A canceled press cannot leave a button shrunk")
	UI.press_feedback(action,.97)
	action.hide()
	check(is_equal_approx(action.self_modulate.v,1) and action.scale==Vector2.ONE,"A hidden button resets an interrupted press")
	action.show()
	game.set_reduce_motion(true,false)
	UI.press_feedback(action,.97)
	check(is_equal_approx(action.self_modulate.v,1) and action.scale==Vector2.ONE,"Reduce Motion disables button scaling")
	main.visit("Beach")
	check(main.arrival_overlay==null,"Reduce Motion skips the arrival wash")
	game.set_reduce_motion(false,false)
	main.visit("Home")
	var wash=main.arrival_overlay.get_child(0)
	check(wash.color.a<=.16 and wash.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Arrival never hides the scenery or blocks touches")
	await create_timer(.3).timeout
	check(not is_instance_valid(main.arrival_overlay),"Arrival finishes promptly")
	await check_home_care(main,game)
	await check_list_returns(main,game,view)
	main.queue_free()
	view.queue_free()
	UI.safe_override.clear()
	await process_frame
	print("UI polish checks: ","PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)

func check_list_returns(main,game,view):
	view.size=Vector2i(720,960)
	game.life=IslandLife.fresh()
	game.set_process(false)
	game.health=PuppyHealth.fresh()
	game.resting=false
	main.show_page("Life:Friends")
	await settle()
	var browser=main.body.get_child(0)
	var scroll=browser.content.get_parent()
	scroll.ensure_control_visible(browser.content.get_node("Owen"))
	check(scroll.scroll_vertical>0,"Owen can be reached by scrolling on a short phone")
	browser.friend_conversation("Owen",Art.OWEN,true)
	close_conversation(main)
	await settle()
	var owen=browser.content.get_node("Owen")
	check(browser.content.get_parent().get_global_rect().encloses(owen.get_global_rect()),"Owen stays visible when accepting his favor moves his row")
	owen.find_children("*","Button",true,false)[1].pressed.emit()
	check(main.back_target()=="Life:Friends","A favor trip has a direct return to Friends")
	game.finish_activity("Walk")
	main.show_page("Beach")
	var greeting=main.world_host.get_node("LocationGreeting")
	check("sandy paws" in greeting.text,"Kai greets a completed walk in the beach arrival bubble")
	main.go_back()
	await settle()
	browser=main.body.get_child(0)
	check(main.page=="Life:Friends" and browser.content.get_parent().get_global_rect().encloses(browser.content.get_node("Owen").get_global_rect()),"Back restores the neighbor after the reward becomes available")
	main.show_page("Shop")
	main.browse_shop("Accessories")
	await settle()
	var shop=main.body.get_child(0)
	shop.shelf_scroll.scroll_vertical=10000
	var offset: int=shop.shelf_scroll.scroll_vertical
	check(offset>0,"The style shelf scrolls on a short phone")
	var item=shop.list.get_child(-1)
	shop.show_details(str(item.name))
	shop.close_details()
	main.go_back()
	main.browse_shop("Food")
	await settle()
	check(main.body.get_child(0).shelf_scroll.scroll_vertical==0,"A new shelf starts at its own first item")
	main.go_back()
	main.browse_shop("Accessories")
	await settle()
	shop=main.body.get_child(0)
	check(absi(shop.shelf_scroll.scroll_vertical-offset)<=1,"Reopening a shelf restores the product's position")

func check_home_care(main,game):
	game.life=IslandLife.fresh()
	game.life.surprises.day=IslandLife.today()
	game.needs.Hunger=55.0
	game.needs.Energy=80.0
	game.cooldowns.clear()
	main.show_page("Home")
	await settle()
	var dog=main.habitat.puppy
	dog.set_process(false)
	dog.wake_briefly()
	main._update_needs()
	main.home_action("Feed")
	check(game.needs.Hunger>55 and main.meters.Hunger.value==55,"Feeding saves the meal and holds its display until the first bite")
	for frame in 480:
		dog._process(1.0/60)
		main.update_home_care_feedback()
		if not dog.waiting_for_bite(): break
	await create_timer(.45).timeout
	check(main.meters.Hunger.value==game.needs.Hunger and dog.reaction_kind=="Feed","The first bite catches the displayed Hunger up to the saved value")
	main.home_action("Rest")
	dog._process(.1)
	main.update_home_care_feedback()
	check(main.rest_button.get_meta("caption").text=="Settling…","Rest shows the transition while the puppy curls up")
	for frame in 360:
		dog._process(1.0/60)
		if not dog.settling_for_rest: break
	main.update_home_care_feedback()
	check(main.rest_button.get_meta("caption").text=="Wake" and dog.sprite.texture==Art.dog_pose(game.breed,true),"Wake appears alongside the sleeping artwork")
	main.home_action("Rest")
	dog.reaction_time=0
	if is_instance_valid(main.notice_overlay):
		await main.notice_overlay.tree_exited
		await process_frame
	game.set_process(true)
	var invites=main.dog_invitation
	invites.set_process(false)
	IslandWeather.preview="Light rain"
	invites._process(13)
	var ball=main.habitat.get_node_or_null("RainBall")
	check(ball!=null,"An idle dog offers the indoor ball on a rainy day")
	if ball:
		for frame in 300:
			dog._process(1.0/60)
			ball._process(1.0/60)
			if ball.delivered: break
		check(ball.delivered and not dog.returning_ball,"The dog carries and sets down the ball before inviting a tap")
		check(IslandMoments.normalized(game.life.moments).rain_ball_day==IslandLife.today(),"A delivered invitation survives saving")
		ball._process(10.1)
		await process_frame
		invites._process(13)
		check(main.page=="Home" and not is_instance_valid(invites.rain_ball),"Ignoring the ball leaves Home playable and the offer rests for today")
		game.life.moments.rain_ball_day=""
		dog.expression_time=0
		invites._process(13)
		ball=invites.rain_ball
		if not is_instance_valid(ball):
			check(false,"Another rainy day can offer a fresh game")
			return
		for frame in 300:
			dog._process(1.0/60)
			ball._process(1.0/60)
			if ball.delivered: break
		ball.pressed.emit()
		check(main.page=="Moment:Home" and main.world_host.get_node("IslandMomentView").phase=="outbound","Tapping starts the indoor roll in one step")
	IslandWeather.preview=""
