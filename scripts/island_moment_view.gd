extends Control

var host: Control
var kind = "Home"
var phase = "waiting"
var waypoints: Array[Vector2] = []
var bubble: PanelContainer
var tail: Polygon2D
var speech: CommandHint
var panel: PanelContainer
var content: VBoxContainer
var primary: Button
var prop: Sprite2D
var dragging = false
var elapsed = 0.0
var photo_paused = false
var photo_actor_processing = true
var photo_habitat_processing = true
var last_block = ""
var residents: Array[Sprite2D] = []
var recall_cues: Array[Texture2D] = []
var return_point = Vector2(610,610)
var pickup_clock=0.0
var ball_on_floor=Vector2.ZERO
var approach_left=false
var nudge_clock=0.0
var nudge_finished=false
var uncover_on_arrival=false
var hand_game: Control
var search_start: Vector2

func story_height() -> float:
	return BeachStyle.story_adult_height(host.size,host.habitat.world.scale.y,kind=="Lighthouse")

func beach_buddy_spot() -> Vector2:
	return Vector2(947,691) if size.y>size.x else Vector2(850,630)

func _ready() -> void:
	name = "IslandMomentView"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var habitat = host.habitat
	habitat.cinematic = true
	# Story scenery follows the same clock and weather as ordinary visits.
	var portrait=host.size.y>host.size.x
	habitat.use_scenery("Moment:"+kind)
	habitat._resize_world()
	habitat.moment_input = handle_input
	var dog = habitat.puppy
	dog.walk_area = PackedVector2Array([Vector2(400,500),Vector2(1000,500),Vector2(1000,660),Vector2(400,660)])
	dog.position = Vector2(880,630) if kind == "Recall" else return_point
	dog.target = dog.position
	dog.bounds = Rect2(400,500,600,160)
	dog.home_interactions = false
	dog.barriers.clear()
	dog.bed_barrier = Rect2()
	dog.wake_briefly()
	dog.awake_remaining = 3600
	dog.decision = 3600
	var zoom = PuppyActor.SCENE_ZOOM
	var adult_height=story_height()
	var dog_height=270.0*zoom if portrait else 210.0
	if portrait and kind=="Home":
		# The toy scene has a wider camera than the terrace.
		dog_height=PuppyActor.home_stride_width(host.size.x)/(habitat.world.scale.x*dog.widest_travel_ratio)
	elif portrait:
		dog_height=BeachStyle.story_dog_height(adult_height,Game.growth_fraction())
		if kind=="Beach":
			dog.walk_area=PackedVector2Array([Vector2(400,500),Vector2(1000,500),Vector2(1000,710),Vector2(400,710)])
			dog.bounds.size.y=210
			dog.position=Vector2(651,691)
			dog.target=dog.position
		elif kind=="Cottage":
			dog.position=Vector2(764,636)
			dog.target=dog.position
	search_start=dog.position
	dog.scale = Vector2.ONE * (dog_height / dog.awake_height())
	dog.illustrated_width = dog_height*1.4 / dog.scale.x
	dog.illustrated_height = dog_height*1.12 / dog.scale.y
	dog.reaction_above_head = true
	if kind == "Home":
		dog.walk_area = PackedVector2Array([Vector2(430,570),Vector2(850,570),Vector2(920,635),Vector2(430,655)])
		dog.illustrated_pose = "Bow"
		# Keep bowls and floor toys out of the hands-on play lane.
		for item in habitat.decor_sprites.values(): item.visible = false
	if kind in ["Beach", "Lighthouse"]:
		habitat.visiting_buddy = "Momo"
		habitat.playmate_height = adult_height*BeachStyle.STORY_FRIEND_RATIO if portrait else 200.0
		habitat.show_playmate()
		habitat.playmate.position = beach_buddy_spot() if kind == "Beach" else Vector2(789,640)
		habitat.playmate.flip_h=true
		habitat.playmate_name.visible = false
	match kind:
		"Recall": add_resident("Ben", Vector2(250,620), 370)
		"Beach": add_resident("Kai", Vector2(300 if size.y>size.x else 235,640), 360)
		"Cottage": add_resident("Ren", Vector2(250,640), 360, true)
		"Lighthouse":
			dog.position = Vector2(494 if portrait else 570,640)
			dog.target = dog.position
			add_resident("Nora", Vector2(250,660), 310)
			add_resident("Ren", Vector2(1040,660), 315)
			dog.modulate = Color("fff0e3")
			habitat.playmate.modulate = Color("fff0e3")
	prop = Sprite2D.new()
	prop.texture = Goods.picture("Toy") if kind == "Home" else MomentArt.prop("Shell" if kind == "Beach" else ("Star" if kind == "Lighthouse" else "Glass"))
	prop.material = UI.art_cutout()
	var diameter=94.0 if kind=="Home" else 85.0
	if portrait and kind=="Home":
		# Keep the same ball all the way from the rug to the dog's mouth.
		diameter=clampf(dog_height*.245,108,122)
	prop.scale = Vector2.ONE * (diameter / prop.texture.get_width())
	prop.position = home_ball_point() if kind == "Home" else (Vector2(735,641) if kind == "Beach" else Vector2(830,630))
	if kind=="Beach" and portrait: prop.position=Vector2(771,703)
	if kind=="Home" and IslandLife.personality(Game)=="Playful":
		prop.position=nudge_start()
	prop.visible = kind in ["Home", "Lighthouse"]
	if kind == "Lighthouse": prop.position = Vector2(641 if portrait else 675,650)
	habitat.world.add_child(prop)
	build_ui()
	resized.connect(arrange)
	refresh()

