class_name Habitat
extends Control

signal welcome_ball_rolled

var location = "Home"
var scene_page = ""
var paired_fetch = false
var location_presentation = false
var indoor_page = false
var puppy: PuppyActor
var world: Node2D
var background: TextureRect
var clinic_station: ResidentPortrait
var clinic_talk: Callable
var discovery: Sprite2D
var ball: Sprite2D
var home_toy: Sprite2D
var playmate: Sprite2D
var playmate_height: float = 170.0
var visiting_buddy = ""
var playmate_name: Label
var shared_clock = -1.0
var shared_kind = ""
var shared_name = ""
var playdate_tween: Tween
var buddy_turn = ""
var buddy_time = 0.0
var chase_start: Vector2
var chase_end: Vector2
var buddy_turn_origin: Vector2
var restoration: Node2D
var decor_targets: Dictionary = {}
var decor_sprites: Dictionary = {}
var view_offset = Vector2.ZERO
var welcome_roll_ready = false
var ball_dragging = false
var ball_origin = Vector2(610,578)
var cinematic = false
var scenery_override := ""
var active_backdrop := ""
var shell_display: Sprite2D
var moment_input: Callable

func _ready() -> void:
	Sound.set_location(location)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	background = TextureRect.new()
	active_backdrop = backdrop_name()
	background.texture = backdrop_texture(active_backdrop)
	Daylight.apply_to(background,active_backdrop)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.size = Vector2(1280, 720)
	world = Node2D.new()
	world.child_entered_tree.connect(func(node):
		if node is Sprite2D: node.add_to_group("island_lighting")
	)
	add_child(world)
	world.add_child(background)
	if location in Art.ROOM_PORTRAITS and (location_presentation or indoor_page):
		preload("res://scripts/room_keepsake.gd").mount(background,location,scene_page==location)
	var ambience = AmbientLife.new()
	ambience.location = active_backdrop
	background.add_child(ambience)
	if location == "Home":
		add_home_decor()
	if location in ["Home","Puppy Club"] and Game.life.connections.mystery==5:
		var memory = load("res://scripts/island_memory_visual.gd").new()
		memory.name = "IslandMemoryVisual"
		memory.location = location
		world.add_child(memory)
	if location == "Keeper’s Cottage":
		restoration = load("res://scripts/restoration_visual.gd").new()
		world.add_child(restoration)
	if location == "Vet Clinic" and (scene_page == location or indoor_page):
		clinic_station = ResidentPortrait.new()
		clinic_station.name = "ExamStation"
		clinic_station.visible = scene_page == location
		clinic_station.texture = Art.clinic_standing()
		clinic_station.material = UI.resident_cutout()
		clinic_station.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		clinic_station.stretch_mode = TextureRect.STRETCH_SCALE
		clinic_station.mouse_filter = Control.MOUSE_FILTER_IGNORE
		world.add_child(clinic_station)
	puppy = PuppyActor.new()
	puppy.presentation_style = "Beach" if location == "Beach" and location_presentation else ""
	puppy.home_interactions = location == "Home"
	puppy.home_idle = scene_page=="Home" and puppy.home_interactions
	world.add_child(puppy)
	Game.nap_actor = weakref(puppy)
	puppy.walk_area = WalkArea.AREAS.get(location, WalkArea.AREAS.Home)
	puppy.barriers = WalkArea.barriers_for(location)
	if is_instance_valid(home_toy):
		puppy.toy_delivered.connect(place_home_toy)
	if location=="Home" and Game.items.get(Game.life.bed,0)>0:
		puppy.bed_barrier = Rect2(IslandLife.home_point(Game,"Rest")+Vector2(-132,-62),Vector2(264,124))
	puppy.position = WalkArea.SPAWNS.get(location, WalkArea.SPAWNS.Home)
	if location=="Home" and not Game.is_puppy() and not Game.resting:
		puppy.position = Vector2(640,600)
	if location == "Home" and Game.resting and not Game.life.bed.is_empty():
		puppy.position.x = [550.0, 650.0, 760.0][Game.life.spot]
	puppy.target = puppy.position
	puppy.bounds = Rect2(puppy.walk_area[0], Vector2.ZERO)
	for point in puppy.walk_area:
		puppy.bounds = puppy.bounds.expand(point)
	ball = Sprite2D.new()
	ball.texture = Goods.picture("Toy")
	ball.material = UI.art_cutout()
	ball.scale = Vector2.ONE * (50.0 / ball.texture.get_width())
	ball.visible = false
	world.add_child(ball)
	discovery = Sprite2D.new()
	discovery.visible = false
	world.add_child(discovery)
	resized.connect(_resize_world)
	if scene_page=="Home":
		visiting_buddy=home_visitor()
		if not visiting_buddy.is_empty(): show_playmate()
	_resize_world()

var clinic_service := false
var clinic_grooming := false
var patient_was_processing := true

func set_clinic_service(grooming: bool) -> void:
	clinic_service=true
	clinic_grooming=grooming
	patient_was_processing=puppy.is_processing()
	puppy.set_process(false)
	clinic_station.texture=Art.clinic_texture(grooming)
	UI.layer_clinic_tool(clinic_station)
	_resize_world()

func end_clinic_service() -> void:
	clinic_service=false
	clinic_station.texture=Art.clinic_standing()
	clinic_station.material=UI.resident_cutout()
	var tool=clinic_station.get_child(0)
	clinic_station.remove_child(tool)
	tool.queue_free()
	puppy.sprite.flip_h=false
	puppy.set_process(patient_was_processing)
	_resize_world()

func align_stethoscope(station: Rect2) -> void:
	# The reflected standing Shiba exposes its cream chest just under the chin.
	# Keep the paws on the same tabletop and bring the forearm down to the fur.
	var dog: Rect2=puppy.sprite.transform*puppy.sprite.get_rect()
	var chest=puppy.position+dog.position+dog.size*Vector2(.25,.595)
	var instrument=station.position+station.size*Art.STETHOSCOPE_CENTER
	# The adult has a longer stance. Keep its rear paws on the padded surface.
	var inset=.045
	puppy.position.x+=instrument.x-station.size.x*inset-chest.x
	puppy.target=puppy.position
	var drop=clampf((chest.y-instrument.y)/station.size.y,-.04,.06)
	for sleeve in [clinic_station.material,clinic_station.get_child(0).material]:
		sleeve.set_shader_parameter("chest_offset",Vector2(-inset,drop))

