extends Control

var host: Control
var state: Dictionary
var phase="ready"
var clock=0.0
var selected=-1
var panel: PanelContainer
var speaker: PanelContainer
var words: CommandHint
var choices: VBoxContainer
var targets: Array[Button]=[]
var visit_mode=false
var recovered_item: TextureRect
var introduction: Label

func _ready() -> void:
	name="NeighborSurpriseView"
	set_meta("screen_layout_manual",true)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	state=Game.life.surprises
	visit_mode=state.kind=="Visit"
	var dog=host.habitat.puppy
	dog.controlled=true
	dog.wake_briefly()
	dog.expression_time=0
	if state.kind!="Visit":
		if state.route=="Beach": host.habitat.use_scenery(BeachStyle.BACKGROUND,"Beach Arrival")
		dog.walk_area=WalkArea.AREAS.Park
		dog.barriers.clear()
		dog.position=Vector2(640,600)
	dog.target=dog.position
	speaker=UI.card()
	add_child(speaker)
	var intro=HBoxContainer.new()
	intro.add_theme_constant_override("separation",12)
	speaker.add_child(intro)
	var person=IslandSurprises.OWNERS[state.buddy] if state.kind=="Visit" else IslandSurprises.REQUESTS[state.kind].person
	var portrait=preload("res://scripts/speaker_face.gd").new()
	portrait.speak(person)
	portrait.material=UI.resident_cutout()
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size=Vector2(118,114)
	portrait.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	intro.add_child(portrait)
	introduction=UI.label(person+"’s little visit" if visit_mode else person,29,UI.TEAL)
	introduction.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var speech=UI.column(4)
	speech.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	speech.alignment=BoxContainer.ALIGNMENT_CENTER
	intro.add_child(speech)
	speech.add_child(introduction)
	recovered_item=TextureRect.new()
	recovered_item.name="RecoveredItem"
	recovered_item.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	recovered_item.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	recovered_item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	recovered_item.texture=IslandSurprises.request_picture(state.kind)
	add_child(recovered_item)
	panel=UI.card()
	# Keep the speaker, question and answers in one reading group.
	if not visit_mode:
		speaker.remove_child(intro)
		var request_block=UI.column(6)
		speaker.add_child(request_block)
		request_block.add_child(intro)
		request_block.add_child(panel)
		panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	else:
		add_child(panel)
	var content=UI.column(10)
	panel.add_child(content)
	words=UI.hint_label("",23)
	if visit_mode: content.add_child(words)
	else: speech.add_child(words)
	choices=UI.column(8)
	content.add_child(choices)
	for i in 3:
		var button=UI.button("",inspect.bind(i),Color("fff0bd"))
		button.icon=preload("res://assets/manga/goods/welcome_parcel.svg") if state.kind=="Parcel" else preload("res://assets/manga/ui/leaf.svg")
		if state.kind!="Parcel" and state.route=="Beach": button.icon=preload("res://assets/manga/ui/shell.svg")
		button.expand_icon=true
		button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		button.tooltip_text="Sniff the "+["left","middle","right"][i]+(" parcel" if state.kind=="Parcel" else " spot")
		button.accessibility_name=button.tooltip_text
		add_child(button)
		targets.append(button)
	if state.kind=="Visit":
		dog.home_interactions=false
		dog.barriers.clear()
		dog.bed_barrier=Rect2()
		if host.habitat.decor_sprites.has("Feed"): host.habitat.decor_sprites.Feed.visible=false
		host.habitat.visiting_buddy=state.buddy
		host.habitat.surprise_guest_key=state.buddy
		host.habitat.show_playmate()
		var familiar=int(Game.life.adventure.buddies.get(state.buddy,{}).get("visits",0))>=2
		host.habitat.playmate.position=WalkArea.destination(dog.walk_area,dog.active_barriers(),Vector2(745 if familiar else 835,560))
		if familiar:
			host.habitat.playmate.texture=Art.expression_texture(IslandAdventure.BUDDIES[state.buddy].breed,"Greet")
			host.habitat.playmate.offset=Vector2(0,-host.habitat.playmate.texture.get_height()*.5)
			host.habitat.playmate.scale=Vector2.ONE*(170.0/host.habitat.playmate.texture.get_height())
	resized.connect(func(): arrange.call_deferred())
	speaker.minimum_size_changed.connect(func(): arrange.call_deferred())
	panel.minimum_size_changed.connect(func(): arrange.call_deferred())
	refresh()

func add_action(text: String, action: Callable, icon: Texture2D) -> void:
	var button=UI.location_button(text,icon,action,Color("c8eddd"))
	button.custom_minimum_size=Vector2(0,86)
	choices.add_child(button)