func add_resident(person: String, feet: Vector2, height: float, flipped: bool = false) -> void:
	var art = MomentArt.resident(person)
	if kind=="Recall" and person=="Ben":
		recall_cues=Art.work_frames("Ben")
		art=recall_cues[1]
	if host.size.y>host.size.x:
		var adult_height=story_height()
		height=minf(adult_height*(.63 if person=="Ben" else 1.0),410.0*art.get_height()/art.get_width())
		var half=height*.5*art.get_width()/art.get_height()
		feet.x=clampf(feet.x,176+half,1104-half)
		feet.y=578
	var actor = Sprite2D.new()
	actor.add_to_group("resident_art")
	actor.texture = art
	actor.material = UI.art_cutout()
	actor.offset.y = -actor.texture.get_height() * 0.5
	actor.scale = Vector2.ONE * (height / actor.texture.get_height())
	actor.position = feet
	actor.flip_h = flipped
	host.habitat.world.add_child(actor)
	if kind=="Lighthouse" or (kind=="Beach" and host.size.y>host.size.x):
		if host.size.y>host.size.x: actor.position.y-=58
		host.habitat.world.move_child(actor,host.habitat.puppy.get_index())
	residents.append(actor)

func build_ui() -> void:
	bubble = UI.card()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bubble)
	var words = UI.column(4)
	bubble.add_child(words)
	var speaker: String={"Home":Game.puppy_name,"Recall":"Ben","Beach":"Kai","Cottage":"Ren","Lighthouse":"Nora & Ren"}[kind]
	if host.size.y<=host.size.x:
		words.add_child(UI.label(speaker,23,UI.TEAL_INK))
	elif residents.size()!=1 and host.size.x>=540:
		# Only use portraits when the cue has no single visible speaker.
		var portraits=[Art.dog_pose(Game.breed)] if kind=="Home" else [Art.speaker_face("Nora"),Art.speaker_face("Ren")]
		var heading=UI.speaker_heading(speaker,portraits)
		if kind=="Home":
			heading.get_child(0).material=UI.art_cutout()
			heading.get_child(0).texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		words.add_child(heading)
	speech = UI.hint_label("",18 if host.size.x<540 else (24 if host.size.y>host.size.x else 21))
	words.add_child(speech)
	tail = Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(12,0),Vector2(-4,18),Vector2(40,0)])
	tail.color = Color("fff6e5")
	bubble.add_child(tail)
	bubble.resized.connect(func():
		if is_zero_approx(tail.rotation): tail.position.y = bubble.size.y-2)
	panel = UI.card()
	if host.size.y>host.size.x:
		var paper=UI.style(BeachStyle.PAPER)
		paper.set_border_width_all(0)
		paper.content_margin_top=8
		paper.content_margin_bottom=8
		panel.add_theme_stylebox_override("panel",paper)
	add_child(panel)
	content = UI.column(8)
	panel.add_child(content)
	speech.minimum_size_changed.connect(arrange)
	panel.minimum_size_changed.connect(arrange,CONNECT_DEFERRED)

