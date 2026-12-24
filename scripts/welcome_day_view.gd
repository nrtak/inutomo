extends Control

var host: Control
var entry_place = "Home"
var portrait: ResidentPortrait
var speech_panel: PanelContainer
var speech: CommandHint
var actions_panel: PanelContainer
var action_scroll: ScrollContainer
var content: VBoxContainer
var picnic_button: Button
var repeat_button: Button
var feedback = ""
var tail: Polygon2D
var shown_state = ""

func _ready() -> void:
	name = "WelcomeDayView"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	entry_place = host.event_origin
	portrait = ResidentPortrait.new()
	portrait.configure(Art.NORA)
	portrait.frames = [MomentArt.resident("Nora")]
	portrait.frame_index = 0
	portrait.texture = portrait.frames[0]
	add_child(portrait)
	speech_panel = UI.card()
	speech_panel.name = "NoraSpeech"
	speech_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var speech_style = UI.style(Color("fff6e5"), 30)
	speech_style.content_margin_left = 16
	speech_style.content_margin_right = 16
	speech_style.content_margin_top = 10
	speech_style.content_margin_bottom = 10
	speech_panel.add_theme_stylebox_override("panel", speech_style)
	add_child(speech_panel)
	var words = UI.column(4)
	speech_panel.add_child(words)
	if host.size.y<=host.size.x: words.add_child(UI.label("Nora",23,UI.TEAL_INK))
	speech = UI.hint_label("", 21)
	words.add_child(speech)
	tail = Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(0,0),Vector2(-18,19),Vector2(30,0)])
	tail.color = Color("fff6e5")
	speech_panel.add_child(tail)
	var outline = Line2D.new()
	outline.points = tail.polygon
	outline.default_color = UI.INK
	outline.width = 2
	outline.antialiased = true
	tail.add_child(outline)
	actions_panel = UI.card()
	actions_panel.name = "WelcomeActions"
	if host.size.y>host.size.x:
		var paper=UI.style(BeachStyle.PAPER)
		paper.set_border_width_all(0)
		paper.content_margin_top=8
		paper.content_margin_bottom=8
		actions_panel.add_theme_stylebox_override("panel",paper)
	add_child(actions_panel)
	action_scroll = ScrollContainer.new()
	action_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	actions_panel.add_child(action_scroll)
	content = UI.column(9)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_scroll.add_child(content)
	content.minimum_size_changed.connect(arrange,CONNECT_DEFERRED)
	resized.connect(arrange)
	speech.minimum_size_changed.connect(arrange)
	Game.changed.connect(refresh_deferred)
	host.habitat.welcome_ball_rolled.connect(finish_ball_game)
	host.habitat.visiting_buddy = "Momo"
	var tall=host.size.y>host.size.x
	var adult_height=BeachStyle.story_adult_height(host.size,host.habitat.world.scale.y)
	host.habitat.playmate_height = adult_height*BeachStyle.STORY_FRIEND_RATIO if tall else 205.0
	host.habitat.show_playmate()
	var dog = host.habitat.puppy
	var dog_height=BeachStyle.story_dog_height(adult_height,Game.growth_fraction()) if tall else 210.0
	if tall:
		dog.position=Vector2(632,580)
		dog.target=dog.position
		dog.decision=3600
		host.habitat.ball_origin=Vector2(748,610)
		host.habitat.playmate_name.hide()
	dog.scale = Vector2.ONE * (dog_height/dog.awake_height())
	dog.reaction_above_head = true
	host.habitat.puppy.wake_briefly()
	refresh()

func refresh_deferred() -> void:
	var snapshot = str(Game.life.welcome_day) + Game.activity_block_reason()
	if snapshot != shown_state:
		shown_state = snapshot
		refresh.call_deferred()

