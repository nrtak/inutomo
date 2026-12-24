extends HBoxContainer

var host: Control
var mode = "Dog"
var feedback = ""
var training_buttons: Dictionary = {}
var lesson_command = ""
var shown_day = ""
var shown_health = ""
var beach_mode = ""
var entry_place = "Home"
var shown_daily = ""
var shown_event = ""
var content: VBoxContainer
var album_overlay: Control
var beach_props: Control
var beach_panel: PanelContainer
var beach_layout: VBoxContainer
var beach_status: Label
var beach_scroller: ScrollContainer
const MODES = ["Dog", "Wardrobe", "Training", "Friends", "Finds", "Home", "Events", "Photos"]

func _ready() -> void:
	entry_place = host.event_origin
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.resized.connect(arrange_beach)
	render()

func _process(_delta: float) -> void:
	if mode in ["Playdate", "Deliveries", "Events", "Beach Activities", "Daily", "Dog Friends", "Stories", "Friends"] and shown_day != IslandLife.today():
		feedback = ""
		render()
	if mode == "Events" and shown_event != str(Game.life.daily) + str(Game.life.event_claimed) + str(Game.life.festivals):
		render()
	if mode == "Daily" and shown_daily != daily_snapshot():
		render()
	if mode == "Health Record" and shown_health != health_snapshot():
		render()
	if mode == "Playdate" and is_instance_valid(content):
		var busy = host.habitat.playdate_busy() or not Game.can_explore()
		for button in content.find_children("*","Button",true,false):
			if button.has_meta("playdate"):
				button.disabled = busy or Game.cooldowns.get("Playdate", 0) > 0
			elif button.has_meta("shared_buddy"):
				button.disabled = busy or Game.life.adventure.buddies.get(button.get_meta("shared_buddy"),{}).get("bonus_day","")>=IslandLife.today()
	if mode == "Beach Activities" and is_instance_valid(content):
		var reason = Game.activity_block_reason()
		if is_instance_valid(beach_status):
			beach_status.text = reason+"." if not reason.is_empty() else ""
			beach_status.visible = not reason.is_empty()
		var blocked=Game.cooldowns.get("Beach",0)>0 or not Game.can_explore()
		for prop in beach_props.get_children():
			prop.disabled=blocked
			prop.self_modulate.a=.48 if blocked else 1.0
		for button in content.find_children("*","Button",true,false):
			if button.has_meta("beach_action"):
				button.disabled = blocked
				button.tooltip_text = reason if not reason.is_empty() else ("A short breather before the next turn." if button.disabled else button.text)
	for command in training_buttons:
		var button: Button = training_buttons[command]
		button.disabled = Game.cooldowns.get("Training", 0) > 0 or not Game.can_explore()
		UI.button_wait(button, Game.cooldowns.get("Training", 0), 20.0)

func choose(value: String) -> void:
	if value == mode: return
	if is_instance_valid(host.habitat):
		host.habitat.puppy.preview_accessory = ""
	host.request_page("Life:"+value)

func daily_snapshot() -> String:
	return str([IslandJourney.next(Game),Game.life.surprises,Game.life.check_in])

func health_snapshot() -> String:
	return PuppyHealth.status(Game) + PuppyHealth.advice(Game) + str(Game.health.history.size())

func render() -> void:
	shown_event = str(Game.life.daily) + str(Game.life.event_claimed) + str(Game.life.festivals)
	shown_daily = daily_snapshot() if mode=="Daily" else ""
	shown_day = IslandLife.today()
	shown_health = health_snapshot()
	training_buttons.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var compact = mode in ["Wardrobe", "Home", "Training", "Playdate", "Beach Activities"]
	var portrait=host.size.y>host.size.x
	var fitted=portrait and (compact or mode in ["Dog","Daily","Club Plans","Photos","Finds","Dog Friends","Stories"])
	var sidebar=compact and not portrait
	if is_instance_valid(host.habitat):
		host.habitat.view_offset.x = -minf(220, host.size.x * 0.16) if sidebar else 0.0
		if mode!="Beach Activities" or not host.habitat.ball.visible:
			host.habitat._resize_world()
	if sidebar:
		var space = Control.new()
		space.mouse_filter = Control.MOUSE_FILTER_IGNORE
		space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(space)
	var panel = UI.card()
	panel.custom_minimum_size.x = 440 if sidebar else 0
	if fitted or mode in ["Events","Deliveries","Health Record","Lantern"]:
		panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END if sidebar else Control.SIZE_EXPAND_FILL
	add_child(panel)
	if portrait and mode in ["Training","Playdate","Beach Activities"]:
		panel.size_flags_vertical=Control.SIZE_SHRINK_END
		panel.add_theme_stylebox_override("panel",UI.style(BeachStyle.PAPER,32))
	var layout = UI.column(10)
	layout.custom_minimum_size.x = 400 if sidebar else 0
	panel.add_child(layout)
	if mode == "Beach Activities":
		beach_panel = panel
		beach_layout = layout
		if not portrait:
			var box = UI.style(BeachStyle.PAPER,24)
			box.border_color = BeachStyle.INK
			panel.add_theme_stylebox_override("panel",box)
	var top = HBoxContainer.new()
	layout.add_child(top)
	var title = UI.label({"Club Plans":"Club events & stories", "Dog": "Your Puppy" if Game.is_puppy() else "Your Dog", "Wardrobe": "Wardrobe", "Home": "Home Décor", "Finds": "Walk Keepsakes", "Photos": "Photo Album", "Daily": "To-do Today", "Dog Friends":"Dog Friends", "Stories":"Island Stories"}.get(mode, mode), 28, UI.TEAL)
	if mode == "Beach Activities":
		title.text = {"Shells":"Find shells","Cleanup":"Beach cleanup","Sand Fetch":"Sand fetch"}.get(beach_mode,"Beach activities")
		title.add_theme_color_override("font_color",BeachStyle.INK)
		if portrait and beach_mode.is_empty(): top.hide()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	if mode in ["Deliveries","Health Record","Lantern","Training","Wardrobe","Daily","Playdate","Events"] or (portrait and mode=="Dog"): top.hide()
	elif host.page=="Life:"+mode and mode in ["Home","Photos","Finds","Dog","Friends","Dog Friends","Stories"]: top.hide()
	var tabs = GridContainer.new()
	tabs.visible = mode in MODES and mode != "Events" and not compact and (not portrait or mode=="Dog")
	tabs.columns = 4
	tabs.add_theme_constant_override("h_separation", 5)
	tabs.add_theme_constant_override("v_separation", 5)
	layout.add_child(tabs)
	for section in MODES:
		var icon_name: String = {"Dog": "club", "Wardrobe": "bandana_coral", "Training": "training_treat", "Friends": "heart", "Finds": "shell", "Home": "home", "Events": "sunset", "Photos": "camera"}[section]
		var tab = UI.icon_button(section, load("res://assets/manga/ui/" + icon_name + ".svg"), choose.bind(section), Color("ffe0a0") if section == mode else Color("c2ecf4"))
		tab.custom_minimum_size = Vector2(0, 72)
		tab.get_meta("caption").add_theme_font_size_override("font_size", 20)
		tab.get_meta("caption").autowrap_mode = TextServer.AUTOWRAP_OFF
		tab.get_meta("caption").text = {"Wardrobe": "Style", "Home": "Décor"}.get(section, section)
		tab.add_theme_font_size_override("font_size", 16)
		UI.style_control(tab,UI.PRIMARY if section==mode else Color("e6f1ed"),true)
		tab.get_meta("caption").add_theme_color_override("font_color",UI.ON_PRIMARY if section==mode else UI.CONTROL_INK)
		tabs.add_child(tab)
	var scroll = preload("res://scripts/remembered_list.gd").new() if mode=="Friends" else ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if mode == "Events":
		scroll.custom_minimum_size.y = minf(740,host.size.y*.42) if portrait else 400
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	if mode == "Beach Activities":
		beach_scroller = scroll
	content = UI.column(12)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	if (fitted and mode!="Beach Activities") or mode in ["Deliveries","Health Record","Lantern"]:
		var list = content
		var share=.36 if compact else .66
		match mode:
			"Training","Playdate": share=.265
			"Dog": share=.235
			"Stories": share=.78
			"Health Record","Deliveries","Lantern": share=.42
		var fit = func():
			scroll.custom_minimum_size.y=minf(list.get_combined_minimum_size().y,host.size.y*share)
		list.minimum_size_changed.connect(fit)
	match mode:
		"Dog": dog_page()
		"Wardrobe": wardrobe()
		"Training": training()
		"Playdate": playdate()
		"Health Record": health_record()
		"Lantern": lantern()
		"Deliveries": deliveries()
		"Beach Activities": beach_activities()
		"Daily": daily_card()
		"Friends": friends()
		"Finds": finds()
		"Home": decorating()
		"Events": events()
		"Club Plans": club_plans()
		"Photos": photos()
		"Dog Friends": dog_friends()
		"Stories": stories()
	if mode=="Friends":
		scroll.bookmarks = host.list_bookmarks
		scroll.open_section("Friends")
	if mode == "Beach Activities":
		arrange_beach()
		content.minimum_size_changed.connect(arrange_beach)

