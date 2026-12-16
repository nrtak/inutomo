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
	game.storage_path = "user://start_menu_test.json"
	game.intro_seen = false
	game.name_chosen = false
	game.pending_stage = ""
	game.points = 0
	game.active_seconds = 0
	game.breed = GrowthRoutes.PLAYER_BREED
	game.resting = false
	check(ProjectSettings.get_setting("application/run/main_scene")=="res://scenes/launch.tscn","App launches through the saved-game entry screen")
	change_scene_to_file("res://scenes/launch.tscn")
	await process_frame
	await process_frame
	await process_frame
	for unused in ["backgrounds/shop_portrait.png","backgrounds/club_portrait.webp","backgrounds/island_anime_connected.png","puppies/toy_poodle_bare_anime.png","characters/nora_floor.webp"]:
		check(not ResourceLoader.has_cached("res://assets/manga/"+unused),"First launch leaves unused artwork unloaded: "+unused)
	var menu = current_scene
	check(menu.scene_file_path=="res://scenes/start_menu.tscn","New players still begin with the title and name picker")
	await process_frame
	check(menu.start_button.text == "Start Adventure", "First visit offers Start Adventure")
	var phone=SubViewport.new()
	root.add_child(phone)
	UI.safe_override={"left":20,"right":20,"top":112,"bottom":60}
	var title=load("res://scenes/start_menu.tscn").instantiate()
	phone.add_child(title)
	for dimensions in [Vector2i(720,1560),Vector2i(720,1280)]:
		phone.size=dimensions
		for frame in 4: await process_frame
		var dog=title.puppy.get_rect()
		check(dog.size.y>300 and absf(dog.get_center().x-dimensions.x*.5)<1,"The title puppy is centered on the terrace")
		check(title.title.get_rect().end.y<dog.position.y and dog.end.y<title.controls.position.y and title.controls.get_rect().end.y<=dimensions.y-59,"The portrait welcome leaves space for the puppy and home indicator")
	UI.safe_override={}
	phone.queue_free()
	await process_frame
	var energy: float = game.needs.Energy
	await create_timer(0.2).timeout
	check(game.needs.Energy == energy, "Needs pause while viewing the menu")
	menu.show_guide()
	check(is_instance_valid(menu.guide_overlay), "How to Play opens")
	menu.close_guide()
	menu.enter_game()
	check(is_instance_valid(menu.name_overlay), "First adventure asks for a puppy name")
	menu.name_input.text = "Sora"
	menu.confirm_name()
	check(game.puppy_name == "Sora" and game.name_chosen, "Chosen name is applied before Nora welcomes the player")
	await process_frame
	await process_frame
	check(current_scene.scene_file_path == "res://scenes/main.tscn", "Start opens Home")
	check(is_instance_valid(current_scene.intro_overlay), "First visit opens Nora's welcome")
	energy = game.needs.Energy
	await create_timer(0.2).timeout
	check(game.needs.Energy == energy, "Needs pause during Nora's welcome")
	for step in 4:
		check(current_scene.intro_step == step, "Welcome pages advance in order")
		if step==1:
			check("Sora" in current_scene.intro_text.text and "Shiba Inu" in current_scene.intro_text.text,"Nora introduces the named Shiba on the first visit")
			var sprite=current_scene.habitat.puppy.sprite
			var tap=InputEventMouseButton.new()
			tap.button_index=MOUSE_BUTTON_LEFT
			tap.position=sprite.to_global(sprite.get_rect().get_center())
			tap.pressed=true
			root.push_input(tap,true)
			tap.pressed=false
			root.push_input(tap,true)
			check(current_scene.intro_step==2 and current_scene.habitat.puppy.reaction_kind=="Pet" and not game.is_processing(),"A pat during the introduction shows affection while needs remain paused")
			if current_scene.intro_step==2: continue
		current_scene.advance_intro()
	check(game.intro_seen, "Welcome completes only after the last page")
	check("Sora" in game.journal[0] and game.points==0,"The first pat saves a named memory without speeding up growth")
	check(not is_instance_valid(current_scene.intro_overlay), "Welcome closes")
	check(game.is_processing(), "Needs resume after welcome")
	var puppy = current_scene.habitat.puppy
	game.breed = GrowthRoutes.PLAYER_BREED
	game.resting = false
	puppy._process(0)
	check(puppy.napping and puppy.sprite.texture == Art.dog_pose("Shiba Inu",true), "Starting puppy begins asleep")
	var nap_position: Vector2 = puppy.position
	var sleeping_frames = 0
	for tick in 1200:
		puppy._process(0.1)
		if puppy.napping:
			sleeping_frames += 1
	check(sleeping_frames > 900, "Baby puppy sleeps most of the time")
	check(puppy.position.distance_to(nap_position) < 100, "Baby puppy stays near its nap spot")
	puppy.react_to_care("Feed")
	for frame in 1200:
		puppy._process(1.0 / 60)
		if puppy.pending_decor_action == "":
			break
	puppy._process(0.1)
	check(not puppy.napping and puppy.reaction_kind=="Feed", "Care briefly wakes the puppy for its meal")
	puppy._process(3.3)
	check(is_equal_approx(puppy.sprite.region_rect.size.y * puppy.base_scale, lerpf(180, 280, game.growth_fraction())), "Baby puppy is much smaller than an adult")
	puppy.controlled = true
	puppy.nap_remaining = 60
	puppy.reaction_time = 0
	puppy.target = puppy.position + Vector2(100, 0)
	var outing_position: Vector2 = puppy.position
	puppy._process(0.5)
	check(not puppy.napping and puppy.position.x > outing_position.x, "Selected outings keep the puppy awake and mobile")
	puppy.controlled = false
	puppy.target = puppy.position
	puppy.settle_time = 0
	# This size check measures growth independently of the Home camera's headroom.
	puppy.home_interactions = false
	puppy.screen_width_limit=INF
	game.breed = "Shiba Inu"
	game.last_stage = "Adult"
	puppy._process(0.1)
	check(is_equal_approx(puppy.sprite.region_rect.size.y * puppy.base_scale, 320 * puppy.SITTING_HEIGHT_RATIO), "The idle adult sits at its adult scale")
	puppy.set_pose(false)
	check(is_equal_approx(puppy.sprite.region_rect.size.y * puppy.base_scale, 320), "Adult size stays unchanged")
	current_scene.show_intro()
	var memory_count=game.journal.size()
	check(current_scene.intro_step == 0, "Nora's reminder restarts at the beginning")
	for step in 4:
		current_scene.advance_intro()
	check(game.journal.size()==memory_count,"Replaying the guide never duplicates the first memory")
	game.last_growth_visit="2020-01-01"
	game.pending_stage=""
	game.fetches=0
	game.begin_growth_visit("2020-01-02")
	current_scene._process(0)
	await process_frame
	await process_frame
	check(not game.first_home_visit_today and is_instance_valid(current_scene.notice_overlay),"The first return of the day greets the player")
	var greeting=current_scene.notice_overlay
	game.begin_growth_visit("2020-01-02")
	current_scene._process(0)
	await process_frame
	check(game.home_greeted and current_scene.notice_overlay==greeting,"A same-day resume does not repeat the greeting")
	current_scene.show_page("Menu")
	await process_frame
	await process_frame
	check(current_scene.scene_file_path == "res://scenes/start_menu.tscn", "Menu button returns to title")
	check(current_scene.start_button.text == "Continue", "Returning players see Continue")
	current_scene.enter_game()
	await process_frame
	await process_frame
	check(not is_instance_valid(current_scene.intro_overlay), "Returning players skip the welcome")
	if is_instance_valid(current_scene.stage_overlay): current_scene.close_growth_moment()
	game.pending_stage = ""
	check(game.save_game(),"An ongoing game saves before relaunch")
	game.puppy_name = "Unsaved name"
	game.load_game()
	change_scene_to_file("res://scenes/launch.tscn")
	await process_frame
	await process_frame
	await process_frame
	check(current_scene.scene_file_path=="res://scenes/main.tscn" and current_scene.page=="Home","Relaunching an ongoing game skips the title and opens Home with the dog")
	check(game.puppy_name=="Sora" and not is_instance_valid(current_scene.intro_overlay) and game.is_processing(),"Direct launch preserves the saved dog and resumes gameplay: "+game.puppy_name+" intro="+str(is_instance_valid(current_scene.intro_overlay))+" processing="+str(game.is_processing())+" stage="+game.pending_stage)
	check(current_scene.menu_button.is_visible_in_tree(),"The in-game Menu button stays available after direct launch")
	current_scene.menu_button.pressed.emit()
	check(is_instance_valid(current_scene.navigation_overlay),"Menu still opens the navigation and settings panel")
	current_scene.close_navigation()
	current_scene.show_page("Menu")
	await process_frame
	await process_frame
	check(current_scene.scene_file_path=="res://scenes/start_menu.tscn","Choosing Title screen deliberately stays on the title without redirecting")
	game.pending_stage = "Adult"
	change_scene_to_file("res://scenes/launch.tscn")
	await process_frame
	await process_frame
	await process_frame
	await process_frame
	check(is_instance_valid(current_scene.stage_overlay) and not game.is_processing(),"Direct launch preserves a pending growth celebration and its pause")
	current_scene.stage_overlay.next_button.pressed.emit()
	current_scene.close_growth_moment()
	game.intro_seen = false
	game.name_chosen = true
	change_scene_to_file("res://scenes/launch.tscn")
	await process_frame
	await process_frame
	await process_frame
	check(current_scene.scene_file_path=="res://scenes/main.tscn" and is_instance_valid(current_scene.intro_overlay),"An interrupted first visit resumes Nora's welcome without repeating the start menu")
	current_scene.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(game.storage_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(game.storage_path + suffix))
	print("Start menu checks: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
