extends VBoxContainer

signal finished
var return_place = "Park"
var habitat: Habitat
var bar: ProgressBar
var progress: Label
var status: CommandHint
var throw_button: Button
var phase = 0.0
var busy = false
var rounds = 0
var score = 0
var complete = false
var profile: Dictionary
var run_points: Array[Vector2] = []
var leg = ""
var leg_clock = 0.0
var landing = Vector2.ZERO
var launch = Vector2.ZERO
var pickup_spot = Vector2.ZERO
var drop_spot = Vector2.ZERO
var good_throw = false
var rolling = false
var halfway_roll = false
var outing_variant = 0
var sweet_zone: ColorRect
var return_spot: Vector2=WalkArea.SPAWNS.Park
var trainer: Sprite2D
var companion: Sprite2D
var companion_name = ""
var companion_stride = 0.0
var companion_route: Array[Vector2] = []
var companion_goal=Vector2(INF,INF)
var companion_portrait=false
static var FRIEND_LANE=PackedVector2Array([Vector2(968,505),Vector2(988,505),Vector2(988,635),Vector2(968,635)])
var companion_width_ratio=1.0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 12)
	if habitat == null:
		habitat = preload("res://scenes/home.tscn").instantiate()
		habitat.location = "Park"
		habitat.scene_page = "Fetch"
		add_child(habitat)
	habitat.puppy.controlled = true
	habitat.moment_input=take_ball_at_muzzle
	habitat.puppy.position = WalkArea.SPAWNS.Park
	habitat.puppy.target = habitat.puppy.position
	var checkpoint = Game.begin_outing("Fetch")
	outing_variant=int(checkpoint.get("variant",0))
	profile = IslandConnections.fetch_profile(Game,int(checkpoint.get("variant",0)))
	if outing_variant==2: profile.title="A wandering toss"
	var visitor=Game.life.surprises
	if visitor.kind=="Visit" and visitor.accepted and visitor.route=="Fetch": companion_name=visitor.buddy
	elif outing_variant==2:
		var buddy=IslandAdventure.companion(Game)
		if int(Game.life.adventure.buddies.get(buddy,{}).get("visits",0))>0: companion_name=buddy
	if return_place=="Park" and companion_name.is_empty():
		var toward_player=Vector2(295,32) if habitat.size.y>habitat.size.x else Vector2(106,0)
		return_spot=WalkArea.destination(habitat.puppy.walk_area,habitat.puppy.active_barriers(),WalkArea.SPAWNS.Park+toward_player)
		habitat.puppy.position=return_spot
		habitat.puppy.target=return_spot
		trainer=Sprite2D.new()
		trainer.name="BenAtReturn"
		trainer.texture=Art.floor_work_frames("Ben")[0]
		trainer.material=UI.resident_cutout()
		trainer.add_to_group("island_lighting")
		var ink=trainer.texture.get_size()
		trainer.offset=Vector2(0,-ink.y*.5)
		var place_trainer=func():
			var portrait=habitat.size.y>habitat.size.x
			if portrait:
				# Use the same floor at handoff. Leave room for the ball and Ben's outstretched hand.
				var camera_scale=habitat.size.x/1280.0
				var dog_height=habitat.puppy.travel_height()
				var height=minf(dog_height/lerpf(.50,.56,Game.growth_fraction()),habitat.size.y*.48/camera_scale)
				trainer.scale=Vector2.ONE*minf(height/ink.y,850.0/ink.x)
				trainer.position=Vector2(28+ink.x*trainer.scale.x*.5,return_spot.y-55)
			else:
				trainer.scale=Vector2.ONE*minf(310.0/ink.y,245.0/ink.x)
				trainer.position=WalkArea.SPAWNS.Park+Vector2(-260,-38)
		habitat.resized.connect(place_trainer)
		place_trainer.call()
		habitat.world.add_child(trainer)
		habitat.world.move_child(trainer,habitat.puppy.get_index())
	if not companion_name.is_empty():
		habitat.paired_fetch=true
		habitat._resize_world()
		return_spot=WalkArea.destination(habitat.puppy.walk_area,habitat.puppy.active_barriers(),Vector2(347,560) if habitat.size.y>habitat.size.x else WalkArea.SPAWNS.Park)
		habitat.puppy.position=return_spot
		habitat.puppy.target=return_spot
		companion=Sprite2D.new()
		companion.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		companion.texture=Art.dog_pose(IslandAdventure.BUDDIES[companion_name].breed)
		companion.material=UI.buddy_ink(companion_name)
		var walk: Dictionary=Art.WALK_DATA[IslandAdventure.BUDDIES[companion_name].breed]
		companion_width_ratio=companion.texture.get_width()/float(companion.texture.get_height())
		for i in walk.regions.size():
			var reach=maxf(walk.anchors[i],walk.regions[i][2]-walk.anchors[i])
			companion_width_ratio=maxf(companion_width_ratio,2.0*reach/walk.height)
		companion.position=WalkArea.destination(habitat.puppy.walk_area,habitat.puppy.active_barriers(),habitat.puppy.position+Vector2(-180,-65))
		habitat.world.add_child(companion)
		habitat.world.move_child(companion,habitat.puppy.get_index())
		update_companion(0)
	rounds = int(checkpoint.checkpoint)
	score = int(checkpoint.score)
	var spacer = Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(spacer)
	var panel = UI.card()
	panel.custom_minimum_size.x = 430
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	add_child(panel)
	var controls = UI.column(8)
	panel.add_child(controls)
	progress = UI.label("Throw 1 of 3", 24, UI.TEAL)
	controls.add_child(progress)
	status = UI.hint_label(throw_hint(), 24)
	controls.add_child(status)
	bar = ProgressBar.new()
	bar.custom_minimum_size.y = 32
	bar.show_percentage = true
	bar.add_theme_stylebox_override("fill", UI.style(UI.PINK, 12))
	controls.add_child(bar)
	sweet_zone = ColorRect.new()
	sweet_zone.color = Color(0.3, 0.8, 0.4, 0.35)
	sweet_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sweet_zone.anchor_left = (profile.center-profile.radius)/100.0
	sweet_zone.anchor_right = (profile.center+profile.radius)/100.0
	sweet_zone.anchor_bottom = 1
	bar.add_child(sweet_zone)
	progress.text = "Throw %d of 3" % mini(3, rounds + 1)
	throw_button = UI.icon_button("Throw the ball", preload("res://assets/manga/ui/play.svg"), _throw, Color("c8eddd"))
	controls.add_child(throw_button)
	if rounds >= 3:
		call_deferred("finish_fetch")