func arrange_beach() -> void:
	if mode != "Beach Activities" or not is_instance_valid(beach_panel) or not is_instance_valid(beach_layout):
		return
	var portrait=host.size.y>host.size.x
	beach_panel.size_flags_vertical=Control.SIZE_SHRINK_END if portrait else Control.SIZE_SHRINK_BEGIN
	var width = 0 if portrait else BeachStyle.column_width(host.size,UI.safe_insets())
	beach_panel.custom_minimum_size.x = width
	beach_layout.custom_minimum_size.x = maxf(0,width-40)
	if is_instance_valid(beach_scroller) and is_instance_valid(content):
		var safe = UI.safe_insets()
		var chrome = beach_panel.get_theme_stylebox("panel").get_minimum_size().y
		var title=beach_layout.get_child(0)
		if title.visible: chrome+=title.get_combined_minimum_size().y+beach_layout.get_theme_constant("separation")
		var available = host.size.y*.28 if portrait else host.size.y-safe.top-safe.bottom-84
		beach_scroller.custom_minimum_size.y = minf(content.get_combined_minimum_size().y,maxf(96,available-chrome))

func tile(text: String, icon: Texture2D, action: Callable, color: Color = Color("c8eddd")) -> Button:
	var row = mode in ["Beach Activities","Daily"]
	var button = UI.location_button(text,icon,action,color) if row else UI.icon_button(text, icon, action, color)
	button.custom_minimum_size.y = 102
	if row:
		BeachStyle.style_button(button,color)
		button.custom_minimum_size.x = 0
		button.custom_minimum_size.y = 76
		button.get_meta("picture").offset_right = 82
		button.get_meta("caption").offset_left = 90
		button.get_meta("caption").add_theme_font_size_override("font_size",22)
	if mode=="Beach Activities" and host.size.y>host.size.x:
		var grid=content.get_node_or_null("BeachChoices")
		if grid==null:
			grid=GridContainer.new()
			grid.name="BeachChoices"
			grid.columns=2
			content.add_child(grid)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.get_child(2).hide()
		UI.dock_icon(button,"",86 if host.size.x<540 else 116)
		var caption=button.get_meta("caption")
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var key=text.trim_suffix(" · Done today")
		var short={"Beach cleanup":"Cleanup","Roll the ball":"Roll","Pearl shell":"Shell","Find shells":"Shells"}.get(key,key)
		caption.text=("✓ " if key!=text else "")+short
		caption.add_theme_font_size_override("font_size",16 if host.size.x<540 else 21)
		button.accessibility_name=text
		grid.add_child(button)
		grid.columns=grid.get_child_count() if host.size.x>=540 else mini(2,grid.get_child_count())
	else:
		content.add_child(button)
	return button

func respond(text: String) -> void:
	feedback = text
	render()
	host.show_feedback(text)

func dog_page() -> void:
	content.add_theme_constant_override("separation",6)
	var identity=HBoxContainer.new()
	content.add_child(identity)
	var personality=UI.label(Game.puppy_name + " is " + IslandLife.personality(Game).to_lower() + ".", 27, UI.TEAL)
	personality.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	identity.add_child(personality)
	var bond=UI.label(IslandConnections.bond_name(Game),22,UI.TEAL)
	bond.autowrap_mode=TextServer.AUTOWRAP_OFF
	identity.add_child(bond)
	var descriptions = {"Curious": "Always sniffing for a new discovery.", "Cuddly": "Happiest with gentle pats and cozy company.", "Playful": "Always ready for a little game."}
	content.add_child(UI.label(descriptions[IslandLife.personality(Game)], 24))
	content.add_child(UI.label("Favorite food and toy", 24, UI.TEAL))
	var row = HBoxContainer.new()
	content.add_child(row)
	for category in ["Food", "Toys"]:
		var favorite = IslandLife.favorite(Game, category)
		var picture = UI.location_button(Goods.ITEMS[favorite].name, Goods.picture(favorite), show_favorite.bind(favorite), Color("fff0d2"))
		picture.custom_minimum_size=Vector2(0,88)
		picture.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		picture.get_meta("picture").offset_right=80
		picture.get_meta("caption").offset_left=88
		picture.get_meta("caption").add_theme_font_size_override("font_size",22)
		row.add_child(picture)
	var camera_row=HBoxContainer.new()
	content.add_child(camera_row)
	var weather=UI.label(IslandWeather.current() + " on the island",22,UI.TEAL)
	weather.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	camera_row.add_child(weather)
	var camera=UI.button("Take a photo",host.open_photo_mode,Color("c8eddd"))
	camera.icon=preload("res://assets/manga/ui/camera.svg")
	camera.expand_icon=true
	camera.add_theme_constant_override("icon_max_width",46)
	camera.add_theme_font_size_override("font_size",23)
	camera.custom_minimum_size=Vector2(280,76)
	camera_row.add_child(camera)

