extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if DisplayServer.get_name()=="headless":
		print("Screenshot capture skipped. Run with a graphics display to render the game.")
		quit()
		return
	var game = root.get_node("Game")
	game.set_process(false)
	game.storage_path = "user://visual_test.json"
	game.intro_seen = true
	if "--review" in OS.get_cmdline_user_args():
		await review(game)
		return
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for page in ["Home", "Island", "Journal", "My Dogs", "Fetch", "Walk", "Nora"]:
		if page in ["Fetch", "Walk"]:
			main.start_activity(page)
		elif page == "Nora":
			main.show_page("Home")
			main.show_intro()
		else:
			main.show_page(page)
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		var image = root.get_texture().get_image()
		DirAccess.make_dir_recursive_absolute("res://build/screenshots")
		image.save_png("res://build/screenshots/" + page.replace(" ", "_") + ".png")
	# Let the audio driver release the looping waves before the capture process exits.
	root.get_node("Sound")._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await create_timer(0.5).timeout
	quit()

# Run with --script res://tests/visual.gd -- --review, using a dedicated test profile.
# Pair the two phone sizes and four stages with the eight lighting periods.
# The three weather conditions rotate across locations and time slots.
const REVIEW = "res://build/portrait-review/"
var phone=SubViewport.new()
var gallery=""
var failures=0
var count=0
var last_capture_ms=0

# A script error in the capture coroutine can otherwise leave a hidden renderer
# running indefinitely. Abort stalled reviews even if a frame never arrives.
func _process(_delta: float) -> bool:
	if last_capture_ms>0 and Time.get_ticks_msec()-last_capture_ms>60000:
		push_error("Portrait review stalled after %d captures" % count)
		quit(1)
	return false

func verify(ok: bool, context: String) -> void:
	if ok: return
	failures+=1
	push_error(context)

func capture(label: String) -> void:
	for frame in 4: await process_frame
	await RenderingServer.frame_post_draw
	var image=phone.get_texture().get_image()
	var file="%03d.png" % count
	verify(image.save_png(REVIEW+file)==OK,"Could not save "+label)
	verify(image.get_pixelv(image.get_size()/2).a>.95,"Transparent center in "+label)
	gallery+="<figure><img loading='lazy' src='%s'><figcaption>%s</figcaption></figure>" % [file,label.xml_escape()]
	count+=1
	last_capture_ms=Time.get_ticks_msec()