func refresh() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	shown_state = str(Game.life.welcome_day) + Game.activity_block_reason()
	picnic_button = null
	repeat_button = null
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	var state: Dictionary = Game.life.welcome_day
	if state.started: host.event_origin=state.get("origin","Home")
	host.set_event_finished(state.picnic_step==3)
	if size.x>=size.y: content.add_child(UI.label("Island Welcome Day", 27, UI.TEAL))
	if not state.started:
		speech.set_hint("Will you and " + Game.puppy_name + " join our picnic?")
		add_action("Join the picnic", preload("res://assets/manga/goods/woven_picnic_basket.webp"), accept_invitation)
	elif state.picnic_step == 3:
		speech.set_hint(feedback if not feedback.is_empty() else "Momo has a friend to visit now. There's always a place for you both here.")
		if size.y>size.x:
			if Game.save_error.is_empty() and state.picnics==1: speech.set_hint("A plush for Home! Momo can come over to play now.")
		else:
			content.add_child(UI.label("Our picnic memory", 23, UI.TEAL))
			content.add_child(UI.label("A cuddle plush for Home.\nMomo can come over to play.", 21))
			add_action("Back to "+host.event_origin,UI.place_icon(host.event_origin),host.go_back)
		add_action("Invite Momo Home", Art.dog_pose(IslandAdventure.BUDDIES.Momo.breed), invite_home).get_meta("picture").material=UI.buddy_ink("Momo")
		add_action("A light for everyone", preload("res://assets/manga/ui/lighthouse.svg"), host.request_page.bind("Moment:Lighthouse"), Color("f9d8e2"))
		repeat_button = add_action("Picnic together again", preload("res://assets/manga/ui/heart.svg"), repeat_picnic, Color("fff0bd"))
	elif WelcomeDay.prepared(state):
		speech.set_hint(feedback if not feedback.is_empty() else "Everyone helped make this day. Momo's waiting to say hello!")
		var captions = ["Welcome Momo", "Call and roll the ball", "Share our picnic"]
		var icons = ["heart", "play", "treat"]
		if size.y<=size.x: content.add_child(UI.label(["A familiar friend", "A skill to share", "A place for both of you"][state.picnic_step], 23, UI.TEAL))
		if host.habitat.welcome_roll_ready and not Game.can_explore():
			host.habitat.end_welcome_roll()
		if host.habitat.welcome_roll_ready and state.picnic_step == 1:
			speech.set_hint("Here comes " + Game.puppy_name + "! Drag the ball toward Momo, or tap Roll to Momo.")
			picnic_button = add_action("Roll to Momo", preload("res://assets/manga/ui/play.svg"), finish_ball_game)
		else:
			picnic_button = add_action(captions[state.picnic_step], load("res://assets/manga/ui/" + icons[state.picnic_step] + ".svg"), enjoy_picnic)
		var reason = Game.activity_block_reason()
		if not reason.is_empty():
			if size.y>size.x: speech.set_hint(reason + ". We'll wait for you.")
			else: content.add_child(UI.label(reason + ". We'll wait for you.", 21))
			add_action("Rest at Home", preload("res://assets/manga/ui/rest.svg"), host.request_page.bind("Home"), Color("e1d9f6"))
	else:
		speech.set_hint("Let's get ready for the picnic together.")
		if size.y<=size.x: content.add_child(UI.label("Getting ready together", 22))
		preparation("Practice Come with Ben", "lesson", "training_treat", host.start_welcome_lesson)
		preparation("Meet Momo at the Club", "momo", "heart", meet_momo)
		preparation("Pack treats with June", "treats", "treat", host.request_page.bind("Shop"))
		preparation("Play at Kai's beach", "beach", "shell", host.request_page.bind("Beach"))
		if size.y<=size.x: content.add_child(UI.label("No rush. Your progress stays saved.", 19, UI.TEAL))
	arrange.call_deferred()

func add_action(caption: String, picture: Texture2D, action: Callable, color: Color = Color("c8eddd")) -> Button:
	var button = UI.location_button(caption, picture, action, color)
	button.custom_minimum_size = Vector2(0, 68)
	button.add_theme_font_size_override("font_size", 1)
	button.get_meta("caption").add_theme_font_size_override("font_size", 21)
	button.get_meta("picture").offset_right = 62
	button.get_meta("caption").offset_left = 72
	UI.add_event_action(content,button)
	if size.y>size.x:
		var grid=button.get_parent() as GridContainer
		grid.columns=grid.get_child_count()
		var narrow=size.x<540
		UI.dock_icon(button,"",86 if narrow else 126)
		var label=button.get_meta("caption")
		var task=caption.trim_prefix("✓ ")
		var short={"Practice Come with Ben":"Practice","Meet Momo at the Club":"Meet Momo","Pack treats with June":"Pack treats","Play at Kai's beach":"Beach","Invite Momo Home":"Invite Momo","A light for everyone":"Lighthouse","Picnic together again":"Play again"}.get(task,task)
		if narrow: short={"Meet Momo":"Momo","Pack treats":"Treats","Practice":"Come","Lighthouse":"Light","Play again":"Again","Invite Momo":"Invite"}.get(short,short)
		label.text=("✓ " if task!=caption else "")+short
		label.add_theme_font_size_override("font_size",16 if narrow else 22)
		button.accessibility_name=caption
	return button

func preparation(caption: String, key: String, icon: String, action: Callable) -> void:
	var done: bool = Game.life.welcome_day[key]
	var button = add_action(("✓ " if done else "") + caption, load("res://assets/manga/ui/" + icon + ".svg"), action, Color("c8eddd") if done else Color("c2ecf4"))
	button.disabled = done

func accept_invitation() -> void:
	feedback = WelcomeDay.begin(Game,entry_place)
	refresh()