func show_favorite(kind: String) -> void:
	host.browse_shop(Goods.ITEMS[kind].category)
	host.body.get_child(0).show_details(kind)

func wardrobe() -> void:
	content.add_child(UI.hint_label("Tap a color to preview it.    %d coins" % Game.coins, 23))
	tile("No accessory", preload("res://assets/manga/ui/club.svg"), func():
		Game.life.accessory = ""
		host.habitat.puppy.preview_accessory = ""
		Game.save_game()
		respond("Natural fur. No accessory equipped.")
	, Color("c8eddd"))
	for kind in Goods.ITEMS:
		if Goods.ITEMS[kind].category != "Accessories":
			continue
		var item: Dictionary = Goods.ITEMS[kind]
		var row = HBoxContainer.new()
		content.add_child(row)
		var swatch = UI.button(item.name, preview.bind(kind), item.color.lightened(0.25))
		swatch.icon = Goods.icon(kind)
		swatch.expand_icon = true
		swatch.add_theme_constant_override("icon_max_width", 42)
		swatch.add_theme_font_size_override("font_size", 22)
		swatch.accessibility_name = "Preview " + item.name
		row.add_child(swatch)
		var owned = Game.items.get(kind, 0) > 0
		var wearing = Game.life.accessory == kind
		var action = UI.button("Wearing" if wearing else ("Wear" if owned else "Buy for %d coins" % item.price), wear.bind(kind), Color("c8eddd"))
		action.add_theme_font_size_override("font_size", 23)
		action.accessibility_name = item.name + " · " + action.text
		action.disabled = wearing or (not owned and Game.coins < item.price)
		row.add_child(action)

func preview(kind: String) -> void:
	host.habitat.puppy.preview_accessory = kind
	respond("Previewing " + Goods.ITEMS[kind].name.to_lower() + ".")

func wear(kind: String) -> void:
	if Game.items.get(kind, 0) == 0:
		var result = Game.buy_item(kind)
		respond(result if Game.save_error.is_empty() else Game.save_error)
		return
	Game.life.accessory = kind
	host.habitat.puppy.preview_accessory = ""
	Game.save_game()
	Game.changed.emit()
	respond("Wearing " + Goods.ITEMS[kind].name.to_lower() + "." if Game.save_error.is_empty() else Game.save_error)

func training() -> void:
	var tall=host.size.y>host.size.x
	if not tall: content.add_child(UI.label("Ben's little lessons", 27, UI.TEAL))
	if lesson_command == "":
		content.add_child(UI.hint_label("Choose a command. Five short practices teach it.", 23))
		var lessons = GridContainer.new()
		lessons.columns = 4 if tall and host.size.x>=540 else 2
		lessons.add_theme_constant_override("h_separation",8)
		lessons.add_theme_constant_override("v_separation",8)
		lessons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_child(lessons)
		for command in IslandLife.COMMANDS:
			var level = int(Game.life.training[command])
			if tall:
				var choice=UI.button(command,select_lesson.bind(command))
				choice.custom_minimum_size=Vector2(0,78)
				choice.add_theme_font_size_override("font_size",21)
				choice.text=command+"\n"+("Learned" if level==5 else "%d / 5" % level)
				lessons.add_child(choice)
				continue
			var lesson = UI.icon_button(command + (" · Learned" if level==5 else " · %d of 5" % level),preload("res://assets/manga/ui/training_treat.svg"),select_lesson.bind(command),Color("c8eddd"))
			lesson.custom_minimum_size = Vector2(0,88)
			lesson.get_meta("caption").add_theme_font_size_override("font_size",22)
			lessons.add_child(lesson)
		return
	var command = lesson_command
	var tips = {
		"Sit": "Tap Practice sit. Give a calm cue and let those little paws settle.",
		"Stay": "Tap Practice stay. Keep the cue gentle while your puppy holds a patient sit.",
		"Come": "Tap Practice come. Call warmly and welcome your puppy back.",
		"Paw":"Offer a calm cue and watch your puppy lift a paw.",
		"Spin":"A slow turn, with a happy finish. Keep practice playful.",
		"Bow":"Watch the front paws stretch forward into a playful bow.",
		"Roll Over":"A gentle roll on the soft ground, then back to their paws."
	}
	var level = int(Game.life.training[command])
	var progress="Learned! You can practice for fun." if level==5 else str(level)+" of 5 practices"
	content.add_child(UI.label(command+" · "+progress if tall else command, 25, UI.TEAL))
	if feedback.is_empty() or not tall: content.add_child(UI.hint_label(tips[command], 23))
	if not tall: content.add_child(UI.label(progress,23))
	if not feedback.is_empty():
		content.add_child(UI.label(feedback, 23, UI.TEAL))
	var button = tile("Practice " + command.to_lower(), preload("res://assets/manga/ui/training_treat.svg"), practice_lesson)
	training_buttons[command] = button
	var change=tile("Choose another lesson", preload("res://assets/manga/ui/menu_journal.svg"), select_lesson.bind(""), Color("ffe0a0"))
	if tall:
		change.get_meta("caption").text="Lessons"
		pair_actions(button,change)

func pair_actions(first: Button, second: Button) -> void:
	var row=HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	content.add_child(row)
	first.reparent(row,false)
	second.reparent(row,false)

func select_lesson(command: String) -> void:
	lesson_command = command
	feedback = ""
	render()

func practice_lesson() -> void:
	feedback = IslandLife.train(Game, lesson_command)
	render()

