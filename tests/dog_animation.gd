extends SceneTree

var failures = 0
func _initialize(): call_deferred("run")
func check(value: bool, message: String):
	if not value:
		push_error(message)
		failures += 1

func check_quiet_shiba(game) -> void:
	var stage = game.last_stage
	game.last_stage = "Adult"
	game.breed = "Shiba Inu"
	var dog = load("res://scripts/puppy.gd").new()
	root.add_child(dog)
	dog.set_process(false)
	var origin = dog.position
	dog.target = origin
	dog.sprite.flip_h=true
	dog._process(.1)
	check(dog.sprite.texture==Art.sitting_pose(false) and dog.sprite.flip_h and not dog.napping,"An awake Shiba sits facing the same way while waiting")
	for tick in 200: dog._process(.1)
	check(dog.position==origin and dog.target==origin,"An idle Shiba can stay put through the first twenty seconds")
	dog.home_interactions=true
	dog.home_headroom=0
	for tick in 1800:
		dog._process(.1)
	check(dog.position==origin and dog.target==origin,"A comfortable dog stays in place for three minutes at Home")
	dog.quiet_pose="Tail wag"
	dog.quiet_remaining=1.5
	dog._process(.1)
	check(dog.sprite.material==dog.wag_material and dog.wag_material.get_shader_parameter("wag_amount")>.1,"The tail moves during an idle wag")
	check(dog.sprite.texture==Art.sitting_pose(false) and dog.wag_material.get_shader_parameter("seated_wag") and dog.position==origin,"An idle wag keeps the seated dog in place")
	var standing_height=dog.sprite.get_rect().size.y*dog.sprite.scale.y
	dog.quiet_pose="Ear scratch"
	dog.quiet_remaining=dog.SCRATCH_BEAT*dog.SCRATCH_FRAMES.size()
	dog._process(.1)
	var first_paw=dog.sprite.region_rect
	dog.quiet_remaining=dog.SCRATCH_BEAT*5
	dog._process(.1)
	check(dog.sprite.texture==dog.scratch_sheet and dog.sprite.region_rect!=first_paw and dog.sprite.region_rect.position.y==0,"A bare-necked Shiba lifts its hind paw to scratch")
	check(dog.position==origin and dog.sprite.position==Vector2.ZERO and dog.sprite.get_rect().size.y*dog.sprite.scale.y<=standing_height,"The seated scratch keeps the dog grounded")
	game.items.CoralBandana=1
	game.life.accessory="CoralBandana"
	dog._process(.1)
	check(dog.sprite.region_rect.position.y>0 and dog.sprite.material==dog.style_material,"The scratch preserves the equipped bandana")
	game.life.accessory=""
	game.items.CoralBandana=0
	game.reduce_motion=true
	dog._process(.1)
	check(dog.quiet_remaining==0 and dog.sprite.texture==Art.sitting_pose(false),"Reduce Motion returns to a still, seated Shiba")
	game.items.CoralBandana=1
	game.life.accessory="CoralBandana"
	dog._process(.1)
	check(dog.sprite.texture==Art.sitting_pose(true) and dog.sprite.material==dog.style_material,"The resting sit uses the equipped bandana")
	game.life.accessory=""
	game.items.CoralBandana=0
	dog.request_move(origin+Vector2(48,0))
	dog._process(.1)
	check(dog.position!=origin and dog.sprite.texture==dog.walk_texture,"A floor tap gets a seated dog walking immediately")
	dog.request_move(origin)
	for tick in 45: dog._process(.1)
	check(dog.position.distance_to(origin)<=1 and dog.sprite.texture==Art.sitting_pose(false),"The dog sits again after reaching its destination")
	game.reduce_motion=false
	dog.quiet_pose="Ear scratch"
	dog.quiet_remaining=1
	dog.react_to_care("Pet")
	check(dog.quiet_remaining==0 and dog.reaction_kind=="Pet","A touch interrupts the scratch immediately")
	dog.reaction_time=0
	dog.home_interactions=false
	dog.quiet_pose="Lie down"
	dog.quiet_remaining=7
	dog.yawn_while_settled=true
	dog._process(.1)
	var down = dog.sprite.region_rect
	check(dog.sprite.texture==dog.QUIET_ART and not dog.napping,"Lying down is an awake, grounded posture")
	dog.quiet_remaining=3.2
	dog._process(.1)
	check(dog.sprite.region_rect!=down and dog.position==origin and dog.sprite.position==Vector2.ZERO,"The resting yawn changes the face at the same ground point")
	dog.react_to_care("Play")
	dog._process(.01)
	var start_x=dog.action_item.position.x
	var start_angle=dog.action_item.rotation
	dog._process(.25)
	var radius=dog.action_item.scale.x*dog.action_item.texture.get_width()*.5
	check(is_equal_approx((dog.action_item.position.x-start_x)/radius,dog.action_item.rotation-start_angle),"Quick play spins the ball in its direction of travel")
	dog._process(.74)
	check(dog.quiet_remaining==0 and dog.contact_frame==6 and dog.upper_lip.visible and dog.action_item.position.distance_to(dog.transform.affine_inverse()*dog.fetch_muzzle())<1,"Play interrupts lying down and grips the ball at the lip")
	var held_angle=dog.action_item.rotation
	dog._process(.25)
	check(is_equal_approx(held_angle,dog.action_item.rotation),"Raising the head keeps the captured ball still")
	dog.home_interactions=true
	dog.react_to_care("Care")
	dog._process(.12)
	var brush_width=dog.action_item.texture.get_width()*dog.action_item.scale.x
	var height=dog.visible_size.y*dog.sprite.scale.y
	check(brush_width>=height*.45 and dog.action_item.visible,"Home grooming uses a readable full-size brush")
	for flipped in [true,false]:
		dog.sprite.flip_h=flipped
		var rect=dog.sprite.get_rect()
		for time in [0.0,1.32]:
			dog.place_brush(time)
			var image_size=dog.action_item.texture.get_size()
			var bristles=Vector2(.73 if dog.action_item.flip_h else .27,.93)
			var tip=dog.action_item.to_global((bristles-Vector2(.5,.5))*image_size)
			var uv=(dog.sprite.to_local(tip)-rect.position)/rect.size
			if flipped: uv.x=1-uv.x
			var expected=Vector2(.78,.10) if time==0 else Vector2(.38,.45)
			check(uv.distance_to(expected)<.03,"The bristles touch the crown and upper back on either facing")
		# Sample the full stroke and return arc, including the width of the brush.
		for step in 60:
			dog.place_brush(1.65*step/60.0)
			var tool=dog.action_item
			var brush_bounds=tool.get_rect()
			for eye in [Vector2(.615,.25),Vector2(.825,.22)]:
				var face=Vector2(1.0-eye.x,eye.y) if flipped else eye
				var point=dog.sprite.to_global(rect.position+rect.size*face)
				check(not brush_bounds.has_point(tool.to_local(point)),"The brush stays clear of both eyes")
	dog.pending_decor_action="Feed"
	dog.meal_stride=80
	dog.route_points.clear()
	var steps={}
	for distance in [79,57,32,5]:
		dog.target=dog.position+Vector2(distance,0)
		dog.set_walk_pose()
		steps[dog.sprite.region_rect.position.x]=true
	check(steps.size()==4 and dog.sprite.texture==dog.meal_steps,"The final approach advances through four frames by ground distance")
	var bowl=dog.bowl_bounds()
	var walking_scale=dog.sprite.scale
	for side in [-1,1]:
		dog.feeding_spot=bowl.get_center()+Vector2(side*180,0)
		dog.position=dog.meal_approach()
		dog.reaction_duration=3.2
		dog.reaction_time=2.1
		dog.show_meal_reaction()
		var lip=dog.position+Vector2(-side*121,-71)*dog.sprite.scale
		check(dog.sprite.scale.is_equal_approx(walking_scale) and dog.sprite.flip_h==(side==1),"Approaching and eating share the same scale on either side")
		check(absf(lip.x-bowl.get_center().x)<bowl.size.x*.5 and absf(lip.y-(bowl.get_center().y-bowl.size.y*.57))<1,"The lowered mouth reaches the food on either side")
	dog.feeding_spot=Vector2(INF,INF)
	dog.reaction_time=0
	dog.pending_decor_action=""
	dog.home_interactions=false
	var offered: Array=[]
	for attempt in 2:
		dog.react_to_care("Paw")
		dog.trick_elapsed=1.6
		dog.show_trick_pose()
		offered.append(dog.sprite.region_rect)
	check(offered[0]!=offered[1],"Successive shakes offer opposite forepaws")
	dog.free()
	game.last_stage=stage