func _process(delta: float) -> void:
	if Game.paused_at > 0 or get_meta("dialog_paused",false):
		return
	if not busy and not complete:
		phase += delta * profile.speed
		bar.value = (sin(phase) + 1) * 50
		sweet_zone.anchor_left=clampf((target_center()-profile.radius)/100.0,0,1)
		sweet_zone.anchor_right=clampf((target_center()+profile.radius)/100.0,0,1)
	update_companion(delta)
	if not busy: return
	var dog = habitat.puppy
	leg_clock += delta
	if not run_points.is_empty() and dog.position.distance_to(dog.target)<9:
		dog.target = run_points.pop_front()
	var arrived = run_points.is_empty() and dog.position.distance_to(dog.target)<=1
	match leg:
		"out":
			var flight = clampf(leg_clock/0.65,0,1)
			# A ground roll slows to a stop. Airborne throws retain softer spin.
			var progress=flight*(2.0-flight) if rolling else flight
			var point=launch.lerp(landing,progress)
			if not rolling: point.y-=sin(flight*PI)*65
			Habitat.roll_to(habitat.ball,landing if Game.reduce_motion else point,1.0 if rolling else .55)
			if arrived and flight>=1:
				dog.sprite.flip_h = landing.x<dog.position.x
				dog.pickup_frame=4
				dog.fetch_mouth_down = true
				leg = "pickup"
				leg_clock = 0
				if good_throw:
					dog.celebration_time = 0.9
					Sound.play_effect("happy",-27)
					if IslandMemories.unlock(Game,"first_catch"): Game.save_game()
					status.text="Lovely catch! Coming back to you."
				else: Sound.play_effect("play",-27)
		"pickup":
			dog.pickup_frame=4 if leg_clock<.25 else (5 if leg_clock<.44 else (6 if leg_clock<.72 else 7))
			if Game.breed=="Shiba Inu":
				dog.show_contact_frame(dog.pickup_frame,dog.travel_height())
				var bite=dog.contact_point(6,PuppyActor.GRIPS[6])
				var roll=smoothstep(0,.25,leg_clock)
				if leg_clock<.44:
					habitat.roll_ball_to(landing.lerp(bite,roll))
				else:
					habitat.ball.position=dog.fetch_muzzle()
				dog.update_upper_lip()
			else:
				habitat.roll_ball_to(landing.lerp(dog.fetch_muzzle(),smoothstep(.25,.60,leg_clock)))
			if leg_clock>=.88: start_run(return_spot,true)
		"return":
			habitat.ball.position = dog.fetch_muzzle()
			if arrived:
				if halfway_roll: status.text=Game.personalize("Mochi looks back and nudges the ball your way.")
				dog.pickup_frame=6
				dog.fetch_mouth_down = true
				leg = "drop" if halfway_roll else "handoff"
				leg_clock = 0
				drop_spot = return_spot if halfway_roll else dog.position+Vector2(-1 if dog.sprite.flip_h else 1,0)*dog.awake_height()*0.30
				if leg=="handoff":
					if is_instance_valid(trainer):
						dog.sprite.flip_h=true
						drop_spot=trainer.position+Vector2(trainer.texture.get_width()*trainer.scale.x*.12,20)
					dog.pickup_frame=7
					if Game.breed=="Shiba Inu":
						dog.show_contact_frame(7,dog.travel_height())
						dog.update_upper_lip()
						habitat.ball.position=dog.fetch_muzzle()
					status.text=Game.puppy_name+" is holding the ball for you."
					if is_instance_valid(trainer): status.text="Ben holds out a hand. Tap to drop the ball by his shoes."
					throw_button.disabled=false
					UI.button_caption(throw_button,"Drop the ball" if is_instance_valid(trainer) else "Take the ball")
					throw_button.tooltip_text=throw_button.text
		"handoff":
			habitat.ball.position=dog.fetch_muzzle()
		"drop":
			# A tap can land between the dog's animation tick and the ball update.
			if Game.breed=="Shiba Inu" and dog.contact_frame!=dog.pickup_frame:
				dog.show_contact_frame(dog.pickup_frame,dog.travel_height())
				dog.update_upper_lip()
			var muzzle = dog.fetch_muzzle()
			if Game.reduce_motion:
				habitat.ball.position = muzzle if leg_clock<0.24 else drop_spot
			elif leg_clock<0.18:
				habitat.ball.position = muzzle
			else:
				habitat.roll_ball_to(muzzle.lerp(drop_spot,smoothstep(0.18,0.38,leg_clock)))
			if leg_clock>=0.48: finish_throw()