func playdate() -> void:
	host.habitat.show_playmate()
	var tall=host.size.y>host.size.x
	if tall: host.habitat.playmate_name.hide()

	var visit: Dictionary = Game.life.playdate
	var done = visit.claimed >= IslandLife.today()
	var step = int(visit.step) if visit.day == IslandLife.today() else 0
	var buddy_name = IslandAdventure.companion(Game)
	var buddy_visits = IslandAdventure.buddy_visits(Game,buddy_name)
	var friendship=IslandAdventure.buddy_level(buddy_visits)+" · %d playdates" % buddy_visits
	content.add_child(UI.label(buddy_name+" · "+(friendship if tall else IslandAdventure.BUDDIES[buddy_name].nature),24,UI.TEAL))
	if not tall: content.add_child(UI.label(friendship,22))
	if not feedback.is_empty():
		content.add_child(UI.label(feedback, 23))
	if done: host.event_origin=visit.get("origin","Home")
	host.set_event_finished(done)
	if done:
		content.add_child(UI.hint_label("Today's playdate is complete. Next friend: " + Game.life.adventure.playmate + ".", 23))
	else:
		content.add_child(UI.label("Step " + str(step + 1) + " of 3 · 5 coins on completion", 22))
		var captions = ["Say hello", "Roll the ball", "Rest together"]
		if buddy_name == "Milo": captions[1] = "Roll with Milo"
		if buddy_name == "Pippin": captions[1] = "Chase with Pippin"
		var icons = ["heart", "play", "rest"]
		var button = tile(captions[step], load("res://assets/manga/ui/" + icons[step] + ".svg"), func():
			if host.habitat.playdate_busy(): return
			var previous_step = int(Game.life.playdate.step) if Game.life.playdate.day == IslandLife.today() else 0
			feedback = IslandLife.playdate_step(Game,host.event_origin)
			if Game.life.playdate.day == IslandLife.today() and int(Game.life.playdate.step) > previous_step:
				host.habitat.animate_playdate(int(Game.life.playdate.step))
			render()
		)
		button.disabled = Game.cooldowns.get("Playdate", 0) > 0 or host.habitat.playdate_busy() or not Game.can_explore()
		button.set_meta("playdate", true)
	var select = UI.button("Choose another friend",host.request_page.bind("Life:Dog Friends"),Color("fff0bd"))
	select.custom_minimum_size.y = 60
	select.disabled = visit.day==IslandLife.today() and visit.step>0 and visit.step<3
	content.add_child(select)
	var help = UI.button("How to play",func(): host.show_resident(Art.NORA,"Nora","Puppy Club organizer","Say hello, try your friend's favorite game, then rest together. A full playdate earns 5 coins once a day. Come back to the same friend to unlock shared games."),Color("fff6e5"))
	help.custom_minimum_size.y = 56
	content.add_child(help)
	if tall:
		select.text="Change friend"
		pair_actions(select,help)
	var first_shared: Button
	for kind in ["Mirror tricks","Treasure pals"]:
		if buddy_visits >= (2 if kind=="Mirror tricks" else 4):
			var shared = tile(kind,preload("res://assets/manga/ui/heart.svg"),shared_game.bind(buddy_name,kind))
			shared.set_meta("shared_buddy",buddy_name)
			if tall and first_shared: pair_actions(first_shared,shared)
			first_shared=shared
			shared.disabled = host.habitat.playdate_busy() or not Game.can_explore() or Game.life.adventure.buddies.get(buddy_name,{}).get("bonus_day","")>=IslandLife.today()

func health_record() -> void:
	content.add_child(UI.label(Game.puppy_name + " · " + PuppyHealth.status(Game), 27, UI.TEAL))
	content.add_child(UI.hint_label(PuppyHealth.advice(Game), 23))
	if host.back_target() not in ["Vet Clinic","Plans:Vet Clinic"]:
		content.add_child(UI.icon_button("Visit clinic", UI.place_icon("Vet Clinic"), host.request_page.bind("Vet Clinic"), Color("c2ecf4")))
	content.add_child(UI.label("Recent health history", 25, UI.TEAL))
	if Game.health.history.is_empty():
		content.add_child(UI.label("No health records yet. Future diagnoses, treatments and recoveries appear here.", 23))
	for entry in Game.health.history:
		content.add_child(UI.label(entry.event + " · " + entry.condition, 24, UI.TEAL))
		content.add_child(UI.label(entry.date.replace("T", " ").left(16), 21))

func lantern() -> void:
	var step=IslandStory.next_step(Game)
	var story=Game.life.story
	var harbor=step.place=="Harbor"
	var complete=story.get("beacon_checked",false)
	content.add_child(UI.label("Restoration complete" if complete else "Your next task",27,UI.TEAL))
	content.add_child(UI.hint_label("Ren has opened the observation room." if complete else step.text,24))
	var title="Visit Lighthouse" if complete else ("Explore with Ren" if step.place=="Moment:Cottage" else "Visit Cottage")
	if harbor:
		title="Meet Owen" if not story.get("welcome",false) else ("Collect lantern kit" if not story.get("kit",false) else "Collect repair crate")
	var next=UI.button(title,func():
		if not harbor:
			host.request_page(step.place)
			return
		host.show_page("Harbor")
		var dock=host.body.get_child(0)
		if not story.get("welcome",false): dock.harbor_welcome()
		else: dock.story_action("repair_supplies" if story.get("kit",false) else "kit")
	,Color("c8eddd"))
	next.custom_minimum_size.y=82
	content.add_child(next)

func deliveries() -> void:
	var info = IslandLife.delivery_info(Game)
	var carrying = Game.life.delivery.recipient != ""
	var done = not carrying and Game.life.delivery.claimed >= IslandLife.today()
	if not Game.life.story.get("welcome",false) and not carrying and not done:
		content.add_child(UI.label("Meet Owen at the Harbor",27,UI.TEAL))
		content.add_child(UI.button("Meet Owen",func():
			host.show_page("Harbor")
			host.body.get_child(0).harbor_welcome()
		))
		return
	content.add_child(UI.label("Delivered today" if done else ("2 of 2    Deliver" if carrying else "1 of 2    Pick up"),27,UI.TEAL))
	if done:
		content.add_child(UI.label("Owen will have another parcel tomorrow.",24))
		content.add_child(UI.label("Total delivered    "+str(Game.life.delivery.completed),22))
		return
	content.add_child(UI.label(info.person+" at "+info.place,26))
	content.add_child(UI.label("Earn 6 coins and a biscuit if your Bag has room.",22))
	if not Game.save_error.is_empty():
		content.add_child(UI.label(Game.save_error,22))
	var next=UI.button("Deliver to "+info.person if carrying else "Collect parcel",func():
		if carrying:
			host.show_page(info.place)
			host.body.get_child(0).deliver_parcel()
		else:
			IslandLife.collect_delivery(Game,host.event_origin)
			render()
	,Color("c8eddd"))
	next.custom_minimum_size.y=82
	content.add_child(next)