func shell_ready() -> bool:
	return kind=="Beach" and phase=="ready" and last_block.is_empty() and size.y>size.x

func collect_bar() -> void:
	# This discovery awards one keepsake. The original finish path records it.
	if size.x<540:
		primary=add_button("Collect shell",MomentArt.prop("Shell"),finish)
		return
	var row=HBoxContainer.new()
	row.add_theme_constant_override("separation",14)
	content.add_child(row)
	var icon=TextureRect.new()
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size=Vector2(90,96)
	icon.texture=MomentArt.prop("Shell")
	row.add_child(icon)
	var label=UI.control_caption("Pearl shell",30,BeachStyle.PAPER)
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(label)
	primary=UI.button("Collect",finish,UI.PRIMARY)
	primary.custom_minimum_size=Vector2(156,80)
	primary.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	UI.pill(primary,UI.PRIMARY)
	row.add_child(primary)

func refresh() -> void:
	if not recall_cues.is_empty():
		# Ben holds the stay cue until the player calls, then beckons the dog home.
		var cue=1 if phase=="waiting" else (0 if phase=="done" else 2)
		residents[0].texture=recall_cues[cue]
	primary = null
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	var title=UI.label(IslandMoments.TITLES[kind],25,UI.TEAL_INK)
	content.add_child(title)
	title.visible=size.y<=size.x
	last_block = IslandMoments.block_reason(Game, kind)
	host.set_event_finished(phase == "done")
	bubble.visible=not photo_paused and not shell_ready() and phase!="hands"
	if shell_ready():
		title.hide()
		collect_bar()
		arrange.call_deferred()
		return
	if phase == "done":
		if size.y<=size.x:
			add_button("Back to "+host.event_origin,UI.place_icon(host.event_origin),host.go_back)
		if kind=="Beach" and not Game.life.moments.shell_on_display:
			add_button("Place shell at Home",MomentArt.prop("Shell"),func():
				IslandMoments.display_shell(Game,true)
				host.request_page("Home")
			)
		add_button("Take a photo", preload("res://assets/manga/ui/camera.svg"), host.open_photo_mode)
		if kind in ["Home","Recall","Beach"]:
			add_button("Play together again",preload("res://assets/manga/ui/heart.svg"),restart)
		elif kind == "Lighthouse":
			add_button("See our keepsake",preload("res://assets/manga/ui/bandana_sunshine.svg"),host.request_page.bind("Life:Wardrobe"))
	elif not last_block.is_empty():
		speech.set_hint(last_block)
		if not Game.can_explore():
			add_button("Rest at Home",preload("res://assets/manga/ui/rest.svg"),host.request_page.bind("Home"))
		elif kind == "Lighthouse" and (not Game.life.story.get("beacon_checked",false) or not Game.life.welcome_day.celebrated):
			var place = "Keeper’s Cottage" if not Game.life.story.get("beacon_checked",false) else "Life:Welcome Day"
			add_button("Visit Ren" if place == "Keeper’s Cottage" else "Visit Nora's picnic",preload("res://assets/manga/ui/heart.svg"),host.request_page.bind(place))
		elif kind == "Cottage" and not Game.life.story.get("path_repaired",false):
			add_button("Help with the path",UI.place_icon("Keeper’s Cottage"),host.request_page.bind("Keeper’s Cottage"))
	else:
		if phase == "waiting":
			speech.set_hint({"Home":"A play bow! Drag the ball along the rug, or tap Roll the ball.","Recall":"Call warmly. Watch those paws race across the grass.","Beach":"Momo caught a scent! Let's follow our little explorers.","Cottage":"There's something beside the old mosaic. Shall we follow that nose?","Lighthouse":"You helped bring this light back. There's a place here for all of us."}[kind])
			primary = add_button({"Home":"Roll the ball","Recall":"Call Come","Beach":"Sniff together","Cottage":"Follow that scent","Lighthouse":"Share the light"}[kind],UI.place_icon("Lighthouse") if kind=="Lighthouse" else load("res://assets/manga/ui/"+{"Home":"play","Recall":"treat_hand","Beach":"beach_shell","Cottage":"sea_glass"}[kind]+".svg"),begin)
			if kind == "Home":
				add_button("Play tug",Goods.picture("TugRope"),host.request_page.bind("Tug"))
				add_button("Which hand?",preload("res://assets/manga/ui/treat_hand.svg"),start_hand_game)
			if kind in ["Home","Recall","Beach","Cottage"]:
				speech.set_hint(IslandConnections.personality_hint(Game,kind))
		elif phase == "ready":
			speech.set_hint("Look beside those little paws. Tap the keepsake to look closer.")
			primary = add_button("Collect shell" if kind=="Beach" else "Look closer",MomentArt.prop("Shell" if kind == "Beach" else "Glass"),finish)
		else:
			speech.set_hint("Here they come!" if kind == "Recall" else "Follow those happy paws.")
	if kind == "Recall":
		add_button("Other lessons",preload("res://assets/manga/ui/training_treat.svg"),host.request_page.bind("Life:Training"))
	arrange.call_deferred()