func use_scenery(scene_name: String) -> void:
	scenery_override = scene_name
	refresh_backdrop()

# Use the same key for the artwork, sky, animated water and weather on every resize.
func backdrop_name() -> String:
	var tall = size.y > size.x
	var place = scenery_override if not scenery_override.is_empty() else location
	if scenery_override.is_empty():
		if place == "Beach" and location_presentation: place = "Beach Arrival"
		if tall and place == "Park" and scene_page in ["Fetch","Scent Trail","Life:Training"]:
			place = "Moment:Recall"
	if tall:
		if place in ["Beach","Beach Arrival","Moment:Beach"]: return "Beach Portrait"
		if place == "Moment:Home": return "Home Portrait"
		if place in Art.OUTDOOR_PORTRAITS or uses_room_art(): return place+" Portrait"
	return place

func backdrop_texture(key: String) -> Texture2D:
	if key == "Beach Portrait": return BeachStyle.PORTRAIT_BACKGROUND
	if key == "Beach Arrival": return BeachStyle.BACKGROUND
	if key.ends_with(" Portrait"): return Art.background(key.trim_suffix(" Portrait"),true)
	if key.begins_with("Moment:"): return MomentArt.background(key.trim_prefix("Moment:"))
	return Art.background(key)

func refresh_backdrop() -> void:
	var scene_name = backdrop_name()
	if scene_name == active_backdrop: return
	active_backdrop = scene_name
	background.texture = backdrop_texture(scene_name)
	var keepsake = background.get_node_or_null("RoomKeepsake")
	if keepsake: keepsake.arrange()
	Daylight.refresh_weather()
	background.material=Daylight.material_for(scene_name)
	for child in background.get_children():
		if child is WeatherLayer or child is AmbientLife: child.location=scene_name

func add_home_decor() -> void:
	if Game.items.get(Game.life.bed, 0) > 0:
		var bed = Sprite2D.new()
		bed.texture = Goods.picture(Game.life.bed)
		bed.material = UI.art_cutout()
		bed.scale = Vector2(250.0 / bed.texture.get_width(), 100.0 / bed.texture.get_height())
		bed.position = IslandLife.home_point(Game, "Rest")
		decor_targets.Rest = bed.position
		decor_sprites.Rest = bed
		world.add_child(bed)
	if Game.items.get(Game.life.toy, 0) > 0:
		var toy = Sprite2D.new()
		home_toy = toy
		toy.texture = Goods.picture(Game.life.toy)
		toy.material = UI.art_cutout()
		toy.scale = Vector2.ONE * (55.0 / toy.texture.get_width())
		toy.position = IslandLife.home_point(Game, "Play")
		decor_targets.Play = toy.position
		decor_sprites.Play = toy
		world.add_child(toy)
	if Game.life.bowl:
		var bowl = Sprite2D.new()
		bowl.texture = Goods.picture("PuppyMeal")
		var dish = ShaderMaterial.new()
		dish.shader = preload("res://scripts/meal_bowl.gdshader")
		bowl.material = dish
		bowl.scale = Vector2.ONE * (110.0 / bowl.texture.get_width())
		bowl.position = IslandLife.home_point(Game, "Feed")
		bowl.offset.y = -48
		decor_targets.Feed = bowl.position
		decor_sprites.Feed = bowl
		world.add_child(bowl)
	for index in Game.life.keepsakes.size():
		var keepsake = Sprite2D.new()
		var kind = IslandLife.KEEPSAKES.find(Game.life.keepsakes[index])
		keepsake.texture = load("res://assets/manga/ui/" + IslandLife.KEEPSAKE_ICONS[maxi(0, kind)] + ".svg")
		keepsake.scale = Vector2.ONE * 0.35
		keepsake.position = Vector2(1050 + index * 18, 400)
		if Game.life.keepsakes[index]=="Pearl shell":
			shell_display=keepsake
			keepsake.name="HomePearlShell"
			keepsake.texture=MomentArt.prop("Shell")
			keepsake.material=UI.art_cutout()
		world.add_child(keepsake)

func uses_room_art() -> bool:
	return scenery_override.is_empty() and not cinematic and (location=="Home" or location in Art.ROOM_PORTRAITS)