func refresh(message: String = "") -> void:
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	for target in targets: target.visible=state.kind in IslandSurprises.REQUESTS and state.step==1 and phase=="ready"
	recovered_item.visible=state.kind in IslandSurprises.REQUESTS and state.step==2
	if phase=="done":
		host.set_event_finished(true)
		words.text=message
		add_action("Back to "+host.event_origin,host.go_back,UI.place_icon(host.event_origin))
	elif state.kind=="Visit":
		words.text=IslandSurprises.info(Game).text+" Choose a quiet hello or a longer ball game."
		add_action("A quick, quiet hello",start_visit.bind("Hello"),preload("res://assets/manga/ui/heart.svg"))
		add_action("Go play Fetch together",start_visit.bind("Fetch"),preload("res://assets/manga/ui/play.svg"))
	elif state.step==0:
		words.text="Where should we look for "+IslandSurprises.REQUESTS[state.kind].object+"?"
		add_action("Search the Park",choose_route.bind("Park"),UI.place_icon("Park"))
		add_action("Search the Beach",choose_route.bind("Beach"),UI.place_icon("Beach"))
	elif state.step==1:
		var prompt="Tap a parcel for "+Game.puppy_name+" to sniff." if state.kind=="Parcel" else "Tap a spot for "+Game.puppy_name+" to sniff."
		words.text=message if not message.is_empty() else prompt
	else:
		var spec: Dictionary=IslandSurprises.REQUESTS[state.kind]
		introduction.text=spec.person+" is waiting for us"
		words.text=message if not message.is_empty() else "Found "+spec.object+"! Let's bring it back to "+spec.person+"."
		add_action("Return to "+spec.person,host.return_neighbor_item,UI.place_icon(spec.place))
	arrange.call_deferred()

func choose_route(place: String) -> void:
	if IslandSurprises.choose_route(Game,place): host.show_page("Surprise")
	else: words.text="A little rest first. Your clue is safely saved."

func start_visit(kind: String) -> void:
	if not IslandSurprises.choose_visit(Game,kind):
		words.text="A little rest first. Your friend can wait."
		return
	if kind=="Fetch":
		host.start_activity("Fetch",host.event_origin)
		return
	phase="hello"
	clock=0
	for child in choices.get_children(): child.disabled=true
	host.habitat.puppy.celebrate_success()
	words.text="A little sniff, a soft tail wag, and a friendly hello."

func target_point(index: int) -> Vector2:
	return WalkArea.destination(host.habitat.puppy.walk_area,host.habitat.puppy.active_barriers(),[Vector2(420,610),Vector2(640,625),Vector2(860,600)][index])

func inspect(index: int) -> void:
	if phase!="ready" or state.step!=1 or index<0 or index>=targets.size() or Game.paused_at>0 or get_meta("dialog_paused",false) or not Game.can_explore(): return
	phase="approach"
	selected=index
	host.habitat.puppy.target=target_point(index)
	for target in targets: target.disabled=true
	if state.kind=="Parcel":
		words.text=Game.puppy_name+" follows the scent…"
		for target in targets: target.hide()
		recovered_item.show()
		arrange()

func _process(delta: float) -> void:
	if Game.paused_at>0 or get_meta("dialog_paused",false): return
	if phase in ["hello","approach","sniff"] and not Game.can_explore():
		phase="ready"
		host.habitat.puppy.target=host.habitat.puppy.position
		for target in targets: target.disabled=false
		refresh("A little rest first. This visit and your clues will wait.")
		return
	clock+=delta
	if phase=="hello" and clock>=1.5:
		var result=IslandSurprises.finish_visit(Game,"Hello")
		if result.ok: phase="done"
		refresh(result.text)
	elif phase=="approach" and host.habitat.puppy.position.distance_to(target_point(selected))<3:
		phase="sniff"
		clock=0
		var dog=host.habitat.puppy
		dog.target=dog.position
		dog.begin_expression("Sniff",0.95)
		if state.kind=="Parcel":
			dog.attention_left=recovered_item.get_global_rect().get_center().x<dog.global_position.x
			dog.attention_time=0.95
	elif phase=="sniff" and clock>=0.95:
		var result=IslandSurprises.search(Game,selected)
		phase="ready"
		for target in targets: target.disabled=false
		var dog=host.habitat.puppy
		if state.kind=="Parcel":
			if result.ok:
				dog.begin_expression("Found parcel",2.3)
				Sound.play_effect("happy",-27)
			else:
				dog.notice_point(target_point(IslandSurprises.scent_spot(Game)))
		elif result.ok: dog.celebrate_success()
		refresh(result.text)