func add_button(caption: String, picture: Texture2D, action: Callable) -> Button:
	if size.y>size.x and phase!="done" and kind not in ["Home","Recall"]:
		var single=UI.button(caption,action,BeachStyle.PAPER)
		UI.toolbar_action(single)
		single.icon=BeachStyle.activity_picture(0) if caption=="Sniff together" else UI.action_icon(picture)
		single.expand_icon=true
		single.add_theme_constant_override("icon_max_width",62)
		single.add_theme_constant_override("h_separation",14)
		single.custom_minimum_size.y=70 if size.x<540 else 82
		single.add_theme_font_size_override("font_size",20 if size.x<540 else 24)
		content.add_child(single)
		return single
	var button = UI.location_button(caption,picture,action,Color("c8eddd"))
	button.custom_minimum_size = Vector2(0,62)
	button.add_theme_font_size_override("font_size",1)
	button.get_meta("picture").offset_right = 65
	button.get_meta("caption").offset_left = 76
	button.get_meta("caption").add_theme_font_size_override("font_size",21)
	UI.add_event_action(content,button)
	if host.size.y>host.size.x:
		UI.dock_icon(button,"",86 if size.x<540 else 126)
		var group=button.get_parent() as GridContainer
		if group: group.columns=group.get_child_count()
		if phase=="done":
			button.get_meta("caption").text={"Place shell at Home":"Display shell","Take a photo":"Photo","Play together again":"Play again","See our keepsake":"Keepsake"}.get(caption,caption)
		if size.x<540:
			var label=button.get_meta("caption")
			label.add_theme_font_size_override("font_size",18)
			label.text={"Roll the ball":"Roll","Play tug":"Tug","Which hand?":"Hands","Place shell at Home":"Display","Play together again":"Again"}.get(caption,label.text)
	return button

func start_hand_game() -> void:
	if phase != "waiting" or not IslandMoments.block_reason(Game,"Home").is_empty(): return
	cancel_drag()
	nudge_finished = true
	phase = "hands"
	panel.hide()
	bubble.hide()
	prop.hide()
	hand_game = preload("res://scripts/which_hand.gd").new()
	hand_game.moment = self
	add_child(hand_game)

func end_hand_game() -> void:
	if phase != "hands" or not is_instance_valid(hand_game): return
	remove_child(hand_game)
	hand_game.queue_free()
	hand_game = null
	var dog = host.habitat.puppy
	dog.illustrated_face_left = false
	dog.trick_command = ""
	dog.position = return_point
	dog.target = return_point
	dog.motion_velocity = Vector2.ZERO
	dog.action_item_time = 0
	dog.decision = 3600
	panel.show()
	bubble.show()
	prop.show()
	restart()