func run():
	var game = root.get_node("Game")
	game.set_process(false)
	game.storage_path = "user://dog_animation_checks.json"
	game.life = IslandLife.fresh()
	game.health = PuppyHealth.fresh()
	game.items = {}
	game.resting = false
	game.paused_at = 0
	game.intro_seen = true
	game.name_chosen = true
	game.pending_stage = ""
	game.set_reduce_motion(false,false)
	game.home_greeted = true
	game.welcome_away_seconds = 0
	for gap in [-1.0,60.0,1799.0,INF]: game.record_return(gap)
	check(game.home_greeted and game.welcome_away_seconds==0,"Short visits and invalid clocks do not trigger a big welcome")
	var points = game.points
	var coins = game.coins
	game.record_return(7200)
	check(not game.home_greeted and game.welcome_away_seconds==7200,"A longer absence queues one welcome")
	check(game.points==points and game.coins==coins,"Welcome presentation never changes progression or currency")
	check_quiet_shiba(game)
	for breed in Art.BREED_FILES:
		game.breed = breed
		game.life.accessory = ""
		var dog = load("res://scripts/puppy.gd").new()
		root.add_child(dog)
		dog.set_process(false)
		dog.position = Vector2(650,600)
		dog.target = dog.position
		dog.home_interactions = true
		dog.position=Vector2(860,600)
		dog.target=dog.position
		var original_name=game.puppy_name
		for i in 100:
			game.puppy_name="Pup"+str(i)
			if IslandLife.personality(game)=="Cuddly": break
		dog.react_to_care("Care")
		dog._process(2.55)
		check(dog.cuddly_settle() and dog.sprite.texture==Art.dog_pose(breed,true) and not dog.action_item.visible and not game.resting,"A cuddly dog settles after the brush without starting a nap")
		dog.react_to_care("Pet")
		check(not dog.cuddly_settle(),"A new touch immediately interrupts the post-brush habit")
		dog.reaction_time=0
		dog.position=Vector2(650,600)
		dog.target=dog.position
		game.puppy_name=original_name
		for dressed in [false,true]:
			game.life.accessory = "CoralBandana" if dressed else ""
			game.items.CoralBandana = 1 if dressed else 0
			dog.welcome_player(7200)
			check(dog.welcome_hops==3 and dog.expression_kind=="Greet" and not dog.napping,breed+" wakes for an enthusiastic return greeting")
			var poses: Array = Art.RUN_DATA[breed]["dressed" if dressed else "bare"].toward.regions
			var deltas = [0.24,0.15,0.15,0.2]
			for i in deltas.size():
				dog._process(deltas[i])
				var rect: Array = poses[i]
				if breed=="Shiba Inu":
					check(dog.sprite.texture==(dog.CONTACT_DRESSED if dressed else dog.CONTACT_BARE) and dog.sprite.region_rect==dog.CONTACT_BOUNDS[i],"The Shiba uses the drawn jump sequence")
				else: check(dog.sprite.texture==Art.run_sheet(breed) and dog.sprite.region_enabled and dog.sprite.region_rect==Rect2(rect[0],rect[1],rect[2],rect[3]),breed+" greets with the matching drawn leg pose "+str(i))
				check((dog.sprite.position.y<0) == (i in [1,2]),breed+" leaves the ground after push-off and lands on its paws")
				check(dog.position.y+dog.sprite.position.y-dog.sprite.get_rect().size.y*dog.sprite.scale.y>=dog.home_headroom-0.01,breed+" stays below the Home controls during the greeting")
		game.set_reduce_motion(true,false)
		dog._process(0.1)
		check(dog.sprite.position==Vector2.ZERO and dog.sprite.rotation==0 and not dog.sprite.region_enabled,"Reduce Motion keeps the stationary greeting")
		game.set_reduce_motion(false,false)
		dog.home_interactions = false
		game.life.accessory = ""
		game.items.CoralBandana = 0
		dog.react_to_care("Feed")
		dog._process(0.15)
		if breed=="Shiba Inu":
			var feeding_scale=dog.sprite.scale
			var pricked_ears=dog.sprite.region_rect
			dog._process(.8)
			check(dog.sprite.texture==dog.meal_steps and dog.sprite.region_rect!=pricked_ears,"The Shiba lowers its head using the matching feeding artwork")
			var planted=dog.sprite.region_rect
			for elapsed in [.79,1.175,1.35,1.7,2.225,2.95,3.15]:
				dog.reaction_time=dog.reaction_duration-elapsed
				dog.show_meal_reaction()
				check(dog.sprite.region_rect==planted,"Bites and the final lick never replay a walking frame")
				if elapsed==.79:
					check(dog.lick.visible and dog.sprite.material.get_shader_parameter("meal_dip")>.49,"The first lap follows the head dip")
				check(dog.sprite.scale.is_equal_approx(feeding_scale) and dog.sprite.position==Vector2.ZERO,"The Shiba keeps its body scale and foot registration throughout the meal")
		else:
			check(dog.reaction_kind=="Feed" and dog.sprite.position==Vector2.ZERO and dog.sprite.texture==MomentArt.dog(breed,"Greet"),breed+" perks up with paws on the floor")
			var anticipation = dog.sprite.texture
			dog._process(0.8)
			check(dog.sprite.texture!=anticipation and dog.sprite.texture==MomentArt.dog(breed,"Sniff"),breed+" lowers its head to eat")
			check(dog.visible_size.y*dog.base_scale<=dog.awake_height(),"Head-down eating never enlarges the dog")
			for elapsed in [1.175,1.7,2.225,2.95]:
				dog.reaction_time=dog.reaction_duration-elapsed
				dog.show_meal_reaction()
				if elapsed==2.95: check(dog.sprite.texture==MomentArt.dog(breed,"Tilt"),"The dog looks back up after eating")
				elif elapsed==1.7: check(is_equal_approx(dog.sprite.scale.y,dog.base_scale),"The dog lifts its muzzle between bites")
				else: check(dog.sprite.scale.y<dog.base_scale*.97 and dog.sprite.position.y==0,"Each bite dips toward the bowl with grounded paws")
		game.set_reduce_motion(true,false)
		dog._process(0.1)
		check(dog.sprite.position==Vector2.ZERO and dog.sprite.rotation==0,"Reduce Motion keeps eating still")
		game.set_reduce_motion(false,false)
		dog.home_interactions = true
		dog.arriving_at_decor = true
		dog.position = IslandLife.feeding_point(game)
		dog.target = dog.position
		dog.react_to_care("Feed")
		dog.arriving_at_decor = false
		dog._process(1.1)
		game.set_reduce_motion(true,false)
		dog._process(0.1)
		check(dog.sprite.position==Vector2.ZERO,"Reduce Motion disables meal leaning as well as bouncing")
		game.set_reduce_motion(false,false)
		dog._process(2.5)
		check(is_zero_approx(dog.sprite.position.x),"The dog settles back after its meal without a lingering sideways offset")
		dog.home_interactions = false
		dog.target=dog.position
		dog.reaction_time=0
		dog.napping=false
		var resting_position=dog.position
		dog.notice_point(dog.position-Vector2(100,0))
		dog._process(0.05)
		check(dog.sprite.flip_h and dog.expression_kind=="Tilt" and dog.position==resting_position,"An awake dog notices a nearby touch without sliding")
		game.set_reduce_motion(true,false)
		dog._process(0.05)
		check(is_zero_approx(dog.sprite.rotation),"Reduce Motion keeps attention gestures still")
		game.set_reduce_motion(false,false)
		dog.attention_time=0
		dog.react_to_care("Pet")
		dog.notice_point(dog.position-Vector2(100,0))
		dog._process(0.88)
		check(dog.sprite.flip_h and dog.sprite.rotation<0 and dog.sprite.material==dog.pet_material and dog.pet_material.get_shader_parameter("blink")>0.99,"Petting gives a slow blink and leans toward the player's hand")
		dog.react_to_care("Play")
		dog._process(0.12)
		check((dog.is_contact_pose() and dog.contact_frame==4 if breed=="Shiba Inu" else dog.sprite.texture==MomentArt.dog(breed,"Stretch")) and dog.sprite.position==Vector2.ZERO,"Play starts with a grounded reach toward the toy")
		dog.reaction_time=0
		dog.begin_expression("Greet",1)
		dog._process(0.4)
		var previous_height=dog.sprite.get_rect().size.y*dog.sprite.scale.y
		dog.react_to_care("Feed")
		dog.reaction_time=dog.reaction_duration-1.0
		dog._process(1.0/60)
		var rendered_height=dog.sprite.get_rect().size.y*dog.sprite.scale.y
		if breed=="Shiba Inu":
			check(dog.sprite.texture==dog.meal_steps and dog.sprite.scale.is_equal_approx(Vector2.ONE*dog.meal_scale()),"The registered Shiba frames lower the muzzle within a fixed canvas")
		else: check(rendered_height<=dog.visible_size.y*dog.base_scale+.01 and rendered_height<previous_height,"Lowering the muzzle lowers the head without enlarging the drawing")
		game.resting = true
		dog.expression_time = 0
		dog.welcome_player(7200)
		check(dog.expression_time==0,"A resting dog is allowed to sleep through a return")
		game.resting = false
		dog.controlled = true
		dog.fetch_running = true
		for dressed in [false,true]:
			game.life.accessory = "CoralBandana" if dressed else ""
			game.items.CoralBandana = 1 if dressed else 0
			for angle in ["toward","away"]:
				for phase in 4:
					dog.stride_distance = (phase+0.1)/4.0*dog.stride_length()
					dog.set_run_pose(angle)
					var box: Rect2 = dog.sprite.region_rect
					check(box.has_area() and box.position.x>=0 and box.end.x<=dog.sprite.texture.get_width() and box.end.y<=dog.sprite.texture.get_height(),"Run frames stay within their atlas")
					check(is_zero_approx(dog.sprite.offset.y+box.size.y*0.5),"Run paws stay grounded")
					check(dog.outfit_equipped()==dressed,"Run poses preserve the purchased accessory state")
		dog.queue_free()
	await process_frame
	game.life = IslandLife.fresh()
	game.breed = "Puppy"
	game.home_greeted = true
	game.active_outing = {}
	game.saved_outings = {}
	game.needs = {"Hunger":80.0,"Happiness":80.0,"Energy":90.0,"Cleanliness":85.0}
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	game.record_return(7200)
	game.set_process(true)
	main._process(0)
	check(game.home_greeted and game.welcome_away_seconds==0 and main.habitat.puppy.welcome_hops==3,"Returning to an open Home screen consumes one welcome")
	main.habitat.puppy.expression_time = 0.8
	game.pending_stage = "Growing puppy"
	main._process(0)
	check(main.habitat.puppy.expression_time==0.8,"The welcome does not restart every frame")
	check(not is_instance_valid(main.stage_overlay) and game.is_processing(),"Growth leaves the hello visible and care available")
	main.habitat.puppy._process(0.81)
	main._process(0)
	check(is_instance_valid(main.stage_overlay),"Growth follows the finished hello")
	main.stage_overlay.next_button.pressed.emit()
	main.close_growth_moment()
	game.record_return(7200)
	game.pending_stage = "Adult"
	main._process(0)
	game.needs.Cleanliness = 50
	game.items.Brush = 0
	game.action("Care")
	main._process(0)
	check(main.habitat.puppy.reaction_kind=="Care" and not is_instance_valid(main.stage_overlay),"Care can interrupt the hello before a pending celebration")
	main.habitat.puppy._process(3.1)
	main._process(0)
	check(is_instance_valid(main.stage_overlay),"The pending celebration survives a care interruption")
	main.stage_overlay.next_button.pressed.emit()
	main.close_growth_moment()
	game.set_process(false)
	game.breed="Shiba Inu"
	main.start_activity("Fetch")
	await process_frame
	var fetch = main.body.get_child(0)
	fetch.set_process(false)
	var dog = main.habitat.puppy
	dog.set_process(false)
	var toy=main.habitat.ball
	var radius=toy.texture.get_width()*toy.scale.x*.5
	var start_angle=toy.rotation
	game.set_reduce_motion(false,false)
	main.habitat.roll_ball_to(toy.position+Vector2(radius,0))
	check(is_equal_approx(toy.rotation,start_angle+1),"A ball rolling right turns clockwise by distance over radius")
	main.habitat.roll_ball_to(toy.position-Vector2(radius,0))
	check(is_equal_approx(toy.rotation,start_angle),"Rolling back the same distance restores the seam")
	var previous_landing = Vector2(INF,INF)
	for round in 3:
		game.set_reduce_motion(round==1,false)
		fetch.bar.value = fetch.profile.center
		fetch._throw()
		check(fetch.landing!=previous_landing,"Each throw uses a different landing area")
		previous_landing = fetch.landing
		var views = {}
		var launch_angle=toy.rotation
		fetch._process(.15)
		check(is_equal_approx(launch_angle,toy.rotation)==game.reduce_motion,"Throw spin respects reduced motion")
		fetch._process(6.0)
		check(fetch.leg=="out" and fetch.busy,"Time alone cannot collect the ball")
		var legs = {}
		var last_ball=toy.position
		var turned=false
		for frame in 600:
			if not fetch.busy: break
			fetch._process(1.0/60)
			dog._process(1.0/60)
			views[dog.run_view] = true
			legs[fetch.leg]=true
			if dog.turning_with_ball:
				turned=true
				check(dog.upper_lip.visible and toy.position.distance_to(dog.fetch_muzzle())<1,"The ball stays under the muzzle throughout the turn")
			if not game.reduce_motion and fetch.leg in ["pickup","return","offer","handoff"]:
				check(toy.position.distance_to(last_ball)<dog.travel_height()*.32,"A held ball cannot jump across the dog in one tick")
			last_ball=toy.position
			if fetch.leg=="handoff":
				var held_angle=toy.rotation
				fetch._process(3)
				check(is_equal_approx(held_angle,toy.rotation),"A ball held in the jaws stays still")
				check(fetch.habitat.ball.position.distance_to(dog.fetch_muzzle())<1 and dog.upper_lip.visible,"The returned ball sits under the Shiba’s upper lip until released")
				check(fetch.leg=="handoff" and not fetch.throw_button.disabled,"The dog waits with the ball until the player takes it")
				var tap=InputEventMouseButton.new()
				tap.button_index=MOUSE_BUTTON_LEFT
				tap.pressed=true
				tap.position=fetch.habitat.get_global_transform().affine_inverse()*fetch.habitat.ball.global_position
				check(fetch.take_ball_at_muzzle(tap),"Tapping the ball begins the handoff")
				legs[fetch.leg]=true
			if fetch.leg=="pickup": check(dog.fetch_mouth_down and dog.position.distance_to(fetch.pickup_spot)<2,"The dog lowers its muzzle on reaching the ball")
			if fetch.leg=="drop" and fetch.leg_clock>0 and fetch.leg_clock<.17:
				check(toy.position.distance_to(dog.fetch_muzzle())<1,"The ball stays in the lowered mouth until release")
			if fetch.leg=="drop": check(dog.position.distance_to(fetch.return_spot)<2 and fetch.throw_button.disabled,"The next throw waits for the handoff")
			check(WalkArea.walkable(dog.walk_area,dog.active_barriers(),dog.position),"Fetch follows safe ground")
		check(views.size()>1,"Fetch uses several viewing angles within a run")
		check(turned!=game.reduce_motion,"Fetch turns through a forward pose unless reduced motion is on")
		check(dog.position.distance_to(fetch.return_spot)<2,"The dog returns to the player before a throw ends")
		if is_instance_valid(fetch.trainer):
			check(fetch.drop_spot.distance_to(fetch.trainer.position)<fetch.trainer.texture.get_width()*fetch.trainer.scale.x*.35 and dog.expression_kind=="Watch Ben","The Shiba drops the ball beside Ben and looks back up")
		check(legs.has("pickup") and legs.has("return") and legs.has("drop"),"Every throw has a pickup, carry, and handoff")
		check(not fetch.busy and main.habitat.ball.visible and main.habitat.ball.position.is_equal_approx(fetch.drop_spot) and not dog.fetch_running,"The dropped ball rests at the player's feet")
	check(fetch.complete and fetch.rounds==3,"Varied Fetch still completes and saves all three throws")
	check(game.life.memories.has("first_catch"),"An actual good catch leaves a lasting Journal memory")
	main.queue_free()
	await process_frame
	print("Dog animation checks: ","PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