func meet_momo() -> void:
	var reply = IslandAdventure.choose_buddy(Game, "Momo")
	if IslandAdventure.companion(Game) == "Momo":
		host.request_page("Life:Playdate")
	else:
		host.show_feedback(reply)

func enjoy_picnic() -> void:
	if Game.life.welcome_day.picnic_step == 1 and Game.can_explore() and Game.cooldowns.get("WelcomePicnic", 0) <= 0:
		feedback = ""
		host.habitat.prepare_welcome_roll()
		refresh()
		return
	advance_picnic()

func finish_ball_game() -> void:
	if not host.habitat.welcome_roll_ready or Game.life.welcome_day.picnic_step != 1:
		return
	host.habitat.end_welcome_roll()
	advance_picnic()

func advance_picnic() -> void:
	var result = WelcomeDay.picnic_action(Game)
	feedback = result.text if Game.save_error.is_empty() else Game.save_error
	if result.ok:
		if Game.save_error.is_empty():
			feedback = ["Momo knows you now! Look at those happy tails.", "A lovely recall! Momo rolls the ball back for another turn.", "You're part of the island now. There's always a place for you both."][result.step - 1]
		host.habitat.animate_welcome_picnic(result.step)
	refresh()

func repeat_picnic() -> void:
	if WelcomeDay.repeat_picnic(Game,entry_place):
		feedback = "Another little day together. Momo is happy you came back!"
		refresh()

func invite_home() -> void:
	if WelcomeDay.invite_momo(Game):
		host.request_page("Home")

func arrange() -> void:
	if not is_inside_tree() or not is_instance_valid(actions_panel) or not is_instance_valid(speech_panel) or not is_instance_valid(content):
		return
	var safe = UI.safe_insets(20)
	if size.y>size.x:
		var width=size.x-safe.left-safe.right
		var single=content.get_child_count()==1 and content.get_child(0).get_child_count()==1
		var dock_width=minf(width,368) if single else width
		actions_panel.size=Vector2(dock_width,content.get_combined_minimum_size().y+16)
		actions_panel.position=Vector2(safe.left+(width-dock_width)*.5,size.y-safe.bottom-actions_panel.size.y)
		var world=host.habitat.world
		var portrait_height=BeachStyle.story_adult_height(size,world.scale.y)*world.scale.y
		portrait.size=Vector2(portrait_height*portrait.texture.get_width()/portrait.texture.get_height(),portrait_height)
		var feet=world.position+Vector2(330,546)*world.scale
		portrait.position=Vector2(maxf(safe.left,feet.x-portrait.size.x*.5),feet.y-portrait_height)
		var speech_width=minf(width,470)
		speech_panel.custom_minimum_size.x=speech_width
		speech.custom_minimum_size.x=speech_width-32
		speech_panel.size=Vector2(speech_width,speech_panel.get_combined_minimum_size().y)
		speech_panel.position=Vector2(safe.left,maxf(safe.top+92,portrait.position.y-speech_panel.size.y-26))
		UI.clear_event_faces(speech_panel,[portrait],actions_panel,tail,92)
		return
	var width = clampf(size.x * 0.29, 295, 370)
	actions_panel.position = Vector2(size.x - safe.right - width, safe.top + 100)
	actions_panel.size = Vector2(width, minf(content.get_combined_minimum_size().y + 32, maxf(120, size.y - safe.top - safe.bottom - 116)))
	action_scroll.custom_minimum_size.x = width - 40
	var speech_width = clampf(size.x * 0.26, 245, 320)
	speech_panel.position = Vector2(maxf(safe.left + 135, size.x * 0.27), safe.top + 90)
	speech_panel.custom_minimum_size.x = speech_width
	speech.custom_minimum_size.x = speech_width - 32
	speech_panel.size = Vector2(speech_width, speech_panel.get_combined_minimum_size().y)
	tail.position = Vector2(14, speech_panel.size.y - 2)
	var height = 340.0 * host.habitat.world.scale.y
	var portrait_width = height * portrait.texture.get_width() / portrait.texture.get_height()
	portrait.size = Vector2(portrait_width, height)
	var feet = host.habitat.world.position + Vector2(250,625)*host.habitat.world.scale
	portrait.position = Vector2(feet.x-portrait_width*0.5, feet.y-height)

func _process(_delta: float) -> void:
	if is_instance_valid(picnic_button):
		picnic_button.disabled = not Game.can_explore() or Game.cooldowns.get("WelcomePicnic", 0) > 0
		UI.button_wait(picnic_button, Game.cooldowns.get("WelcomePicnic", 0), 3.2)
	if is_instance_valid(repeat_button):
		repeat_button.disabled = Game.cooldowns.get("WelcomePicnic", 0) > 0
