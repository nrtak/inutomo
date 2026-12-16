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
	game.set_process(false)
	game.resting = false
	game.points = 0
	game.active_seconds = 0
	for breed in GrowthRoutes.BREEDS:
		game.breed = breed
		var puppy = load("res://scripts/puppy.gd").new()
		root.add_child(puppy)
		puppy.set_process(false)
		puppy.controlled = true
		check(puppy.walk_frames.size() == 8, breed + " has eight walk phases")
		var phase_regions = []
		for frame in 8:
			puppy.stride_distance = (float(frame) / 8 + 0.01) * puppy.stride_length()
			puppy.set_walk_pose()
			phase_regions.append(puppy.sprite.region_rect)
			check(is_zero_approx(puppy.sprite.offset.y + puppy.sprite.region_rect.size.y * 0.5), "Paws align with the ground")
		check(phase_regions[0] != phase_regions[1] and phase_regions[1] != phase_regions[2], "Travel advances paw poses")
		for fps in [30, 60, 120]:
			puppy.position = Vector2(500, 550)
			puppy.target = Vector2(620, 550)
			puppy.move_speed = 0
			puppy.stride_distance = 0
			for frame in fps * 3:
				puppy._process(1.0 / fps)
			check(puppy.position.distance_to(puppy.target) <= 1, "Dog stops at its destination at %d FPS" % fps)
			check(puppy.move_speed == 0 and puppy.sprite.texture == Art.walk_sheet(breed), "Paw animation stops when travel stops")
		puppy.target = puppy.position - Vector2(100, 0)
		puppy._process(0.1)
		check(puppy.sprite.flip_h, "Dog faces its direction of travel")
		puppy.queue_free()
	check_shiba_scale(game)
	await process_frame
	print("Gait checks: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)

func check_shiba_scale(game) -> void:
	game.breed="Shiba Inu"
	game.items.CoralBandana=1
	var dog=load("res://scripts/puppy.gd").new()
	root.add_child(dog)
	dog.set_process(false)
	dog.home_interactions=true
	dog.home_headroom=350
	dog.fetch_running=true
	dog.scale=Vector2.ONE*1.2
	dog.include_actor_scale_in_width_limit=true
	for accessory in ["","CoralBandana"]:
		game.life.accessory=accessory
		dog.prepare_walk_frames()
		var outfit="bare" if accessory.is_empty() else "dressed"
		var walk=(Art.WALK_DATA if accessory.is_empty() else Art.DRESSED_WALK_DATA)[game.breed]
		for width in [120.0,INF]:
			dog.screen_width_limit=width
			dog.position.y=dog.bounds.position.y
			dog.set_pose(false)
			var standing_height=dog.sprite.region_rect.size.y*dog.sprite.scale.y
			for pose in ["Tilt","Greet","Stretch","Sniff","Bow"]:
				dog.show_reaction_pose(pose)
				var expected=standing_height
				if pose=="Sniff": expected *= .95 if game.breed=="Shiba Inu" else .68
				elif pose=="Bow": expected *= .95 if game.breed=="Shiba Inu" else .82
				else: expected *= dog.visible_size.y / Art.expression_texture(game.breed,"Tilt",not accessory.is_empty()).get_height()
				check(is_equal_approx(dog.visible_size.y*dog.sprite.scale.y,expected),"Idle expressions use the walking scale at every phone width: "+pose)
			for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2(.4,1),Vector2(-.4,-1)]:
				dog.motion_velocity=direction
				dog.sprite.flip_h=direction.x<0
				dog.position.y=dog.bounds.end.y
				for frame in 8:
					dog.stride_distance=(frame+.1)*dog.stride_length()/8
					dog.set_walk_pose()
					var sheet_height=walk.height if dog.run_view=="side" else Art.RUN_DATA[game.breed][outfit][dog.run_view].height
					if dog.trot_sheet!=null and dog.sprite.texture==dog.trot_sheet: sheet_height=dog.TROT_HEIGHT
					if dog.run_view=="side" and game.breed=="Shiba Inu" and not game.reduce_motion:
						var cell=dog.trot_sheet.get_size()/Vector2(4,4)
						var expected=Vector2(frame%4,floori(frame/4.0)+(2 if not accessory.is_empty() else 0))
						check(dog.sprite.texture==dog.trot_sheet and dog.sprite.region_rect.position==expected*cell,"A side-on fetch stride advances through its eight outfit-matched drawings")
					check(is_equal_approx(dog.sprite.scale.y*sheet_height,standing_height),"Turning or changing floor position keeps the Shiba's scale")
					check(dog.sprite.scale.is_equal_approx(Vector2.ONE*dog.sprite.scale.y),"A turn preserves the drawing's proportions")
					check(dog.sprite.region_rect.size.x*dog.sprite.scale.x*dog.scale.x<=width+.01,"Every stride fits the available width")
			dog.returning_ball=true
			dog.set_walk_pose()
			check(is_equal_approx(dog.sprite.scale.y*dog.CONTACT_GROUND_HEIGHT,standing_height),"Picking up the ball keeps the running dog's scale")
			dog.returning_ball=false
	dog.presentation_style="Beach"
	dog.location_portrait=true
	dog.offers_fetch=true
	dog.set_pose(false)
	var portrait_height=dog.sprite.region_rect.size.y*dog.sprite.scale.y
	dog.arrival_frame=8
	dog._animate(0)
	check(is_equal_approx(dog.sprite.scale.y*dog.CONTACT_GROUND_HEIGHT,portrait_height),"Park greeting and standing dog share one scale")
	dog.queue_free()