func friends() -> void:
	var links = HBoxContainer.new()
	content.add_child(links)
	links.add_child(UI.icon_button("Dog friends",preload("res://assets/manga/ui/club.svg"),host.request_page.bind("Life:Dog Friends"),Color("c8eddd")))
	links.add_child(UI.icon_button("Island stories",preload("res://assets/manga/ui/menu_journal.svg"),host.request_page.bind("Life:Stories"),Color("f9d8e2")))
	content.add_child(UI.label("Neighbors’ favors", 27, UI.TEAL))
	var residents = {"Kai": Art.KAI, "Nora": Art.NORA, "Ben": Art.BEN, "June": Art.JUNE, "Leah": Art.LEAH, "Owen": Art.OWEN, "Ren": Art.REN}
	var groups = {"ready":[], "active":[], "ask":[], "claimed":[]}
	for person in residents:
		var status = IslandLife.favor_status(Game, person)
		groups[status.state].append({"person":person, "status":status})
	for group in groups.values():
		for entry in group:
			add_favor_row(entry.person, residents[entry.person], entry.status)

func add_favor_row(person: String, portrait: Texture2D, status: Dictionary) -> void:
	var row = HBoxContainer.new()
	row.name = person
	row.add_theme_constant_override("separation",16)
	content.add_child(row)
	var hearts: int = Game.life.friends.get(person, {}).get("hearts", 0)
	var contact = UI.picture_button(person, UI.resident_icon(portrait), friend_conversation.bind(person,portrait))
	contact.custom_minimum_size = Vector2(136,158)
	contact.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	contact.tooltip_text = "Talk to " + person
	contact.accessibility_name = contact.tooltip_text
	row.add_child(contact)
	var details = UI.column(4)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(details)
	var activity: Dictionary = IslandLife.FAVOR_ACTIONS[IslandLife.PEOPLE[person]]
	details.add_child(UI.label(IslandLife.FAVOR_TITLES[person],25))
	details.add_child(UI.label(str(activity.place) + " · %d %s" % [hearts,"heart" if hearts==1 else "hearts"],22,Color("35645e")))
	var action = func():
		content.get_parent().selected_row = person
		if status.state=="active": host.visit_for_favor(activity.place)
		else: friend_conversation(person,portrait,true)
	var button = UI.button(status.button,action, Color("c8eddd") if status.state=="ready" else Color("fff0d2"))
	button.custom_minimum_size.y = 86
	button.disabled = status.state=="claimed"
	details.add_child(button)

func friend_conversation(person: String, portrait: Texture2D, asking_favor: bool = false) -> void:
	content.get_parent().selected_row = person
	IslandLife.talk(Game, person)
	var reply = IslandLife.favor(Game, person) if asking_favor else IslandActivities.greeting(Game, person, "Lovely to see you and " + Game.puppy_name + "! Shall we make another little island memory?")
	render()
	host.show_resident(portrait, person, {"Nora": "Puppy Club organizer", "Ben": "Trainer", "June": "Shopkeeper", "Leah": "Veterinarian", "Owen": "Neighbor", "Ren": "Lighthouse keeper", "Kai": "Beach lifeguard"}[person], reply)

func finds() -> void:
	content.add_child(UI.label("Beach keepsakes", 27, UI.TEAL))
	content.add_child(UI.hint_label("Look for treasures on a walk or follow your dog's nose at the Beach.", 23))
	for index in IslandLife.KEEPSAKES.size():
		var item: String = IslandLife.KEEPSAKES[index]
		if item=="Pearl shell" and item in Game.life.keepsakes:
			content.add_child(UI.hint_label(IslandMoments.shell_memory(Game),23))
			var placed: bool=Game.life.moments.shell_on_display
			tile("Put shell away" if placed else "Place shell at Home",MomentArt.prop("Shell"),func():
				IslandMoments.display_shell(Game,not placed)
				render()
			)
			continue
		tile(item if item in Game.life.keepsakes else "Still to discover", load("res://assets/manga/ui/" + IslandLife.KEEPSAKE_ICONS[index] + ".svg"), host.show_page.bind("Beach"), Color("c2ecf4"))

func decorating() -> void:
	for category in ["Comfort", "Toys"]:
		var owned = Goods.ITEMS.keys().filter(func(kind): return Goods.ITEMS[kind].category == category and Game.items.get(kind,0) > 0)
		if owned.is_empty():
			var beds = category == "Comfort"
			tile("Shop for beds" if beds else "Shop for toys", Goods.picture("Bed" if beds else "Toy"), host.browse_shop.bind("Accessories" if beds else "Toys"))
			continue
		content.add_child(UI.label("Resting spot" if category == "Comfort" else "Playtime toy", 23))
		var choices = GridContainer.new()
		choices.columns = 2
		choices.add_theme_constant_override("h_separation", 8)
		choices.add_theme_constant_override("v_separation", 8)
		choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_child(choices)
		for kind in owned:
			var selected = kind == Game.life["bed" if category == "Comfort" else "toy"]
			var button = UI.icon_button(Goods.ITEMS[kind].name, Goods.picture(kind), decorate.bind(kind), Color("ffdfb5") if selected else Color("c8eddd"))
			button.custom_minimum_size = Vector2(180, 102)
			button.get_meta("caption").add_theme_font_size_override("font_size", 20)
			choices.add_child(button)
	for slot in ["spot", "toy_spot", "bowl_spot"]:
		if not Game.life[{"spot":"bed", "toy_spot":"toy", "bowl_spot":"bowl"}[slot]]: continue
		content.add_child(UI.label({"spot":"Bed position", "toy_spot":"Toy position", "bowl_spot":"Bowl position"}[slot], 23, UI.TEAL))
		var positions = HBoxContainer.new()
		content.add_child(positions)
		for index in 3:
			positions.add_child(UI.button((["Far left", "Left side", "Right side"] if slot == "bowl_spot" else ["Left", "Middle", "Right"])[index], move_decoration.bind(slot, index), Color("ffe0a0") if Game.life[slot] == index else Color("c2ecf4")))
	tile("Hide bowl" if Game.life.bowl else "Place feeding bowl", preload("res://assets/manga/ui/feed.svg"), func():
		Game.life.bowl = not Game.life.bowl
		Game.save_game()
		host.show_page("Life:Home")
	)
	content.add_child(UI.hint_label("At Home, tap the bowl to Feed, the toy to Play, or the bed to Rest.", 22))
	tile("Clear decorations", preload("res://assets/manga/ui/home.svg"), func():
		Game.life.bed = ""
		Game.life.toy = ""
		Game.life.bowl = false
		Game.save_game()
		host.show_page("Life:Home")
	)
	content.add_child(UI.hint_label("Buy beds and toys at June's Shop. Their care benefits stay active while owned.", 22))

func decorate(kind: String) -> void:
	if Game.items.get(kind, 0) <= 0:
		return
	Game.life["bed" if Goods.ITEMS[kind].category == "Comfort" else "toy"] = kind
	Game.save_game()
	host.show_page("Life:Home")

func move_decoration(slot: String, index: int) -> void:
	if slot not in ["spot", "toy_spot", "bowl_spot"]:
		return
	Game.life[slot] = clampi(index, 0, 2)
	Game.save_game()
	host.show_page("Life:Home")