func _resize_world() -> void:
	if size.x<=0 or size.y<=0: return
	if world:
		refresh_backdrop()
		var portrait_room = uses_room_art() and size.y>size.x
		if is_instance_valid(restoration):
			restoration.visible = not portrait_room and scenery_override.is_empty()
		if is_instance_valid(clinic_station):
			world.scale = Vector2.ONE
			world.position = Vector2.ZERO
			background.position = Vector2.ZERO
			background.size = size
			var station = BeachStyle.clinic_station_rect(size,UI.safe_insets(24))
			clinic_station.position = station.position
			clinic_station.size = station.size
			puppy.place_at_clinic(station,Game.resting and not clinic_service,Art.CLINIC_PAWS if clinic_service else Art.CLINIC_FLOOR)
			puppy.sprite.flip_h=clinic_service
			if clinic_service and not clinic_grooming: align_stethoscope(station)
			return
		if size.y>size.x and location_presentation:
			world.scale=Vector2.ONE
			world.position=Vector2.ZERO
			background.position=Vector2.ZERO
			background.size=size
			if is_instance_valid(puppy):
				if scene_page=="Life:Beach Activities" and is_instance_valid(ball) and ball.visible and playdate_tween and playdate_tween.is_running():
					return
				puppy.presentation_style="Beach"
				puppy.screen_width_limit=INF
				puppy.include_actor_scale_in_width_limit=false
				puppy.scale=Vector2.ONE
				puppy.portrait_width=minf(428,size.x*.63)*PuppyActor.SCENE_ZOOM
				puppy.portrait_height=418.0*PuppyActor.SCENE_ZOOM
				var beside_resident=location in ["Fairground","Shop","Park","Harbor","Lighthouse","Lighthouse Room","Keeper’s Cottage","Beach"]
				puppy.position=size*Vector2(.37,.82)
				if beside_resident or location=="Puppy Club":
					var safe=UI.safe_insets(24)
					var stage=BeachStyle.stage_width(size,safe)
					var club=location=="Puppy Club"
					puppy.position=Vector2(safe.left+stage*(.5 if club else (.78 if location=="Keeper’s Cottage" else .758)),BeachStyle.resident_floor(location,size)+size.y*(BeachStyle.CLUB_FRONT_ROW if club else .022))
					if club and Game.resting: puppy.position.y-=size.y*.074
					puppy.screen_width_limit=stage*(.42 if club else .445)
					puppy.portrait_height=BeachStyle.dog_height_beside_adult(BeachStyle.standing_height(size,safe),Game.growth_fraction())
					if club:
						# Leave the front of the rug for the Shiba, below both visitors' paths.
						puppy.portrait_height=minf(puppy.portrait_height,size.y*(BeachStyle.CLUB_FRONT_ROW-.018))
					elif location=="Keeper’s Cottage":
						puppy.portrait_height*=1.065
					puppy.portrait_width=puppy.portrait_height*puppy.widest_travel_ratio
				if scene_page=="Life:Beach Activities":
					puppy.screen_width_limit=INF
					puppy.portrait_width=minf(428,size.x*.63)*PuppyActor.SCENE_ZOOM
					puppy.portrait_height=418.0*PuppyActor.SCENE_ZOOM
					puppy.position=size*Vector2(.45,.65)
					puppy.walk_area=PackedVector2Array([size*Vector2(.28,.60),size*Vector2(.71,.60),size*Vector2(.71,.68),size*Vector2(.28,.68)])
				puppy.target=puppy.position
			return
		background.position=Vector2.ZERO
		background.size=Vector2(1280,720)
		if scene_page in ["Walk","Fetch","Scent Trail","Life:Training","Life:Playdate"]:
			puppy.activity_height=0.0
		if scene_page=="Fetch": puppy.walk_area = WalkArea.AREAS.Park
		puppy.presentation_style="Beach" if location=="Beach" and location_presentation else ""
		puppy.screen_width_limit=INF
		puppy.include_actor_scale_in_width_limit=false
		puppy.feeding_spot=Vector2(INF,INF)
		puppy.feeding_barrier=Rect2()
		if decor_sprites.has("Feed"):
			decor_sprites.Feed.position=IslandLife.home_point(Game,"Feed")
			decor_sprites.Feed.scale=Vector2.ONE*(110.0/decor_sprites.Feed.texture.get_width())
			decor_targets.Feed=decor_sprites.Feed.position
		if location == "Beach" and location_presentation:
			world.scale = Vector2.ONE
			world.position = Vector2.ZERO
			background.size = size
			if is_instance_valid(puppy):
				var safe = UI.safe_insets()
				var column_left = size.x-safe.right-BeachStyle.column_width(size,safe)
				puppy.portrait_width = maxf(180,minf(320,(column_left-size.x*0.50-26)*2))
				puppy.portrait_height = minf(325,size.y*0.45)
				puppy.walk_area = PackedVector2Array([Vector2(size.x*0.38,size.y*0.73),Vector2(size.x*0.64,size.y*0.73),Vector2(size.x*0.64,size.y*0.94),Vector2(size.x*0.38,size.y*0.94)])
				puppy.position = Vector2(size.x*0.50,size.y*0.92)
				puppy.target = puppy.position
			return
		var zoom = 1.42 if not cinematic and (location == "Home" or not is_zero_approx(view_offset.x)) else 1.0
		if size.y>size.x: zoom=1.0
		var factor = maxf(size.x / 1280.0, size.y / 720.0) * zoom
		world.scale = Vector2.ONE * factor
		var focus = Vector2(650,410) if location == "Home" and not cinematic else Vector2(640,410 if not is_zero_approx(view_offset.x) else 360)
		world.position = size * 0.5 - focus * factor + view_offset
		if size.y>size.x and location=="Home" and not cinematic:
			world.position.y=clampf(world.position.y,size.y-720.0*factor,0.0)
		if size.y>size.x and (cinematic or location!="Home"):
			# Reserve space for a full side-on stride at either end of an outing.
			factor=size.x/(1280.0 if scene_page in ["Walk","Fetch","Scent Trail"] else 960.0)
			world.scale=Vector2.ONE*factor
			var outing=scene_page in ["Walk","Fetch","Scent Trail"]
			var lesson=scene_page in ["Life:Training","Life:Playdate"]
			world.position=Vector2(size.x*0.5-640*factor,size.y*(.70 if outing else (.65 if lesson else .78))-620*factor)
			if scene_page.begins_with("Moment:") or scene_page=="Life:Welcome Day":
				# Reserve the same space for every step, including the widest reward dock.
				var bottom=size.y-UI.safe_insets(20).bottom-(104 if size.x<540 else 154)
				world.position.y=minf(world.position.y,bottom-752*factor)
			if outing or lesson:
				if outing:
					puppy.activity_height=300.0*PuppyActor.PLAY_ZOOM*1280.0/960.0
					puppy.screen_width_limit=616.0
					if scene_page=="Fetch":
						puppy.activity_height = lerpf(625,695,Game.growth_fraction())
						puppy.screen_width_limit = 600 if paired_fetch else 842
						# Leave space for a full stride and a ball held at the muzzle.
						var inset = puppy.screen_width_limit*.5+44
						var right_edge = 395.0 if paired_fetch else 1280-inset
						var lane = PackedVector2Array([Vector2(inset,0),Vector2(right_edge,0),Vector2(right_edge,720),Vector2(inset,720)])
						puppy.walk_area = Geometry2D.intersect_polygons(WalkArea.AREAS.Park,lane)[0]
						puppy.position = WalkArea.nearest(puppy.walk_area,puppy.position)
						puppy.target = WalkArea.nearest(puppy.walk_area,puppy.target)
				if lesson:
					var paired_lesson=scene_page=="Life:Playdate"
					puppy.activity_height=lerpf(320,364,Game.growth_fraction()) if paired_lesson else lerpf(420,465,Game.growth_fraction())
					puppy.controlled=false
					if not Game.resting and not puppy.has_meta("lesson_start"):
						puppy.wake_briefly()
						puppy.awake_remaining=3600
						puppy.decision=3600
					if not puppy.has_meta("lesson_start"):
						puppy.set_meta("lesson_start",true)
						puppy.position=Vector2(405 if paired_lesson else 640,600)
						puppy.target=puppy.position
					if paired_lesson:
						# Allow Pippin's chase to return to the same spot as the greeting.
						puppy.walk_area=PackedVector2Array([Vector2(405,540),Vector2(820,540),Vector2(820,600),Vector2(405,600)])
						playmate_height=320.0
			background.position=-world.position/factor
			background.size=size/factor
		if location=="Home" and not cinematic and is_instance_valid(puppy) and factor>0:
			var safe = UI.safe_insets(20)
			puppy.home_headroom = (safe.top+150-world.position.y)/factor
			var floor_bottom = maxf(500,(size.y-safe.bottom-world.position.y)/factor-4)
			var visible_floor = PackedVector2Array([Vector2(0,0),Vector2(1280,0),Vector2(1280,floor_bottom),Vector2(0,floor_bottom)])
			if size.y>size.x:
				# Use one body reference for every facing direction and leave room for growth.
				var paired=scene_page=="Home" and is_instance_valid(playmate)
				puppy.screen_width_limit=(size.x*.46 if paired else PuppyActor.home_stride_width(size.x))/factor
				var half=puppy.screen_width_limit*0.5+8
				var left=(-world.position.x)/factor
				var right=(size.x-world.position.x)/factor
				floor_bottom=maxf(500,(size.y-safe.bottom-260-world.position.y)/factor)
				if paired:
					# Reserve the right side for the visitor even during a full stride.
					right=left+size.x*.55/factor
					playmate_height=minf(puppy.screen_width_limit/puppy.widest_travel_ratio*.94,size.x*.40/factor/Art.dog_pose(IslandAdventure.BUDDIES[companion_name()].breed).get_size().aspect())
					playmate.position=buddy_origin()
					if shared_clock<0: update_playmate(true)
					else: update_shared_game()
					puppy.route_points.clear()
					puppy.route_goal=Vector2(INF,INF)
				visible_floor=PackedVector2Array([Vector2(left+half,0),Vector2(right-half,0),Vector2(right-half,floor_bottom),Vector2(left+half,floor_bottom)])
				if decor_sprites.has("Feed"):
					var bowl=decor_sprites.Feed
					var bowl_width=minf(75.0,size.x*.16/factor)
					bowl.position=Vector2(left+50,minf(565,floor_bottom-32))
					if paired:
						bowl.position=Vector2(left+size.x*.092/factor,floor_bottom-12)
					bowl.scale=Vector2.ONE*(bowl_width/bowl.texture.get_width())
					decor_targets.Feed=bowl.position
					puppy.feeding_spot=bowl.position+Vector2(puppy.screen_width_limit*.5+bowl_width*.5+25,20)
					if paired: puppy.feeding_spot=Vector2(right-half,bowl.position.y-40)
					puppy.feeding_barrier=Rect2(bowl.position+Vector2(-.60,-.37)*bowl_width,Vector2(1.2,.96)*bowl_width)
			var clipped = Geometry2D.intersect_polygons(WalkArea.AREAS.Home,visible_floor)
			if not clipped.is_empty():
				puppy.walk_area = clipped[0]
				puppy.position = WalkArea.nearest(puppy.walk_area,puppy.position)
				puppy.target = WalkArea.nearest(puppy.walk_area,puppy.target)
				puppy.bounds = Rect2(puppy.walk_area[0],Vector2.ZERO)
				for point in puppy.walk_area: puppy.bounds = puppy.bounds.expand(point)
			if is_instance_valid(home_toy):
				place_home_toy(puppy.toy_spot if puppy.toy_spot.is_finite() else home_toy.position)
			var eating=puppy.reaction_time>0 and puppy.reaction_kind=="Feed" and not Game.resting
			if Game.life.bowl and (eating or puppy.pending_decor_action=="Feed"):
				# The bowl moves when a visitor arrives or the play area changes.
				puppy.target=WalkArea.destination(puppy.walk_area,puppy.active_barriers(),puppy.meal_approach())
				if eating: puppy.position=puppy.target
			if eating:
				puppy.show_meal_reaction()
			elif puppy.reaction_time>0 and puppy.reaction_kind=="Play" and not Game.resting:
				puppy.show_social_reaction()
				puppy.update_action_item(0)
				puppy.update_upper_lip()
			elif puppy.expression_time>0:
				puppy.show_expression()
			elif puppy.move_speed>0:
				puppy.set_walk_pose()
			else:
				puppy.set_pose(Game.resting or puppy.napping)
		if not (size.y>size.x and (cinematic or location!="Home")):
			background.position.y = maxf(0,-world.position.y/factor) if location in ["Lighthouse","Keeper’s Cottage"] else 0.0
		if portrait_room:
			background.position = -world.position/factor
			background.size = size/factor
		if is_instance_valid(shell_display):
			shell_display.visible=Game.life.moments.shell_on_display and not cinematic
			var shell_spot=Vector2(.89,.54) if scene_page=="Home" and is_instance_valid(playmate) and size.y>size.x else Vector2(.88,.70)
			shell_display.position=(size*shell_spot-world.position)/factor
			shell_display.scale=Vector2.ONE*70.0/(factor*shell_display.texture.get_width())
		if is_instance_valid(restoration):
			restoration.position = background.position
		fit_location_dog_width()
		if scene_page=="Fetch" and is_instance_valid(ball): size_fetch_ball()