func running_path(start: Vector2, finish: Vector2, returning: bool = false) -> Array[Vector2]:
	# Rotate broad arcs through open ground, rather than repeating one flat line.
	var pattern = posmod(int(Game.active_outing.get("variant",0))+rounds+(1 if returning else 0),3)
	var bend = [Vector2(0,-85),Vector2(0,85),Vector2(25,-50)][pattern]
	var control = WalkArea.destination(habitat.puppy.walk_area,habitat.puppy.active_barriers(),(start+finish)*0.5+bend)
	var result: Array[Vector2] = []
	for t in [0.33,0.66,1.0]:
		var point: Vector2 = start.lerp(control,t).lerp(control.lerp(finish,t),t)
		result.append(WalkArea.destination(habitat.puppy.walk_area,habitat.puppy.active_barriers(),point))
	return result

func target_center() -> float:
	return profile.center+(sin(phase*.35)*8.0 if outing_variant==2 and not Game.reduce_motion else 0.0)

func update_companion(delta: float) -> void:
	if not is_instance_valid(companion): return
	var breed: String=IslandAdventure.BUDDIES[companion_name].breed
	var companion_height=habitat.puppy.pose_height()*.74
	var spacing=clampf(companion_height*.9,150,340)
	var offset=Vector2(spacing if habitat.puppy.motion_velocity.x<0 else -spacing,-companion_height*.42)
	var obstacles=habitat.puppy.active_barriers()
	var portrait=habitat.size.y>habitat.size.x
	var area=habitat.puppy.walk_area
	var desired=habitat.puppy.position+offset
	if portrait:
		# The player's lane already reserves both sides for a full running stride.
		# Use the open ground to the right, with room for the friend's widest frame.
		area=FRIEND_LANE
		companion_height=minf(habitat.puppy.travel_height()*.94,534.0/companion_width_ratio)
		desired=Vector2(968,535)+(habitat.puppy.position-return_spot)
	var goal=WalkArea.destination(area,obstacles,desired)
	if portrait!=companion_portrait:
		companion_portrait=portrait
		companion.position=goal
		companion_route.clear()
		companion.flip_h=portrait
	if companion_goal.distance_to(goal)>12 or (companion_route.is_empty() and companion.position.distance_to(goal)>.1):
		companion_route=WalkArea.route(area,obstacles,companion.position,goal)
		companion_goal=goal
	var previous=companion.position
	var remaining=210*delta
	while remaining>0 and not companion_route.is_empty():
		var next=companion.position.move_toward(companion_route[0],remaining)
		if not WalkArea.clear_segment(companion.position,next,obstacles,true):
			companion_route.clear()
			break
		remaining-=companion.position.distance_to(next)
		companion.position=next
		if companion.position.distance_to(companion_route[0])<.1: companion_route.pop_front()
		else: break
	var travelled=previous.distance_to(companion.position)
	if travelled>0.01:
		companion_stride+=travelled
		companion.flip_h=portrait or companion.position.x<previous.x
		var data: Dictionary=Art.WALK_DATA[breed]
		var frame=int(fmod(companion_stride/100.0,1.0)*8)
		var box: Array=data.regions[frame]
		companion.texture=Art.walk_sheet(breed)
		companion.region_enabled=true
		companion.region_rect=Rect2(box[0],box[1],box[2],box[3])
		companion.offset=Vector2((box[2]*.5-data.anchors[frame])*(-1 if companion.flip_h else 1),-box[3]*.5)
		companion.scale=Vector2.ONE*(companion_height/data.height)
	else:
		if portrait: companion.flip_h=true
		companion.texture=Art.dog_pose(breed)
		companion.region_enabled=false
		companion.offset=Vector2(0,-companion.texture.get_height()*.5)
		companion.scale=Vector2.ONE*(companion_height/companion.texture.get_height())