func begin() -> void:
	if phase != "waiting" or not IslandMoments.block_reason(Game,kind).is_empty(): return
	dragging = false
	var dog = host.habitat.puppy
	dog.illustrated_pose = ""
	dog.reaction_time = 0
	dog.wake_briefly()
	dog.awake_remaining = 3600
	dog.decision = 3600
	if kind == "Lighthouse":
		finish()
		return
	phase = "outbound"
	match kind:
		"Home":
			approach_left=prop.position.x<dog.position.x
			var offset=PuppyActor.contact_offset(4,PuppyActor.PAW_TIP)*dog.travel_height()/PuppyActor.CONTACT_GROUND_HEIGHT*dog.scale
			if approach_left: offset.x=-offset.x
			var pickup=WalkArea.nearest(dog.walk_area,prop.position-offset)
			if host.size.y>host.size.x:
				# A close roll must not make the dog run backwards to reach it.
				var margin=PuppyActor.home_stride_width(host.size.x)*.5/host.habitat.world.scale.x+8
				pickup.x=clampf(pickup.x,160+margin if approach_left else return_point.x,return_point.x if approach_left else 1120-margin)
				prop.position.x=pickup.x+offset.x
			ball_on_floor=prop.position
			waypoints=[pickup]
		"Recall":
			waypoints = [Vector2(850,595),Vector2(850,515),Vector2(760,515),Vector2(650,525),Vector2(530,515)]
			# A familiar path with a patient pause on alternate practices.
			dog.command_delay = 0.6 if Game.life.moments.recall%2==1 else 0.0
		"Beach": waypoints = [Vector2(623,691) if size.y>size.x else Vector2(610,630)]
		"Cottage": waypoints = [Vector2(700,620)]
	dog.target = waypoints.pop_front()
	refresh()

func finish() -> void:
	if phase == "done": return
	var result = IslandMoments.complete(Game,kind)
	if not result.ok:
		speech.set_hint(result.text)
		return
	phase = "done"
	host.habitat.puppy.target = host.habitat.puppy.position
	host.habitat.puppy.decision = 3600
	if kind == "Home":
		host.habitat.puppy.illustrated_pose = "Bow"
		prop.visible = true
	refresh()
	speech.set_hint(result.text if Game.save_error.is_empty() else Game.save_error)

func reset_search() -> void:
	var dog=host.habitat.puppy
	dog.illustrated_pose=""
	dog.position=search_start
	dog.target=search_start
	dog.motion_velocity=Vector2.ZERO
	dog.move_speed=0
	uncover_on_arrival=false
	prop.hide()
	if kind=="Beach":
		host.habitat.update_playmate(true)
		host.habitat.playmate.flip_h=true
		host.habitat.playmate.position=beach_buddy_spot()

func restart() -> void:
	phase = "waiting"
	uncover_on_arrival=false
	if kind == "Home":
		host.habitat.puppy.illustrated_pose = "Bow"
		prop.position=home_ball_point()
	if kind == "Recall":
		host.habitat.puppy.position = Vector2(880,630)
		host.habitat.puppy.target = host.habitat.puppy.position
	if kind == "Beach": reset_search()
	refresh()

func handle_input(event: InputEvent) -> bool:
	if phase == "hands": return true
	if photo_paused or Game.paused_at > 0 or not Game.can_explore():
		cancel_drag()
		return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var point = (event.position - host.habitat.world.position) / host.habitat.world.scale
		if phase == "ready" and event.pressed and prop.get_rect().grow(20/prop.scale.x).has_point(prop.to_local(host.habitat.world.to_global(point))):
			finish()
			return true
		if kind == "Home" and phase == "waiting" and IslandMoments.block_reason(Game,kind).is_empty():
			if event.pressed and prop.get_rect().grow(16/prop.scale.x).has_point(prop.to_local(host.habitat.world.to_global(point))):
				dragging = true
				nudge_finished=true
			elif not event.pressed and dragging:
				if event.canceled:
					cancel_drag()
					return true
				dragging = false
				if WalkArea.contains(host.habitat.puppy.walk_area,point) and point.distance_to(return_point)>50:
					Habitat.roll_to(prop,point)
					begin()
				else: prop.position = home_ball_point()
		return true
	if event is InputEventMouseMotion and dragging:
		Habitat.roll_to(prop,WalkArea.nearest(host.habitat.puppy.walk_area,(event.position-host.habitat.world.position)/host.habitat.world.scale))
		return true
	return false

func cancel_drag() -> void:
	if dragging:
		dragging = false
		prop.position = home_ball_point()

func nudge_start() -> Vector2:
	var dog=host.habitat.puppy
	return return_point+Vector2(dog.sniff_offset().x*dog.scale.x,5)