func place_home_toy(point: Vector2) -> void:
	puppy.toy_spot=WalkArea.nearest(puppy.walk_area,point)
	home_toy.position=puppy.toy_spot
	decor_targets.Play=puppy.toy_spot

func fit_location_dog_width() -> void:
	if not location_presentation or location=="Beach" or size.y>size.x or not is_instance_valid(puppy): return
	var safe=UI.safe_insets(20)
	var column_left=size.x-safe.right-BeachStyle.column_width(size,safe)
	var center=world.position.x+puppy.position.x*world.scale.x
	puppy.screen_width_limit=maxf(120,(column_left-center-16)*2)/maxf(.01,world.scale.x)
	puppy.include_actor_scale_in_width_limit=true
	puppy.fit_screen_width()

var wake_frame := -1

func cancel_picnic_drag() -> void:
	if not ball_dragging: return
	ball_dragging=false
	ball.position=ball_origin
	ball.rotation=0

func _gui_input(event: InputEvent) -> void:
	# A wake tap on the floor or dog shouldn't also send it walking or spend a pat.
	if wake_frame==Engine.get_process_frames() and event is InputEventMouseButton and event.pressed:
		# Tapping a placed item is as deliberate as using its action button.
		if event.button_index==MOUSE_BUTTON_LEFT:
			var wake_point=(event.position-world.position)/world.scale
			for action in decor_targets:
				if decor_contains(action,wake_point):
					interact_decor(action)
					break
		accept_event()
		return
	if moment_input.is_valid() and moment_input.call(event):
		accept_event()
		return
	if welcome_roll_ready and Game.can_explore() and Game.paused_at <= 0 and not has_meta("dialog_paused"):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			var point = (event.position - world.position) / world.scale
			if event.pressed and ball.get_rect().grow(16.0 / maxf(0.01,ball.scale.x)).has_point(ball.to_local(world.to_global(point))):
				ball_dragging = true
				accept_event()
				return
			if not event.pressed and ball_dragging:
				if event.canceled:
					cancel_picnic_drag()
					accept_event()
					return
				ball_dragging = false
				if point.distance_to(buddy_origin()) <= 85 and point.distance_to(ball_origin) >= 45:
					welcome_ball_rolled.emit()
				else:
					ball.position = ball_origin
				accept_event()
				return
		elif event is InputEventMouseMotion and ball_dragging:
			# The blanket extends past the club's normal walking area to Momo's paws.
			var point=(event.position-world.position)/world.scale
			var right=maxf(puppy.bounds.end.x,buddy_origin().x)
			var bottom=maxf(puppy.bounds.end.y,ball_origin.y)
			roll_ball_to(point.clamp(puppy.bounds.position,Vector2(right,bottom)))
			accept_event()
			return
	if event is InputEventMouseButton and event.pressed and (not puppy.controlled or puppy.location_portrait):
		var point = (event.position - world.position) / world.scale
		if location == "Home" and is_instance_valid(playmate) and playmate.visible and playmate.get_rect().has_point(playmate.to_local(world.to_global(point))):
			if Game.pet_puppy():
				animate_shared_game("Mirror tricks")
			accept_event()
			return
		var puppy_point = puppy.sprite.to_local(world.to_global(point))
		if puppy.sprite.is_visible_in_tree() and puppy.sprite.get_rect().has_point(puppy_point):
			var before=int(Game.needs.Happiness)
			if Game.pet_puppy() and location=="Home" and int(Game.needs.Happiness)>before:
				var gain=UI.label("+%d" % (int(Game.needs.Happiness)-before),38,Color("bd4056"))
				gain.add_theme_color_override("font_outline_color",BeachStyle.PAPER)
				gain.add_theme_constant_override("outline_size",8)
				gain.mouse_filter=Control.MOUSE_FILTER_IGNORE
				add_child(gain)
				gain.position=(get_global_transform().affine_inverse()*world.to_global(point)+Vector2(32,-100)).clamp(Vector2(20,20),size-Vector2(90,80))
				var rise=gain.create_tween()
				if not Game.reduce_motion: rise.tween_property(gain,"position:y",gain.position.y-38,.5)
				rise.tween_interval(.55)
				rise.tween_property(gain,"modulate:a",0,.25)
				rise.tween_callback(gain.queue_free)
			puppy.notice_point(point)
			accept_event()
			return
		if is_instance_valid(clinic_station) and clinic_talk.is_valid():
			var local_point = point-clinic_station.position
			if local_point.x < clinic_station.size.x*.55 and clinic_station._has_point(local_point):
				clinic_talk.call()
				accept_event()
				return
		if location == "Home":
			if is_instance_valid(shell_display) and shell_display.visible and shell_display.get_rect().grow(10.0/(world.scale.x*shell_display.scale.x)).has_point(shell_display.to_local(world.to_global(point))):
				Game.say(IslandMoments.shell_memory(Game))
				accept_event()
				return
			for action in decor_targets:
				if decor_contains(action, point):
					interact_decor(action)
					accept_event()
					return
		# Ignore taps on furniture, railings, water and other non-walkable scenery.
		if WalkArea.contains(puppy.walk_area, point):
			puppy.request_move(point)