func arrange() -> void:
	if not is_inside_tree() or not is_instance_valid(panel): return
	var safe=UI.safe_insets(20)
	var portrait=size.y>size.x
	var width=minf(680,size.x-safe.left-safe.right) if portrait else minf(430,(size.x-safe.left-safe.right-28)*.5)
	words.custom_minimum_size.x=maxf(1,width-40-(0 if visit_mode else 130))
	speaker.size=Vector2(width,speaker.get_combined_minimum_size().y)
	speaker.position=Vector2((size.x-width)*.5 if portrait else safe.left,safe.top+92)
	if visit_mode:
		panel.size=Vector2(width,panel.get_combined_minimum_size().y)
		panel.position=Vector2(safe.left if portrait else size.x-safe.right-width,size.y-safe.bottom-panel.size.y if portrait else safe.top+92)
	var dog=host.habitat.puppy
	if visit_mode:
		var floor_y=panel.position.y-26 if portrait else size.y-safe.bottom-16
		var top=speaker.get_rect().end.y+30 if portrait else maxf(speaker.get_rect().end.y,panel.get_rect().end.y)+25
		var height=minf(260*PuppyActor.SCENE_ZOOM if portrait else 240,maxf(100,floor_y-top))
		var factor=maxf(.01,host.habitat.world.scale.x)
		dog.scale=Vector2.ONE*minf(1.0,height/maxf(1,dog.awake_height()*factor))
		dog.screen_width_limit=size.x*(.4*PuppyActor.SCENE_ZOOM if portrait else .23)/(factor*dog.scale.x)
		dog.fit_screen_width()
		dog.position=host.habitat.world.to_local(Vector2(size.x*(.27 if portrait else .4),floor_y))
		dog.target=dog.position
		dog.walk_area=PackedVector2Array([dog.position+Vector2(-1,-1),dog.position+Vector2(1,-1),dog.position+Vector2(1,1),dog.position+Vector2(-1,1)])
		var friend=host.habitat.playmate
		if is_instance_valid(friend):
			var friend_size=friend.get_rect().size
			friend.scale=Vector2.ONE*minf(height/(friend_size.y*factor),size.x*(.4 if portrait else .23)/(friend_size.x*factor))
			friend.position=host.habitat.world.to_local(Vector2(size.x*(.74 if portrait else .66),floor_y))
	elif host.habitat.location!="Home":
		dog.scale=Vector2.ONE*(PuppyActor.SCENE_ZOOM*minf(2.3,280.0/maxf(1,dog.awake_height()*host.habitat.world.scale.y)) if portrait else 1.0)
		dog.screen_width_limit=size.x*.42*PuppyActor.SCENE_ZOOM/maxf(.01,host.habitat.world.scale.y*dog.scale.x) if portrait else INF
	if recovered_item.visible:
		var item_width=minf(size.x*.25,176)
		recovered_item.size=Vector2.ONE*item_width
		var inspecting=state.kind=="Parcel" and phase in ["approach","sniff"]
		var feet=host.habitat.world.to_global(target_point(selected) if inspecting else dog.position)
		var right=size.x-safe.right-item_width
		var x=feet.x+item_width*.56 if feet.x<size.x*.5 else feet.x-item_width*1.56
		var y=feet.y-item_width
		if inspecting:
			var sniff=MomentArt.dog(Game.breed,"Sniff",dog.outfit_equipped())
			var sniff_width=minf(dog.pose_height()*.68*sniff.get_size().aspect(),dog.available_sprite_width())*dog.global_scale.x
			var nose_offset=sniff_width*.36
			x=feet.x+nose_offset-item_width*.13 if feet.x<size.x*.5 else feet.x-nose_offset-item_width*.87
			y=feet.y-sniff_width/sniff.get_size().aspect()*.10-item_width*.73
		var top=speaker.get_rect().end.y+8
		var bottom=size.y-safe.bottom
		recovered_item.position=Vector2(clampf(x,safe.left,right),clampf(y,top,maxf(top,bottom-item_width)))
	if visit_mode or state.step!=1: return
	var lower=speaker.get_rect().end.y+10
	var upper=size.y-safe.bottom
	var lane=(size.x-safe.left-safe.right)/3.0
	var side=maxf(1,minf(152,minf(lane-10,upper-lower)))
	for i in targets.size():
		var point=host.habitat.world.to_global(target_point(i))
		var left=safe.left+i*lane
		var button=targets[i]
		button.add_theme_constant_override("icon_max_width",roundi(side*.84))
		button.custom_minimum_size=Vector2.ONE*side
		button.size=button.custom_minimum_size
		var y=point.y+8 if portrait else point.y-side
		button.position=Vector2(clampf(point.x-side*.5,left,left+lane-side),clampf(y,lower,maxf(lower,upper-side)))