func home_ball_point() -> Vector2:
	var index=int(Game.life.moments.home)%3
	if host.size.y>host.size.x:
		return [Vector2(866,610),Vector2(940,600),Vector2(340,620)][index]
	return [Vector2(745,610),Vector2(830,600),Vector2(475,620)][index]

func _process(delta: float) -> void:
	if phase == "hands": return
	if photo_paused or Game.paused_at > 0:
		cancel_drag()
		return
	if dragging and (phase != "waiting" or not IslandMoments.block_reason(Game,kind).is_empty()):
		cancel_drag()
	elapsed += delta
	var dog = host.habitat.puppy
	if kind=="Home" and phase=="waiting" and not dragging and not nudge_finished and IslandLife.personality(Game)=="Playful" and IslandMoments.block_reason(Game,kind).is_empty():
		nudge_clock+=delta
		if nudge_clock>=2:
			var progress=clampf((nudge_clock-2.3)/.55,0,1)
			dog.illustrated_pose="Sniff" if progress<.7 else "Bow"
			var roll=progress*(2.0-progress) if not Game.reduce_motion else floorf(progress)
			Habitat.roll_to(prop,nudge_start()+Vector2(92,14)*roll)
			nudge_finished=progress>=1
	if not Game.can_explore() and phase in ["outbound","pickup","returning","release","ready"]:
		phase = "waiting"
		waypoints.clear()
		dog.returning_ball=false
		dog.fetch_mouth_down=false
		dog.turning_with_ball=false
		if kind=="Home":
			prop.position=home_ball_point()
			dog.illustrated_pose="Bow"
		dog.target = dog.position
		prop.visible = kind in ["Home","Lighthouse"]
		if kind in ["Beach","Cottage"]: reset_search()
		refresh()
	if kind=="Home" and phase=="pickup":
		pickup_clock+=delta
		if dog.pick_up_ball(prop,ball_on_floor,pickup_clock,return_point):
			dog.fetch_mouth_down=false
			dog.returning_ball=true
			dog.target=return_point
			phase="returning"
	if kind=="Home" and phase=="returning": prop.position=dog.fetch_muzzle()
	if kind=="Home" and phase=="release":
		pickup_clock+=delta
		dog.lower_ball(pickup_clock)
		var floor_point=Vector2(ball_on_floor.x,dog.position.y-prop.texture.get_height()*prop.scale.y*.45)
		var muzzle=dog.fetch_muzzle() if Game.breed=="Shiba Inu" else ball_on_floor
		if pickup_clock<.18: prop.position=muzzle
		else: Habitat.roll_to(prop,muzzle.lerp(floor_point,smoothstep(.18,.43,pickup_clock)))
		if pickup_clock>=.48:
			dog.fetch_mouth_down=false
			finish()
	if phase in ["outbound","returning"] and dog.position.distance_to(dog.target)<2:
		if not waypoints.is_empty(): dog.target = waypoints.pop_front()
		elif kind == "Home" and phase == "outbound":
			phase="pickup"
			pickup_clock=0
			dog.fetch_mouth_down=true
			dog.pickup_frame=4
			dog.sprite.flip_h=approach_left
		elif kind=="Home":
			phase="release"
			ball_on_floor=prop.position
			pickup_clock=0
			dog.returning_ball=false
			dog.fetch_mouth_down=true
			dog.pickup_frame=7
			if Game.breed=="Shiba Inu":
				dog.show_contact_frame(7,dog.travel_height())
				dog.update_upper_lip()
				prop.position=dog.fetch_muzzle()
		elif kind in ["Beach","Cottage"]:
			phase = "ready"
			dog.illustrated_pose = "Sniff"
			prop.visible = true
			if kind == "Beach":
				show_momo_sniff()
				if uncover_on_arrival:
					uncover_on_arrival=false
					finish()
					return
			refresh()
		else: finish()
	if kind == "Beach" and phase == "outbound":
		var friend = host.habitat.playmate
		friend.position = friend.position.move_toward(beach_buddy_spot(),delta*60)
	if IslandMoments.block_reason(Game,kind) != last_block and phase in ["waiting","ready"]:
		refresh()