func interact_decor(action: String) -> void:
	if location != "Home" or action not in decor_targets:
		return
	if action == "Rest" and Game.resting:
		Game.say("Already enjoying a cozy rest.")
		return
	Game.action(action)

func set_walk_stop(index: int) -> void:
	discovery.texture = load("res://assets/manga/ui/" + ["leaf", "shell", "sunset"][index] + ".svg")
	discovery.position = WalkArea.WALK_STOPS[index] + Vector2(0, -8)
	discovery.scale = Vector2.ONE * 0.7
	discovery.visible = true

func show_playmate() -> void:
	if is_instance_valid(playmate):
		update_playmate()
		return
	playmate = Sprite2D.new()
	playmate.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	playmate.position = buddy_origin()
	world.add_child(playmate)
	playmate_name = UI.label("",19,UI.INK)
	if scene_page=="Home":
		playmate_name.add_theme_font_size_override("font_size",23)
		playmate_name.add_theme_color_override("font_outline_color",BeachStyle.PAPER)
		playmate_name.add_theme_constant_override("outline_size",5)
	world.add_child(playmate_name)
	update_playmate()

func companion_name() -> String:
	return visiting_buddy if not visiting_buddy.is_empty() else IslandAdventure.companion(Game)

func home_visitor() -> String:
	var guest=Game.life.surprises
	if guest.kind=="Visit" and guest.accepted: return guest.buddy
	return "Momo" if Game.life.welcome_day.guest else ""

func buddy_origin() -> Vector2:
	if scene_page=="Home" and size.y>size.x:
		var baseline=minf(size.y*.78,size.y-UI.safe_insets(20).bottom-280)
		return (Vector2(size.x*.77,baseline)-world.position)/world.scale
	if size.y>size.x and scene_page=="Life:Welcome Day": return Vector2(930,580)
	if size.y>size.x and scene_page=="Life:Playdate": return Vector2(865,580)
	return Vector2(775, 505) if location == "Home" else Vector2(770, 580)

func playdate_busy() -> bool:
	return buddy_turn != "" or shared_clock >= 0 or (playdate_tween != null and playdate_tween.is_running())