func move_bed(index: int) -> void:
	Game.life.spot = index
	Game.save_game()
	host.show_page("Life:Home")

func club_plans() -> void:
	var featured_id=IslandFestivals.featured()
	var featured=IslandFestivals.EVENTS[featured_id]
	if featured.place=="Puppy Club":
		tile(featured.name,load("res://assets/manga/ui/"+featured.icon+".svg"),host.request_page.bind("Festival:"+featured_id),Color("fff0bd"))
	tile("Island Welcome Day",preload("res://assets/manga/ui/heart.svg"),host.request_page.bind("Life:Welcome Day"),Color("f9d8e2"))
	tile("Neighbor festivals",preload("res://assets/manga/ui/sunset.svg"),host.request_page.bind("Life:Events"),Color("fff0bd"))
	if Game.life.connections.mystery<5:
		var clue=IslandConnections.mystery_step(Game)
		tile(clue.button,load("res://assets/manga/ui/"+clue.icon+".svg"),open_club_story.bind("mystery"),Color("c8eddd"))
	if Game.life.delivery.recipient=="Nora":
		tile("Deliver Nora’s parcel",preload("res://assets/manga/ui/menu_bag.svg"),open_club_story.bind("parcel"),Color("fff0bd"))
	tile("Island stories",preload("res://assets/manga/ui/menu_journal.svg"),host.request_page.bind("Life:Stories"),Color("c2ecf4"))

func open_club_story(kind: String) -> void:
	var origin: String=host.event_origin
	host.show_page("Puppy Club")
	var club=host.body.get_child(0)
	if kind=="parcel": club.deliver_parcel()
	else: club.mystery_action(origin)

func events() -> void:
	IslandLife.refresh_day(Game)
	if IslandFestivals.fairground_open(Game):
		tile("Visit the Fairground",preload("res://assets/manga/ui/club.svg"),host.request_page.bind("Fairground"),Color("fff0bd"))
	else:
		var remaining=2-IslandFestivals.gatherings_shared(Game)
		content.add_child(UI.label("Join two different gatherings to open the Fairground." if remaining==2 else "One more different gathering opens the Fairground!",22))
	var featured=IslandFestivals.featured()
	var order=IslandFestivals.EVENTS.keys()
	order.erase(featured)
	order.push_front(featured)
	for id in order:
		var festival: Dictionary=IslandFestivals.EVENTS[id]
		var state: Dictionary=Game.life.festivals[id]
		var completed=state.claimed>=IslandLife.today()
		var title=festival.name
		if id==featured: content.add_child(UI.label("Today's featured gathering",22,UI.TEAL))
		var subtitle="Thank-you collected today" if completed else ("Continue · %d of 3 saved" % state.step if state.step>0 and state.step<3 else "Join "+" & ".join(festival.neighbors))
		var button=UI.location_button(title+"\n"+subtitle,load("res://assets/manga/ui/"+festival.icon+".svg"),host.request_page.bind("Festival:"+id),Color("eee5d9") if completed else Color("c8eddd") if id==featured else Color("fff0bd"))
		button.custom_minimum_size.y=100
		content.add_child(button)
	var welcome = UI.location_button("Island Welcome Day", preload("res://assets/manga/ui/heart.svg"), host.request_page.bind("Life:Welcome Day"), Color("f9d8e2"))
	welcome.custom_minimum_size.y = 76
	content.add_child(welcome)
	content.add_child(UI.label("Revisit your picnic with Nora." if Game.life.welcome_day.celebrated else "Nora's invitation stays open across visits.", 21, UI.TEAL))
	var event = IslandLife.event_info()
	content.add_child(UI.label(event.name, 30, UI.TEAL))
	var completed = 0
	for action in event.tasks:
		if Game.life.daily.get(action,0) > 0:
			completed += 1
	content.add_child(UI.label("%d of %d activities complete · Reward: 15 coins" % [completed,event.tasks.size()],22))
	var choices = {
		"Feed":{"text":"Feed your dog", "place":"Home", "focus":"Feed", "icon":"feed"},
		"Pet":{"text":"Pet your dog at Home", "place":"Home", "icon":"heart"},
		"Care":{"text":"Brush your dog", "place":"Home", "focus":"Care", "icon":"care"},
		"Play":{"text":"Play at Home", "place":"Home", "focus":"Play", "icon":"play"},
		"Walk":{"text":"Go for a walk at Beach", "place":"Beach", "icon":"leaf"},
		"Fetch":{"text":"Play Fetch at Park", "place":"Park", "icon":"play"}
	}
	for action in event.tasks:
		var done = Game.life.daily.get(action,0) > 0
		var choice: Dictionary = choices[action]
		var row = UI.button(("✓  " if done else "➜  ") + choice.text, host.daily_shortcut.bind(choice), Color("c8eddd") if done else Color("c2ecf4"))
		row.icon = load("res://assets/manga/ui/" + choice.icon + ".svg")
		row.expand_icon = true
		row.add_theme_constant_override("icon_max_width",36)
		row.custom_minimum_size.y = 64
		row.disabled = done
		content.add_child(row)
	var claimed = Game.life.event_claimed >= IslandLife.today()
	var reward = UI.button("Reward collected" if claimed else "Collect 15 coins",func(): respond(IslandLife.claim_event(Game)),Color("fff0bd"))
	reward.name = "EventReward"
	reward.disabled = claimed or completed < event.tasks.size()
	content.add_child(reward)

func photos() -> void:
	var take = tile("Take a photo", preload("res://assets/manga/ui/camera.svg"), host.open_photo_mode)
	take.custom_minimum_size.x = 240
	take.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(UI.label("Capture your first island memory." if Game.life.photos.is_empty() else str(Game.life.photos.size()) + " of 20 memories. Tap a photo to view it.", 23))
	var grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	content.add_child(grid)
	for filename in Game.life.photos:
		var box = UI.column(8)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(box)
		var path = "user://photos/" + filename
		if not FileAccess.file_exists(path):
			box.add_child(UI.label("Photo unavailable on this device.", 23))
			box.add_child(UI.button("Remove from album", confirm_delete.bind(filename), Color("f9d8e2")))
			continue
		var image = Image.load_from_file(path)
		if image == null or image.is_empty():
			box.add_child(UI.label("Photo could not be opened.", 23))
			box.add_child(UI.button("Remove from album", confirm_delete.bind(filename), Color("f9d8e2")))
			continue
		if image.get_width() > 640:
			image.resize(640, maxi(1, roundi(image.get_height() * 640.0 / image.get_width())), Image.INTERPOLATE_LANCZOS)
		var picture = UI.picture_button("View photo", ImageTexture.create_from_image(image), show_photo.bind(filename))
		VisualTone.prepare_photo(picture.get_meta("picture"),filename)
		picture.custom_minimum_size.y = 210
		box.add_child(picture)
		var remove = UI.button("Delete", confirm_delete.bind(filename), Color("f9d8e2"))
		remove.custom_minimum_size = Vector2(130, 60)
		remove.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(remove)