func show_momo_sniff() -> void:
	var friend = host.habitat.playmate
	friend.texture = MomentArt.dog(IslandAdventure.BUDDIES.Momo.breed,"Sniff")
	friend.region_enabled = false
	friend.offset = Vector2(0,-friend.texture.get_height()*0.5)
	friend.scale = Vector2.ONE * ((300.0 if size.y>size.x else 270.0)/friend.texture.get_width())
	friend.flip_h = true
	friend.position = beach_buddy_spot()

func arrange() -> void:
	if not is_inside_tree() or not is_instance_valid(panel): return
	var safe = UI.safe_insets(20)
	if size.y>size.x:
		var width=size.x-safe.left-safe.right
		panel.visible=content.get_child_count()>1 and not photo_paused and phase!="hands"
		var dock_width=minf(width,368) if content.get_child(-1) is Button else width
		panel.custom_minimum_size.x=dock_width
		panel.size=Vector2(dock_width,panel.get_combined_minimum_size().y)
		panel.position=Vector2(safe.left+(width-panel.size.x)*.5,size.y-safe.bottom-panel.size.y)
		if shell_ready(): return
		var speaker=host.habitat.puppy.sprite if residents.is_empty() else residents[0]
		var bounds: Rect2=get_global_transform().affine_inverse()*speaker.get_global_transform()*speaker.get_rect()
		# Keep the lighthouse visible beside its scene caption.
		var speech_width=minf(width,402 if kind=="Lighthouse" else (470 if residents.size()==1 else 560))
		var beside=residents.size()==1 and safe.left+width-bounds.end.x>=300
		if beside: speech_width=minf(speech_width,safe.left+width-bounds.end.x-12)
		bubble.custom_minimum_size.x=speech_width
		speech.custom_minimum_size.x=speech_width-40
		bubble.size=Vector2(speech_width,bubble.get_combined_minimum_size().y)
		bubble.position.x=clampf(bounds.get_center().x-speech_width*.36,safe.left,safe.left+width-speech_width)
		var head_y=bounds.position.y
		if kind=="Home":
			# The first contact pose is drawn after layout. Reserve its full height now.
			var dog=host.habitat.puppy
			head_y=host.habitat.world.position.y+(return_point.y-dog.pose_height()*dog.scale.y*1.15)*host.habitat.world.scale.y
		bubble.position.y=maxf(safe.top+92,head_y-bubble.size.y-26)
		if beside and bubble.position.y+bubble.size.y>head_y:
			bubble.position.x=bounds.end.x+12
			bubble.position.y=maxf(safe.top+92,head_y+bounds.size.y*.13-bubble.size.y*.65)
			tail.position=Vector2(1,clampf(head_y+bounds.size.y*.13-bubble.position.y-16,4,bubble.size.y-48))
			tail.rotation=PI*.5
			return
		tail.rotation=0
		UI.clear_event_faces(bubble,[speaker] if residents.is_empty() else residents,panel,tail,92)
		return
	var width = clampf(size.x*0.28,290,350)
	var controls_left = kind in ["Cottage","Lighthouse"]
	panel.position = Vector2(safe.left if controls_left else size.x-safe.right-width,safe.top+95)
	panel.custom_minimum_size.x = width
	panel.size = Vector2(width,panel.get_combined_minimum_size().y)
	var speech_width = clampf(size.x*0.27,240,330)
	bubble.position = Vector2(maxf(panel.position.x+width+16,size.x*0.28) if controls_left else maxf(safe.left+20,size.x*0.28),safe.top+90)
	bubble.custom_minimum_size.x = speech_width
	speech.custom_minimum_size.x = speech_width-40
	bubble.size = Vector2(speech_width,bubble.get_combined_minimum_size().y)

func set_photo_mode(active: bool) -> void:
	if active:
		cancel_drag()
		photo_actor_processing = host.habitat.puppy.is_processing()
		photo_habitat_processing = host.habitat.is_processing()
	photo_paused = active
	panel.visible = not active and phase != "hands"
	bubble.visible = not active and phase != "hands" and not shell_ready()
	if is_instance_valid(hand_game): hand_game.visible = not active
	if not active: arrange.call_deferred()
	host.habitat.puppy.set_process(false if active else photo_actor_processing)
	host.habitat.set_process(false if active else photo_habitat_processing)

func _exit_tree() -> void:
	if is_instance_valid(host.habitat): host.habitat.moment_input = Callable()