func animate_playdate(step: int) -> void:
	buddy_turn = ""
	puppy.fetch_running = false
	shared_clock = -1.0
	discovery.visible = false
	show_playmate()
	if playdate_tween != null and playdate_tween.is_valid():
		playdate_tween.kill()
	ball.visible = false
	playmate.rotation = 0
	playmate.modulate = Color.WHITE
	playmate.region_enabled = false
	playmate.texture = Art.dog_pose(IslandAdventure.BUDDIES[companion_name()].breed)
	playmate.scale = Vector2.ONE * (playmate_height / playmate.texture.get_height())
	playmate.offset = Vector2(0, -playmate.texture.get_height() * 0.5)
	if step == 1: playmate.position = buddy_origin()
	if step == 2 and companion_name() in ["Milo","Pippin"]:
		start_buddy_turn()
		return
	playdate_tween = create_tween()
	if step == 1:
		var familiar = IslandAdventure.buddy_visits(Game,companion_name())>=2
		var start=buddy_origin()
		var arrival=start-Vector2(90 if familiar else 50,0)
		if size.y>size.x: arrival.x=maxf(arrival.x,815)
		playdate_tween.tween_method(func(weight: float): show_buddy_walk(start,arrival,weight),0.0,1.0,0.9 if familiar else 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		playdate_tween.tween_callback(func(): update_playmate(true))
		playdate_tween.tween_property(playmate,"rotation",-0.06,0.3)
		playdate_tween.tween_property(playmate,"rotation",0.0,0.3)
	elif step == 2:
		ball.rotation = 0
		ball.visible = true
		ball.position = Vector2(625,580)
		size_fetch_ball()
		playdate_tween.tween_method(roll_ball_to,ball.position,Vector2(750,580),0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		playdate_tween.tween_method(roll_ball_to,Vector2(750,580),ball.position,0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		playdate_tween.parallel().tween_property(playmate,"position:y",574.0,0.3)
		playdate_tween.tween_property(playmate,"position:y",580.0,0.3)
		playdate_tween.tween_callback(func(): ball.visible = false)
	else:
		playmate.texture = Art.dog_pose(IslandAdventure.BUDDIES[companion_name()].breed,true)
		playmate.region_enabled = true
		playmate.region_rect = Rect2(Vector2.ZERO,playmate.texture.get_size())
		playmate.offset = Vector2(0,-playmate.region_rect.size.y*0.5)
		playmate.scale = Vector2.ONE * (playmate_height * (110.0/170.0) / playmate.region_rect.size.y)
		playdate_tween.tween_property(playmate,"modulate",Color("fff3da"),0.7)

func start_buddy_turn() -> void:
	buddy_time = 0
	buddy_turn_origin = playmate.position
	puppy.reaction_time = 0
	puppy.expression_time = 0
	puppy.trick_command = ""
	puppy.decision = 3600
	puppy.target = puppy.position
	if companion_name() == "Milo":
		buddy_turn = "nudge"
		var standing_width = playmate.texture.get_width()*playmate.scale.x
		playmate.texture = MomentArt.dog(IslandAdventure.BUDDIES.Milo.breed,"Sniff")
		playmate.offset = Vector2(0,-playmate.texture.get_height()*.5)
		playmate.scale = Vector2.ONE * (standing_width/playmate.texture.get_width())
		playmate.flip_h = true
		ball.show()
		ball.position = buddy_turn_origin + Vector2(-32,-12)
		size_fetch_ball()
		ball.rotation = 0
	else:
		buddy_turn = "chase"
		chase_start = WalkArea.nearest(puppy.walk_area,puppy.position)
		chase_end = WalkArea.nearest(puppy.walk_area,chase_start + Vector2(135,-10))
		puppy.fetch_running = not Game.reduce_motion

func update_buddy_turn(delta: float) -> void:
	if buddy_turn.is_empty() or Game.paused_at > 0: return
	if not Game.can_explore():
		buddy_turn = ""
		puppy.fetch_running = false
		puppy.target = puppy.position
		ball.hide()
		update_playmate(true)
		return
	buddy_time += delta
	if buddy_turn == "nudge":
		if buddy_time >= .55:
			buddy_turn = "roll"
			buddy_time = 0
			update_playmate(true)
		return
	if buddy_turn in ["roll","return"]:
		var from = buddy_turn_origin + Vector2(-32,-12)
		var to = puppy.position + Vector2(28,-10)
		var returning = buddy_turn == "return"
		var t = smoothstep(0.0,1.0,minf(1,buddy_time/.95))
		if Game.reduce_motion: t = floorf(t)
		roll_ball_to(to.lerp(from,t) if returning else from.lerp(to,t))
		if buddy_time >= (1.05 if returning else 1.65):
			buddy_time = 0
			if returning:
				ball.hide()
				buddy_turn = ""
			else:
				puppy.react_to_care("Paw")
				buddy_turn = "return"
		return
	var returning = buddy_turn == "follow"
	var origin = buddy_turn_origin
	var away = WalkArea.nearest(puppy.walk_area,origin + Vector2(126,-10))
	var lead_delay = .55
	var progress = clampf((buddy_time-(lead_delay if returning else 0.0))/1.15,0,1)
	if Game.reduce_motion: progress = floorf(progress)
	show_buddy_walk(away if returning else origin,origin if returning else away,progress)
	if returning or buddy_time >= lead_delay:
		puppy.target = chase_start if returning else chase_end
		if Game.reduce_motion: puppy.position = puppy.target
	if progress >= 1 and buddy_time >= 1.8 and puppy.position.distance_to(puppy.target)<2:
		buddy_time = 0
		buddy_turn = "" if returning else "follow"
		if returning:
			puppy.fetch_running = false
			update_playmate(true)

func _exit_tree() -> void:
	if playdate_tween != null and playdate_tween.is_valid():
		playdate_tween.kill()

# Both distance and radius are in the ball parent's coordinates. In screen
# space, positive rotation is clockwise. A carried ball bypasses this step.
static func roll_to(toy: Sprite2D, point: Vector2, spin: float = 1.0) -> void:
	if not Game.reduce_motion:
		var radius=maxf(.01,toy.texture.get_width()*absf(toy.scale.x)*.5)
		toy.rotation+=(point.x-toy.position.x)*spin/radius
	toy.position=point

func roll_ball_to(point: Vector2) -> void:
	roll_to(ball,point)

func size_fetch_ball() -> void:
	var short_side = minf(size.x,size.y)/world.scale.x
	var diameter = clampf(puppy.pose_height()*.145,short_side*.063,short_side*.084)
	if size.y>size.x:
		diameter=clampf(puppy.pose_height()*.22,short_side*.105,short_side*.12)
	ball.scale = Vector2.ONE * (diameter/ball.texture.get_width())

func roll_sand_ball() -> void:
	if location != "Beach":
		return
	if playdate_tween != null and playdate_tween.is_valid():
		playdate_tween.kill()
	var origin = puppy.position
	if size.y>size.x and scene_page=="Life:Beach Activities":
		puppy.barriers.clear()
		puppy.activity_height=puppy.pose_height()
		puppy.location_portrait=false
		puppy.activity_speed=100
		puppy.expression_time=0.0
		puppy.action_item_time=0.0
		puppy.action_item.hide()
	var destination = WalkArea.nearest(puppy.walk_area,origin + Vector2(90, 0))
	puppy.wake_briefly()
	puppy.awake_remaining = 20
	puppy.reaction_time = 0
	puppy.target = destination
	puppy.decision = 5
	ball.visible = true
	ball.position = origin
	ball.rotation = 0
	size_fetch_ball()
	playdate_tween = create_tween()
	playdate_tween.tween_method(roll_ball_to,origin,destination,1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	playdate_tween.tween_callback(func(): puppy.target = origin)
	playdate_tween.tween_method(roll_ball_to,destination,origin,1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	playdate_tween.tween_callback(func():
		ball.visible=false
		puppy.location_portrait=location_presentation
		puppy.activity_speed=0
		puppy.activity_height=0
		puppy.position=origin
		puppy.target=origin
	)

var last_bite := 0.0

func update_bowl() -> void:
	if not decor_sprites.has("Feed"): return
	var eaten=last_bite
	if puppy.pending_decor_action=="Feed":
		eaten=0.0
	elif puppy.reaction_kind=="Feed" and puppy.reaction_duration>0:
		var elapsed=puppy.reaction_duration-puppy.reaction_time-puppy.FIRST_BITE
		# The three dips of the muzzle are .56 seconds apart.
		var beat=clampf(elapsed/.56,0,3)
		eaten=(floorf(beat)+smoothstep(.25,.8,fposmod(beat,1.0)))/3.0
		if Game.reduce_motion: eaten=1.0 if beat>=3 else 0.0
	if not is_equal_approx(last_bite,eaten):
		last_bite=eaten
		decor_sprites.Feed.material.set_shader_parameter("eaten",eaten)

func _process(delta: float) -> void:
	if Game.paused_at>0: cancel_picnic_drag()
	if scene_page=="Home": update_bowl()
	update_buddy_turn(delta)
	if scene_page=="Home" and not cinematic:
		var key=home_visitor()
		if key!=visiting_buddy:
			shared_clock=-1.0
			visiting_buddy=key
			if not key.is_empty(): show_playmate()
			else:
				for node in [playmate,playmate_name]:
					if is_instance_valid(node): node.queue_free()
				playmate=null
				playmate_name=null
				playmate_height=170.0
			_resize_world()
	if welcome_roll_ready and not Game.can_explore():
		end_welcome_roll()
	if shared_clock >= 0 and Game.paused_at<=0:
		shared_clock += delta
		if shared_kind.begins_with("Welcome"):
			update_welcome_picnic()
		else:
			update_shared_game()
	if is_instance_valid(playmate) and is_instance_valid(playmate_name):
		var height = playmate.region_rect.size.y if playmate.region_enabled else playmate.texture.get_height()
		playmate_name.position = playmate.position + Vector2(-55, -height * playmate.scale.y - 32)
		if scene_page=="Home" and size.y>size.x:
			playmate.flip_h=true
			playmate_name.scale=Vector2.ONE/world.scale
			playmate_name.position=playmate.position-Vector2(55/world.scale.x,height*playmate.scale.y+40/world.scale.y)
		else: playmate_name.scale=Vector2.ONE
	if is_instance_valid(home_toy) and is_instance_valid(puppy):
		var playing_with_toy = puppy.action_item.visible and puppy.action_item_kind=="Play" and puppy.action_item.texture==home_toy.texture
		home_toy.visible = not cinematic and not puppy.carrying_toy and not playing_with_toy

func present_location_dog() -> void:
	if not location_presentation:
		return
	puppy.controlled = true
	puppy.location_portrait = true
	if location == "Beach" or size.y>size.x or is_instance_valid(clinic_station):
		puppy.scale = Vector2.ONE
		_resize_world()
		puppy.set_pose(Game.resting)
		return
	puppy.position = WalkArea.nearest(puppy.walk_area, Vector2(660, 650))
	puppy.target = puppy.position
	puppy.scale = Vector2.ONE * minf(1.85,320.0/puppy.awake_height())
	fit_location_dog_width()

func decor_contains(action: String, point: Vector2) -> bool:
	var prop = decor_sprites.get(action) as Sprite2D
	if not is_instance_valid(prop) or not prop.visible:
		return false
	var local_point = prop.to_local(world.to_global(point))
	return prop.get_rect().grow(6.0 / maxf(0.01, prop.scale.x)).has_point(local_point)

func update_playmate(force_idle: bool = false) -> void:
	var name = companion_name()
	var buddy: Dictionary = IslandAdventure.BUDDIES[name]
	if force_idle or (buddy_turn.is_empty() and shared_clock < 0 and (playdate_tween == null or not playdate_tween.is_running())):
		playmate.texture = Art.dog_pose(buddy.breed)
		playmate.flip_h = size.y>size.x and scene_page in ["Home","Life:Playdate","Life:Welcome Day"]
		playmate.region_enabled = false
		playmate.offset = Vector2(0,-playmate.texture.get_height()*0.5)
		playmate.scale = Vector2.ONE*(playmate_height/playmate.texture.get_height())
	playmate.material=UI.buddy_ink(name)
	playmate_name.text = name
	playmate_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	playmate_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	playmate_name.size = Vector2(110,30)
	playmate_name.position = buddy_origin() + Vector2(-55,-playmate_height-32)

func animate_shared_game(kind: String) -> void:
	show_playmate()
	if playdate_tween != null and playdate_tween.is_valid():
		playdate_tween.kill()
	ball.visible = false
	discovery.visible = false
	shared_kind = kind
	shared_name = companion_name()
	shared_clock = 0
	playmate.rotation = 0
	playmate.modulate = Color.WHITE
	playmate.flip_h = false
	playmate.position = buddy_origin()
	update_shared_game()

func update_shared_game() -> void:
	if shared_clock >= 3.2 or shared_name != companion_name() or not Game.can_explore():
		shared_clock = -1.0
		discovery.visible = false
		playmate.flip_h = false
		playmate.position = buddy_origin()
		update_playmate()
		return
	var breed: String = IslandAdventure.BUDDIES[shared_name].breed
	playmate.region_enabled = true
	if shared_kind == "Mirror tricks":
		var order = [0,1,2,1,0]
		var index = 1 if Game.reduce_motion else int(order[mini(4,int(shared_clock/3.2*5))])
		playmate.texture = Art.trick_sheet(breed)
		playmate.region_rect = Art.trick_frames(breed,"Paw")[index]
		playmate.scale = Vector2.ONE*(playmate_height/float(Art.TRICK_DATA[breed].height))
	else:
		var travel = smoothstep(0.0,1.0,minf(1.0,shared_clock/1.2))
		playmate.position = buddy_origin()-Vector2(55*travel,0)
		if travel < 1 and not Game.reduce_motion:
			var frame = int(55.0*travel/60.0*8)%8
			playmate.texture = Art.walk_sheet(breed)
			playmate.region_rect = Art.WALK_REGIONS[breed][frame]
			playmate.scale = Vector2.ONE*(playmate_height/float(Art.WALK_HEIGHTS[breed]))
			playmate.flip_h = true
		else:
			playmate.texture = Art.dog_pose(breed)
			playmate.region_rect = Rect2(Vector2.ZERO,playmate.texture.get_size())
			playmate.scale = Vector2.ONE*(playmate_height/playmate.texture.get_height())
			playmate.flip_h = false
		discovery.visible = travel >= 1
		discovery.texture = Goods.picture("Toy")
		discovery.position = Vector2(675,580)
		discovery.scale = Vector2.ONE*(50.0/discovery.texture.get_width())
	playmate.offset = Vector2(0,-playmate.region_rect.size.y*0.5)
	if shared_kind=="Treasure pals" and shared_clock<1.2 and not Game.reduce_motion:
		var frame = int(55.0*smoothstep(0.0,1.0,shared_clock/1.2)/60.0*8)%8
		playmate.offset.x = float(Art.WALK_ANCHORS[breed][frame])-playmate.region_rect.size.x*0.5

func show_buddy_walk(origin: Vector2, destination: Vector2, weight: float) -> void:
	var breed: String = IslandAdventure.BUDDIES[companion_name()].breed
	playmate.position = origin.lerp(destination,weight)
	var stride = (64.0 if breed=="Puppy" else 104.0)*playmate_height/(180.0 if breed=="Puppy" else 320.0)
	var frame = int(origin.distance_to(playmate.position)/stride*8)%8
	playmate.texture = Art.walk_sheet(breed)
	playmate.region_enabled = true
	playmate.region_rect = Art.WALK_REGIONS[breed][frame]
	playmate.scale = Vector2.ONE*(playmate_height/float(Art.WALK_HEIGHTS[breed]))
	playmate.flip_h = destination.x<origin.x
	var anchor: float = Art.WALK_ANCHORS[breed][frame]
	playmate.offset = Vector2((anchor-playmate.region_rect.size.x*0.5)*(-1 if not playmate.flip_h else 1),-playmate.region_rect.size.y*0.5)

func animate_welcome_picnic(step: int) -> void:
	welcome_roll_ready = false
	ball_dragging = false
	if playdate_tween != null and playdate_tween.is_valid():
		playdate_tween.kill()
	show_playmate()
	shared_name = "Momo"
	shared_kind = "Welcome%d" % step
	shared_clock = 0
	puppy.wake_briefly()
	puppy.awake_remaining = 120
	puppy.decision = 120
	puppy.target = Vector2(565,580) if step == 2 else puppy.position
	ball.visible = step == 2
	if step==2:
		ball.position=buddy_origin()-Vector2(45,2)
		ball.rotation=0
	size_fetch_ball()
	update_welcome_picnic()

func update_welcome_picnic() -> void:
	if shared_clock >= 3.2 or not Game.can_explore():
		shared_clock = -1
		ball.visible = false
		playmate.position = buddy_origin()
		playmate.flip_h = false
		update_playmate()
		return
	var breed: String=IslandAdventure.BUDDIES.Momo.breed
	var walking = shared_kind == "Welcome1" and shared_clock < 1.4 and not Game.reduce_motion
	playmate.region_enabled = true
	if walking:
		var frame = int((45.0 * shared_clock / 1.4) / 55.0 * 8) % 8
		playmate.texture = Art.walk_sheet(breed)
		playmate.region_rect = Art.WALK_REGIONS[breed][frame]
		playmate.scale = Vector2.ONE * (playmate_height / Art.WALK_HEIGHTS[breed])
		var approach=10 if size.y>size.x else 45
		playmate.position = buddy_origin()+Vector2(approach*(1.0-shared_clock/1.4),0)
		playmate.flip_h = true
		var anchor: float = Art.WALK_ANCHORS[breed][frame]
		playmate.offset.x = anchor - playmate.region_rect.size.x * 0.5
	else:
		playmate.texture = Art.dog_pose(breed,shared_kind=="Welcome3")
		playmate.region_rect = Rect2(Vector2.ZERO, playmate.texture.get_size())
		playmate.scale = Vector2.ONE * ((playmate_height * 0.65 if shared_kind == "Welcome3" else playmate_height) / playmate.texture.get_height())
		playmate.flip_h = size.y>size.x
		playmate.position = buddy_origin()
		playmate.offset.x = 0
	playmate.offset.y = -playmate.region_rect.size.y * 0.5
	if shared_kind == "Welcome2":
		roll_ball_to((buddy_origin()-Vector2(45,2)).lerp(Vector2(595,578),1.0 if Game.reduce_motion else smoothstep(0,2.4,shared_clock)))

func end_welcome_roll() -> void:
	welcome_roll_ready = false
	cancel_picnic_drag()
	ball.hide()

func prepare_welcome_roll() -> void:
	shared_clock = -1
	welcome_roll_ready = true
	ball_dragging = false
	ball.position = ball_origin
	ball.visible = true
	size_fetch_ball()
	puppy.react_to_care("Come")
	puppy.target = Vector2(555,580)
	puppy.awake_remaining = 120
	puppy.decision = 120