func new_album_overlay() -> Control:
	close_album_overlay()
	album_overlay = Control.new()
	album_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(album_overlay)
	var shade = ColorRect.new()
	shade.color = Color(0.05, 0.10, 0.14, 0.85)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	album_overlay.add_child(shade)
	return album_overlay

func close_album_overlay() -> void:
	if is_instance_valid(album_overlay):
		album_overlay.hide()
		album_overlay.queue_free()
	album_overlay = null

func show_photo(filename: String) -> void:
	if filename not in Game.life.photos:
		return
	var image = Image.load_from_file("user://photos/" + filename)
	if image == null or image.is_empty():
		respond("Photo could not be opened.")
		return
	var overlay = new_album_overlay()
	var safe = UI.safe_insets()
	var picture = TextureRect.new()
	picture.texture = ImageTexture.create_from_image(image)
	VisualTone.prepare_photo(picture,filename)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.offset_left = safe.left
	picture.offset_right = -safe.right
	picture.offset_top = safe.top
	picture.offset_bottom = -110 - safe.bottom
	overlay.add_child(picture)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -90 - safe.bottom
	row.offset_bottom = -safe.bottom
	overlay.add_child(row)
	row.add_child(UI.button("Close", close_album_overlay, Color("c8eddd")))
	row.add_child(UI.button("Delete", confirm_delete.bind(filename), Color("f9d8e2")))
	for button in row.get_children():
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.custom_minimum_size = Vector2(160, 68)

func confirm_delete(filename: String) -> void:
	var overlay = new_album_overlay()
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel = UI.card()
	panel.custom_minimum_size.x = 560
	center.add_child(panel)
	var column = UI.column(14)
	column.custom_minimum_size.x = 520
	panel.add_child(column)
	column.add_child(UI.label("Delete this photo?", 30, UI.TEAL))
	column.add_child(UI.label("It will be removed from this device's island album. This cannot be undone.", 25))
	var row = HBoxContainer.new()
	column.add_child(row)
	row.add_child(UI.button("Cancel", close_album_overlay, Color("c8eddd")))
	row.add_child(UI.button("Delete photo", func():
		close_album_overlay()
		respond(IslandLife.delete_photo(Game, filename))
	, Color("f9d8e2")))

func _exit_tree() -> void:
	close_album_overlay()

func daily_card() -> void:
	var current = IslandJourney.next(Game)
	if current.is_empty():
		content.add_child(UI.label("All done for today!",26,UI.TEAL))
	else:
		if current.has("why"):
			content.add_child(UI.label(current.thread,25,UI.TEAL))
			content.add_child(UI.hint_label(current.why,22))
		tile(current.title,load("res://assets/manga/ui/"+current.icon+".svg"),host.daily_shortcut.bind(current),Color("c8eddd"))
	var reward_content=UI.column(6)
	content.add_child(reward_content)
	reward_content.add_child(UI.label("Welcome-back streak · %d %s" % [Game.life.check_in.streak,"day" if Game.life.check_in.streak==1 else "days"],23,UI.TEAL))
	var pending=DailyCheckIn.pending(Game)
	if not pending.is_empty():
		reward_content.add_child(UI.button("Collect welcome-back gift",func():
			feedback=DailyCheckIn.claim(Game)
			render()
		,Color("fff0bd")))
	else:
		reward_content.add_child(UI.label(DailyCheckIn.next_gift_text(Game),20))
	if not feedback.is_empty(): reward_content.add_child(UI.hint_label(feedback,21))
	var request=Game.life.surprises
	if request.kind!="" and not request.accepted and not IslandSurprises.visit_expired(request):
		var title="Visit with "+request.buddy if request.kind=="Visit" else "Help "+IslandSurprises.REQUESTS[request.kind].person
		if request.kind in IslandSurprises.REQUESTS and not request.accepted:
			title="Talk to "+IslandSurprises.REQUESTS[request.kind].person+" now"
		tile(title,preload("res://assets/manga/ui/heart.svg"),host.request_page.bind("Surprise"),Color("f9d8e2"))

func choose_beach(kind: String) -> void:
	beach_mode = kind
	feedback = ""
	render()

func beach_activities() -> void:
	if is_instance_valid(beach_props):
		beach_props.hide()
		beach_props.queue_free()
	beach_props=Control.new()
	beach_props.mouse_filter=Control.MOUSE_FILTER_IGNORE
	beach_props.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.habitat.add_child(beach_props)
	IslandActivities.refresh(Game)
	host.event_origin = Game.life.beach.origins.get(beach_mode,entry_place)
	beach_status = UI.label(Game.activity_block_reason(),22)
	beach_status.visible = not Game.can_explore()
	content.add_child(beach_status)
	host.set_event_finished(beach_mode in Game.life.beach.done)
	if beach_mode == "":
		content.add_child(UI.hint_label("Earn 4 coins per game each day.", 23))
		for kind in IslandActivities.BEACH_GAMES:
			var done = kind in Game.life.beach.done
			var activity_name: String = {"Shells":"Find shells","Cleanup":"Beach cleanup","Sand Fetch":"Sand fetch"}[kind]
			tile(activity_name + (" · Done today" if done else ""), BeachStyle.activity_picture({"Shells":0,"Cleanup":1,"Sand Fetch":2}[kind]), choose_beach.bind(kind))
	else:
		if not feedback.is_empty():
			content.add_child(UI.hint_label(feedback, 23, UI.TEAL))
		if beach_mode in Game.life.beach.done:
			content.add_child(UI.label("Completed today. Thank you!", 23))
		elif beach_mode == "Shells":
			if host.size.y<=host.size.x:
				var shell = TextureRect.new()
				shell.texture = preload("res://assets/manga/ui/beach_shell.svg")
				shell.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				shell.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				shell.custom_minimum_size.y = 90
				content.add_child(shell)
			content.add_child(UI.hint_label("Which find has curved ridges?", 23))
			beach_button("Pearl shell", "shell", 0)
			beach_button("Sea glass", "sea_glass", 1)
		elif beach_mode == "Cleanup":
			content.add_child(UI.hint_label("Collect three pieces of litter. Leave shells and plants in place.", 23))
			for index in 3:
				if index not in Game.life.beach.cleaned:
					beach_button(["Bottle", "Wrapper", "Paper"][index], ["litter_bottle", "litter_wrapper", "litter_paper"][index], index)
		else:
			if feedback.is_empty(): content.add_child(UI.hint_label("Three gentle rolls on dry sand. " + str(Game.life.beach.throws) + " of 3 returns.", 23))
			beach_button("Roll the ball", "play", 0)
	tile("Ask Kai", UI.resident_icon(Art.KAI), func(): host.show_resident(Art.KAI,"Kai","Beach lifeguard",IslandActivities.greeting(Game,"Kai","Choose Shells to identify a find, Cleanup to tidy the shore, or Sand Fetch for three gentle rolls. Rest first if your puppy is tired.")))