func start_run(finish: Vector2, returning: bool = false) -> void:
	halfway_roll=returning and not rolling and outing_variant==2 and rounds==1
	if halfway_roll: finish=habitat.puppy.position.lerp(finish,.58)
	run_points = running_path(habitat.puppy.position,finish,returning)
	habitat.puppy.fetch_running = true
	habitat.puppy.fetch_mouth_down = false
	habitat.puppy.returning_ball = returning
	habitat.puppy.target = run_points.pop_front()
	leg = "return" if returning else "out"
	leg_clock = 0.0
	habitat.puppy.expression_time=0

func roll_invitation_ball() -> void:
	if rounds!=0 or busy or complete: return
	rolling=true
	var dog=habitat.puppy
	var side=-1 if is_instance_valid(trainer) and habitat.size.y>habitat.size.x else 1
	habitat.ball.position=dog.position+Vector2(side*.28,-.08)*dog.travel_height()
	habitat.ball.show()
	_throw()

func take_ball_at_muzzle(event: InputEvent) -> bool:
	if leg!="handoff" or not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return false
	var center=habitat.get_global_transform().affine_inverse()*habitat.ball.global_position
	var radius=maxf(48,habitat.ball.texture.get_width()*habitat.ball.global_scale.x*.5)
	if event.position.distance_to(center)>radius: return false
	_throw()
	return true