func review(game) -> void:
	last_capture_ms=maxi(1,Time.get_ticks_msec())
	DirAccess.make_dir_recursive_absolute(REVIEW)
	gallery="""<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width">
	<title>Puppy Island • Portrait review</title><style>
	body{background:#fff7ea;color:#204c49;font:16px system-ui;margin:3vw}
	main{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,240px),1fr));gap:16px}
	h2{grid-column:1/-1}figure{margin:0}img{width:100%;border-radius:16px}figcaption{margin-top:6px}
	</style><h1>Puppy Island</h1><main>"""
	var light=root.get_node("Daylight")
	light.set_process(false)
	phone.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	phone.size_2d_override_stretch=true
	root.add_child(phone)
	game.name_chosen=true
	game.home_greeted=true
	game.pending_stage=""
	game.resting=false
	game.breed="Shiba Inu"
	game.puppy_name="Mochi"
	game.health=PuppyHealth.fresh()
	game.life=IslandLife.fresh()
	for flag in IslandStory.FLAGS: game.life.story[flag]=true
	game.life.festivals.Picnic.visits=1
	game.life.festivals.Run.visits=1
	game.life.surprises.day=IslandLife.today()
	game.life.surprises.found_basket=true
	game.life.welcome_day.merge({"started":true,"lesson":true,"momo":true,"treats":true,"beach":true},true)
	game.needs.Energy=85
	game.cooldowns.clear()
	verify(game.save_game(),"Review profile must pass save validation")
	var main=load("res://scenes/main.tscn").instantiate()
	var slot=0
	for dims in [Vector2i(360,640),Vector2i(430,932)]:
		phone.size=dims
		phone.size_2d_override=Vector2i(720,roundi(720.0*dims.y/dims.x))
		UI.safe_override={"left":20,"right":20,"top":120 if dims.y>800 else 46,"bottom":58}
		if not main.is_inside_tree(): phone.add_child(main)
		for age in game.STAGE_NAMES.size():
			game.last_stage=game.STAGE_NAMES[age]
			game.points=game.STAGE_POINTS[age]
			game.active_seconds=game.STAGE_SECONDS[age]
			light.apply_minute(light.PERIODS[slot].start,true)
			var context="%d × %d · %s · %s" % [dims.x,dims.y,game.last_stage,light.current_period]
			gallery+="<h2>"+context+"</h2>"
			var i=0
			for location in main.LOCATION_PAGES:
				IslandWeather.preview=IslandWeather.TYPES[(slot+i)%IslandWeather.TYPES.size()]
				light.refresh_weather(true)
				i+=1
				main.show_page(location)
				var label=location+" · "+IslandWeather.preview
				await capture(label)
				var greeting=main.world_host.get_node("LocationGreeting")
				var actor=main.habitat.clinic_station if location=="Vet Clinic" else greeting.get_child(0)
				var dog=main.habitat.puppy
				var feet=dog.global_position
				var height=dog.pose_height()*dog.global_scale.y
				var bounds=actor.get_global_rect()
				main.show_resident(null,greeting.character_name,"","What a day, Mochi! Come and see what we found on our walk.")
				await create_timer(.18).timeout
				await capture(label+" · Chat")
				var bubble=main.resident_overlay.get_node("ConversationText").get_global_rect()
				var frame=Rect2(Vector2.ZERO,Vector2(phone.size_2d_override)).grow(1)
				verify(frame.encloses(bubble) and not bubble.intersects(UI.speaker_face(actor,bounds)),context+" • "+label+" bubble")
				var pointer=main.resident_overlay.get_node("ConversationText").tail
				verify(not UI.speaker_face(actor,bounds).has_point(pointer.to_global(pointer.polygon[1])),context+" • "+label+" pointer over face")
				verify(frame.encloses(dog.sprite.get_global_transform()*dog.sprite.get_rect()),context+" • "+label+" paws")
				verify(bounds.is_equal_approx(actor.get_global_rect()) and feet.is_equal_approx(dog.global_position) and is_equal_approx(height,dog.pose_height()*dog.global_scale.y),context+" • "+label+" changed framing")
				main.release_resident.call()
			slot+=1
		gallery+="<h2>Activities · %d × %d</h2>" % [dims.x,dims.y]
		IslandWeather.preview="Sunny"
		light.apply_minute(700,true)
		light.refresh_weather(true)
		var pages=["Home","Island","Tug","Scent Trail","Life:Training","Life:Playdate","Life:Welcome Day","Life:Beach Activities","Fetch","Walk"]
		for kind in IslandMoments.PLACES: pages.append("Moment:"+kind)
		for event in IslandFestivals.EVENTS: pages.append("Festival:"+event)
		for page in pages:
			if page in ["Fetch","Walk"]: main.start_activity(page)
			else: main.show_page(page)
			await capture(page)
			verify(main.page==page,"Cannot open "+page)
			verify(game.save_error.is_empty(),"Unexpected save warning on "+page)
			if page=="Moment:Home":
				main.world_host.get_node("IslandMomentView").start_hand_game()
				await capture("Which hand?")
			if page=="Life:Beach Activities":
				for mode in ["Cleanup","Sand Fetch"]:
					main.body.get_child(0).choose_beach(mode)
					await capture(mode)
			if page=="Home":
				var dog=main.habitat.puppy
				dog.set_process(false)
				for action in ["Feed","Care"]:
					dog.react_to_care(action)
					dog.position=dog.target
					dog._process(.01)
					for beat in 3:
						dog._process([.7,.79,.91][beat] if action=="Feed" else .8)
						if action=="Feed":
							main.habitat.update_bowl()
							var eaten=main.habitat.last_bite
							verify(absf(eaten-[0.,.5,1.][beat])<.08,"Meal progress at sample "+str(beat+1))
							if beat>0:
								verify(main.habitat.decor_sprites.Feed.material.get_shader_parameter("eaten")==eaten,"Dish shows the current bite")
						await capture(action+" · "+str(beat+1))
				dog.set_process(true)
	var report=FileAccess.open(REVIEW+"index.html",FileAccess.WRITE)
	if not report:
		push_error("Cannot write the portrait review report")
		quit(1)
		return
	report.store_string(gallery+"</main>")
	report.close()
	phone.queue_free()
	root.get_node("Sound")._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await create_timer(3.8).timeout
	print("Reviewed %d portraits, %d failures" % [count,failures])
	quit(1 if failures else 0)