func beach_button(caption: String, icon: String, choice: int) -> void:
	var picture = load("res://assets/manga/ui/" + {"shell":"beach_shell","play":"beach_ball"}.get(icon,icon) + ".svg")
	if icon in ["shell","play"]:
		picture = BeachStyle.activity_picture(0 if icon == "shell" else 2)
	var button = tile(caption, picture, func():
		var before = Game.life.beach.duplicate(true)
		feedback = IslandActivities.beach_action(Game, beach_mode, choice,entry_place)
		if (beach_mode=="Shells" and Game.life.beach.shell and not before.shell) or (beach_mode=="Cleanup" and Game.life.beach.cleaned.size()>before.cleaned.size()):
			host.habitat.puppy.begin_expression("Sniff",0.85)
			host.habitat.puppy.show_action_item(picture)
		if beach_mode == "Sand Fetch" and int(Game.life.beach.throws) > (int(before.throws) if before.day == IslandLife.today() else 0):
			host.habitat.roll_sand_ball()
		if not Game.save_error.is_empty():
			feedback = Game.save_error
		render()
	)
	if host.size.y>host.size.x and beach_mode in ["Shells","Cleanup"]:
		var find=TextureButton.new()
		find.texture_normal=picture
		find.ignore_texture_size=true
		find.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		find.accessibility_name=caption
		find.disabled=Game.cooldowns.get("Beach",0)>0 or not Game.can_explore()
		find.self_modulate.a=.48 if find.disabled else 1.0
		beach_props.add_child(find)
		var point=[Vector2(.13,.63),Vector2(.77,.63),Vector2(.90,.56)][choice]
		find.anchor_left=point.x
		find.anchor_right=point.x
		find.anchor_top=point.y
		find.anchor_bottom=point.y
		find.offset_left=-42
		find.offset_right=42
		find.offset_top=-42
		find.offset_bottom=42
		find.pressed.connect(func():
			if is_instance_valid(button) and not button.disabled: button.pressed.emit()
		)
	button.set_meta("beach_action",true)
	button.disabled = Game.cooldowns.get("Beach",0) > 0 or not Game.can_explore()

func dog_friends() -> void:
	if Game.life.welcome_day.celebrated:
		var guest = UI.button("Say goodbye to Momo at Home" if Game.life.welcome_day.guest else "Invite Momo Home", func():
			WelcomeDay.invite_momo(Game, not Game.life.welcome_day.guest)
			host.request_page("Home")
		, Color("f9d8e2"))
		guest.custom_minimum_size.y = 64
		content.add_child(guest)
	content.add_child(UI.hint_label("Meet the same friends again. Two playdates unlock Mirror tricks; four unlock Treasure pals.",23))
	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(grid)
	for name in IslandAdventure.BUDDIES:
		var buddy: Dictionary = IslandAdventure.BUDDIES[name]
		var box = UI.column(8)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(box)
		var picture = UI.picture_button(name,Art.dog_pose(buddy.breed),select_buddy.bind(name))
		picture.custom_minimum_size = Vector2(0,190)
		picture.disabled = Game.life.playdate.day==IslandLife.today() and Game.life.playdate.step>0 and Game.life.playdate.step<3
		picture.get_meta("picture").material=UI.buddy_ink(name)
		picture.get_meta("picture").texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		box.add_child(picture)
		var visits = IslandAdventure.buddy_visits(Game,name)
		box.add_child(UI.label(buddy.nature+" · "+IslandAdventure.buddy_level(visits),21))
		box.add_child(UI.label("%d playdates together" % visits,21,UI.TEAL))
		var choose = UI.button("Meet "+name,select_buddy.bind(name),Color("c8eddd"))
		choose.custom_minimum_size.y = 64
		choose.disabled = Game.life.playdate.day==IslandLife.today() and Game.life.playdate.step>0 and Game.life.playdate.step<3
		box.add_child(choose)

func select_buddy(name: String) -> void:
	var reply = IslandAdventure.choose_buddy(Game,name)
	if Game.life.adventure.playmate == name:
		if host.back_target()=="Life:Playdate": host.go_back()
		else: host.request_page("Life:Playdate")
	else:
		respond(reply)

func shared_game(name: String, kind: String) -> void:
	if host.habitat.playdate_busy(): return
	var before = Game.life.adventure.buddies.get(name,{}).get("bonus_day","")
	var reply = IslandAdventure.shared_activity(Game,name,kind)
	if Game.life.adventure.buddies.get(name,{}).get("bonus_day","") != before:
		host.habitat.animate_shared_game(kind)
	feedback = reply
	render()

func stories() -> void:
	content.add_child(UI.hint_label("Tap a resident to share a short story. You can also tap them at their location.",23))
	var portraits = {"Nora":Art.NORA,"Ben":Art.BEN,"June":Art.JUNE,"Leah":Art.LEAH,"Owen":Art.OWEN,"Kai":Art.KAI,"Ren":Art.REN}
	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",14)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(grid)
	for person in portraits:
		var box = UI.column(6)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(box)
		var status = IslandAdventure.chapter_status(Game,person)
		var action = func():
			var reply = IslandAdventure.chapter(Game,person)
			render()
			host.show_resident(portraits[person],person,"Island friend",reply)
		var picture = UI.picture_button(person,UI.resident_icon(portraits[person]),action)
		picture.custom_minimum_size = Vector2(0,140)
		box.add_child(picture)
		box.add_child(UI.label(status.title,21,UI.TEAL))
		var button = UI.button(status.button,action,Color("c8eddd") if status.ready else Color("fff0bd"))
		button.custom_minimum_size.y = 60
		button.add_theme_font_size_override("font_size",20)
		box.add_child(button)
		if status.step==1:
			box.add_child(UI.label("%s · %d of %d" % [IslandLife.action_label(status.task),status.progress,status.goal],20))
			var place: String = {"Playdate":"Life:Playdate","Training":"Life:Training","Feed":"Home","Care":"Home","Delivery":"Life:Deliveries","Beach":"Beach","Walk":"Beach"}[status.task]
			var go = UI.button("Go to activity",host.request_page.bind(place),Color("c2ecf4"))
			go.custom_minimum_size.y = 58
			go.add_theme_font_size_override("font_size",20)
			box.add_child(go)