func _throw() -> void:
	if Game.paused_at>0 or get_meta("dialog_paused",false): return
	if leg=="handoff":
		habitat.puppy.pickup_frame=6
		leg="drop"
		leg_clock=0
		throw_button.disabled=true
		return
	if busy or complete:
		return
	busy = true
	throw_button.disabled = true
	var good = rolling or absf(bar.value - target_center()) <= profile.radius
	good_throw=good
	if good:
		score += 1
	rounds += 1
	progress.text = "Bringing back throw %d of 3" % rounds
	status.text = Game.personalize("Great throw! Go, Mochi!" if good else "A little wobbly, but Mochi is on it!")
	if rolling: status.text=Game.personalize("Mochi chases your roll!")
	launch = habitat.ball.position if habitat.ball.visible else habitat.world.to_local(habitat.get_global_transform()*(habitat.size*Vector2(.16,.80)))
	habitat.size_fetch_ball()
	habitat.ball.visible = true
	var pattern = posmod(int(Game.active_outing.get("variant",0))+rounds,3)
	landing = WalkArea.destination(habitat.puppy.walk_area,habitat.puppy.active_barriers(),Vector2(return_spot.x+120+bar.value*1.4,[520.0,610.0,550.0][pattern]))
	if habitat.paired_fetch and habitat.size.y>habitat.size.x:
		# Aim the paws within our lane. The ball itself can roll beyond the paws.
		pickup_spot=WalkArea.destination(habitat.puppy.walk_area,habitat.puppy.active_barriers(),Vector2(return_spot.x+bar.value*.48,landing.y))
		landing=pickup_spot+Vector2(habitat.puppy.pose_height()*.35,0)
	else:
		pickup_spot = WalkArea.destination(habitat.puppy.walk_area,habitat.puppy.active_barriers(),landing-Vector2(habitat.puppy.pose_height()*0.35,0))
	if Game.breed=="Shiba Inu":
		var paw_offset=PuppyActor.contact_offset(4,PuppyActor.PAW_TIP)
		# On a narrow field Ben starts us on the right. Lead with the near paw.
		if pickup_spot.x<habitat.puppy.position.x: paw_offset.x*=-1
		landing=pickup_spot+paw_offset*habitat.puppy.travel_height()/PuppyActor.CONTACT_GROUND_HEIGHT
	habitat.ball.position = landing if Game.reduce_motion else launch
	start_run(pickup_spot)

func finish_throw() -> void:
	rolling=false
	halfway_roll=false
	Game.checkpoint_outing(rounds, score)
	leg = ""
	run_points.clear()
	habitat.puppy.fetch_running = false
	habitat.puppy.fetch_mouth_down = false
	habitat.puppy.returning_ball = false
	habitat.puppy.target = return_spot
	busy = false
	if is_instance_valid(trainer):
		habitat.puppy.attention_time=0
		habitat.puppy.begin_expression("Watch Ben",1.2)
	throw_button.disabled = false
	if rounds >= 3:
		finish_fetch()
	else:
		progress.text = "Throw %d of 3" % (rounds + 1)
		status.text = "Ben: Tap Throw when the marker reaches green." if rounds==1 and Game.fetches==0 and is_instance_valid(trainer) else throw_hint()
		UI.button_caption(throw_button,"Throw the ball")
	throw_button.tooltip_text=throw_button.text

func finish_fetch() -> void:
	if complete:
		return
	complete = true
	bar.visible = false
	var before = {"coins":Game.coins,"happiness":Game.needs.Happiness,"points":Game.points}
	var rewarded = Game.complete_outing("Fetch", score)
	progress.text = "Fetch complete! %d of 3 great throws" % score
	status.text = Game.outing_result(before) if rewarded else "Progress saved. No additional reward was issued."
	if rewarded and not companion_name.is_empty():
		var visitor=Game.life.surprises
		if visitor.kind=="Visit" and visitor.accepted and visitor.route=="Fetch":
			var visit=IslandSurprises.finish_visit(Game,"Fetch")
			if visit.ok: status.text+="\n"+visit.text
		else:
			IslandSurprises.record_playmate(Game,companion_name,"Fetch")
			Game.remember("Played Fetch alongside "+companion_name+".")
			Game.save_game()
	UI.button_caption(throw_button, "Back to "+return_place)
	throw_button.get_meta("picture").texture = UI.place_icon(return_place)
	throw_button.pressed.disconnect(_throw)
	throw_button.pressed.connect(func(): finished.emit())

func throw_hint() -> String:
	return (companion_name+" plays alongside you. " if not companion_name.is_empty() else "")+profile.title+". Tap in the green zone near %d%% power." % int(profile.center)
