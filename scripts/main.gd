extends Control

var navigation_overlay: Control
var menu_button: Button
var identity_card: PanelContainer
var status_paper := Panel.new()
var identity_line := BoxContainer.new()
var tip_overlay: Control
var arrival_overlay: Control
var notice_overlay: Control
var notice_tween: Tween
var reported_save_error = ""
var hud: Control
var dismiss_task: Button
var dismissed_task=""
var meter_tweens={}
var daily_button: Button
var daily_heading: Label
var camera_button: Button
var photo_overlay: Control
var photo_busy = false
var photo_stamp: Control
var photo_reward: WeakRef
var photo_reward_was_visible = false
var photo_greeting: WeakRef
var photo_greeting_was_visible = false
var photo_moment: WeakRef
var photo_was_processing = true
var back_button: Button
var page_history: Array[String] = []
var list_bookmarks: Dictionary = {}
var favor_return_place := ""
var returning_to_page = false
var home_button: Button
var island_button: Button
var leave_overlay: Control
var outing_pause: Dictionary = {}
var current_place = "Home"
const LOCATION_PAGES = ["Fairground", "Park", "Beach", "Puppy Club", "Shop", "Vet Clinic", "Harbor", "Keeper’s Cottage", "Lighthouse", "Lighthouse Room"]
var pending_beach_mode = ""
var release_resident: Callable
var resident_overlay: Control
var pending_location_refresh = ""
var stage_overlay: Control
var name_label: Label
var body: VBoxContainer
var world_host: Control
var meters: Dictionary = {}
var meter_labels: Dictionary = {}
var message: CommandHint
var action_buttons: Dictionary = {}
var bag_button: Button
var message_card: PanelContainer
var event_origin = "Home"
var event_finished = false
var festival_list_origin := "Home"
var activity_origin = "Park"
var needs_card: PanelContainer
var page_label: Label
var header_space: Control
var page = "Home"
var health_badge: Button
var age_label: Label
var days_label: Label
var rest_button: Button
var actions: BoxContainer
var action_dock: CenterContainer
var header: HBoxContainer
var utility_layer: Control
var travel: BoxContainer
var habitat: Habitat
var intro_step = 0
var intro_text: CommandHint
var intro_progress: Label
var intro_next: Button
const INTRO_PAGES = [
	"Welcome to Puppy Island! I’m Nora. Someone’s been waiting to meet you.",
	"Meet Mochi, your Shiba Inu. Tap your puppy for a gentle pat.",
	"Look at that little heart! Feed, Play, Brush and Rest help Mochi grow.",
	"Try Feed for your first meal. Then tap Island and come see me at the Puppy Club!"
]
var intro_overlay: Control
var status_clock = 0.0
var nav_buttons: Dictionary = {}
var arrival_visits: Dictionary = {}
var last_coins = 0
var reward_total = 0
var reward_notice: Control
var reward_version = 0
var home_suggestion: Label
var home_suggestion_card: Button
var dog_invitation: PanelContainer
var return_memory_pending = false

func _ready() -> void:
	add_to_group("responsive_scenes")
	world_host = Control.new()
	world_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(world_host)
	var margin = MarginContainer.new()
	hud = margin
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var safe_edges = UI.safe_insets(20)
	for edge in safe_edges:
		margin.add_theme_constant_override("margin_" + edge, safe_edges[edge])
	add_child(margin)
	var backing := Control.new()
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(backing)
	status_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_paper.add_theme_stylebox_override("panel", UI.style(Color("fff6e5")))
	backing.add_child(status_paper)
	margin.move_child(backing, 0)
	var layout = UI.column(10)
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(layout)
	header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 24)
	header.name = "ScreenHeader"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(header)
	var identity = UI.card()
	identity_card = identity
	identity.custom_minimum_size.x = 220
	identity.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	header.add_child(identity)
	var identity_col = UI.column(4)
	identity.add_child(identity_col)
	identity_col.add_child(identity_line)
	name_label = UI.control_caption(Game.puppy_name, 36,BeachStyle.PAPER)
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity_line.add_child(name_label)
	age_label = UI.control_caption("", 24,BeachStyle.PAPER)
	age_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	age_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	identity_line.add_child(age_label)
	days_label = UI.control_caption("", 24,BeachStyle.PAPER)
	days_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	identity_line.add_child(days_label)
	health_badge = UI.button("Visit Vet", request_page.bind("Vet Clinic"), Color("f9d8e2"))
	health_badge.custom_minimum_size.y = 44
	health_badge.add_theme_font_size_override("font_size", 20)
	health_badge.visible = false
	health_badge.visibility_changed.connect(func(): arrange_screen.call_deferred())
	identity_col.add_child(health_badge)
	header_space = Control.new()
	header_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(header_space)
	utility_layer = Control.new()
	utility_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(utility_layer)
	travel = BoxContainer.new()
	travel.vertical = true
	travel.name = "TravelNavigation"
	travel.position = Vector2(0, 156)
	travel.add_theme_constant_override("separation", 16)
	utility_layer.add_child(travel)
	home_button = UI.icon_button("Home", UI.place_icon("Home"), request_page.bind("Home"), Color("ffdfb5"))
	home_button.custom_minimum_size = Vector2(104, 100)
	home_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	home_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	header.add_child(home_button)
	header.move_child(home_button, 0)
	back_button = UI.button("‹ Back", go_back, Color("fff5e2"))
	back_button.custom_minimum_size = Vector2(112, 100)
	back_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	header.add_child(back_button)
	header.move_child(back_button, 1)
	island_button = UI.location_button("Go to Island", UI.place_icon("Island"), request_page.bind("Island"), UI.PRIMARY)
	island_button.custom_minimum_size = Vector2(210, 80)
	island_button.get_meta("picture").offset_right = 70
	island_button.get_meta("caption").offset_left = 78
	island_button.get_meta("caption").add_theme_font_size_override("font_size", 22)
	island_button.get_child(island_button.get_child_count()-1).text = "➜"
	island_button.get_child(island_button.get_child_count()-1).add_theme_color_override("font_color", UI.ON_PRIMARY)
	island_button.get_child(island_button.get_child_count()-1).add_theme_font_size_override("font_size",24)
	island_button.get_child(island_button.get_child_count()-1).offset_left = -30
	island_button.get_child(island_button.get_child_count()-1).offset_right = -4
	if size.y>size.x:
		UI.pill(island_button,UI.PRIMARY)
		island_button.get_meta("picture").texture=UI.island_icon("Island")
		island_button.get_meta("picture").material=null
		island_button.get_meta("caption").text="Island"
		island_button.get_meta("caption").add_theme_font_size_override("font_size",27)
		island_button.get_child(2).offset_left=-55
	travel.add_child(island_button)
	daily_button = UI.location_button("To-do Today", preload("res://assets/manga/ui/sunset.svg"), request_page.bind("Life:Daily"), Color("fff0bd"))
	daily_button.custom_minimum_size = Vector2(210, 72)
	daily_button.get_meta("picture").offset_right = 70
	daily_button.get_meta("caption").offset_left = 78
	daily_button.get_meta("caption").offset_top = 18
	daily_button.get_meta("caption").autowrap_mode = TextServer.AUTOWRAP_OFF
	daily_button.get_meta("caption").text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	daily_button.get_meta("caption").add_theme_font_size_override("font_size", 22)
	daily_heading = UI.label("To-do Today",16,Color("6d5839"))
	daily_heading.position=Vector2(78,5)
	daily_heading.autowrap_mode=TextServer.AUTOWRAP_OFF
	daily_button.add_child(daily_heading)
	dismiss_task=UI.button("×",func():
		dismissed_task=daily_button.text+IslandLife.today()
		daily_button.hide()
	)
	UI.toolbar_action(dismiss_task)
	dismiss_task.accessibility_name="Dismiss today's reminder"
	dismiss_task.custom_minimum_size=Vector2(76,76)
	dismiss_task.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	dismiss_task.offset_left=-76
	daily_button.add_child(dismiss_task)
	if size.y>size.x:
		daily_heading.hide()
		daily_button.get_child(2).hide()
		UI.pill(daily_button,BeachStyle.PAPER)
		var task_caption=daily_button.get_meta("caption")
		task_caption.offset_right=-76
		task_caption.offset_top=0
	travel.add_child(daily_button)
	camera_button = UI.button("Take photo", open_photo_mode, Color("f9d8e2"))
	camera_button.icon = preload("res://assets/manga/ui/camera.svg")
	camera_button.expand_icon = true
	camera_button.add_theme_constant_override("icon_max_width", 34)
	camera_button.add_theme_font_size_override("font_size", 22)
	camera_button.custom_minimum_size = Vector2(210, 60)
	camera_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	page_label = UI.control_caption("", 26,BeachStyle.PAPER)
	page_label.visible = false
	page_label.visibility_changed.connect(arrange_header_space)
	page_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var title_paper=UI.style(Color("fff6e5"),14)
	title_paper.set_border_width_all(0)
	title_paper.content_margin_left=12
	title_paper.content_margin_right=12
	title_paper.content_margin_top=4
	title_paper.content_margin_bottom=4
	var title_backing=Panel.new()
	title_backing.name="TitlePaper"
	title_backing.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title_backing.show_behind_parent=true
	title_backing.add_theme_stylebox_override("panel",title_paper)
	page_label.add_child(title_backing)
	var padding=StyleBoxEmpty.new()
	for side in [SIDE_LEFT,SIDE_RIGHT]: padding.set_content_margin(side,12)
	for side in [SIDE_TOP,SIDE_BOTTOM]: padding.set_content_margin(side,4)
	page_label.add_theme_stylebox_override("normal",padding)
	page_label.resized.connect(fit_title_paper.call_deferred)
	page_label.add_theme_color_override("font_color", UI.INK)
	page_label.add_theme_constant_override("outline_size", 0)
	page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(page_label)
	header.move_child(page_label, 3)
	bag_button = UI.button("Bag", request_page.bind("Bag"))
	bag_button.visible = false
	header.add_child(bag_button)
	needs_card = UI.card()
	needs_card.custom_minimum_size.x = 370
	needs_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	header.add_child(needs_card)
	var need_col = GridContainer.new()
	need_col.columns = 2
	need_col.add_theme_constant_override("h_separation", 12)
	need_col.add_theme_constant_override("v_separation", 8)
	needs_card.add_child(need_col)
	var colors = [Color("f5ad54"), Color("ef8396"), Color("f5cd55"), Color("65c4e5")]
	for i in Game.NEEDS.size():
		var key: String = Game.NEEDS[i]
		var col = UI.column(2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		need_col.add_child(col)
		var line = HBoxContainer.new()
		line.add_theme_constant_override("separation",6)
		col.add_child(line)
		var icon = UI.button("", show_need_tip.bind(key), Color("fff0cf"))
		col.set_meta("tip_button",icon)
		icon.icon = UI.care_icon(key)
		icon.expand_icon = true
		icon.add_theme_constant_override("icon_max_width", 30)
		icon.custom_minimum_size = Vector2(44, 44)
		for state in ["normal", "hover", "pressed", "disabled"]:
			icon.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		icon.tooltip_text = Game.need_label(key)
		line.add_child(icon)
		var need_name = UI.label(Game.need_label(key), 18)
		need_name.name = "Caption"
		need_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		need_name.autowrap_mode = TextServer.AUTOWRAP_OFF
		line.add_child(need_name)
		meter_labels[key] = UI.label("", 20)
		meter_labels[key].autowrap_mode = TextServer.AUTOWRAP_OFF
		meter_labels[key].custom_minimum_size.x = 40
		meter_labels[key].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(meter_labels[key])
		var bar = ProgressBar.new()
		bar.custom_minimum_size = Vector2(166, 10)
		bar.tooltip_text = Game.need_label(key)
		bar.show_percentage = false
		var bg = UI.style(Color("dfcfb8"), 6)
		bg.set_border_width_all(0)
		var fill = UI.style(colors[i], 6)
		fill.set_border_width_all(0)
		for box in [bg, fill]:
			box.content_margin_left = 0
			box.content_margin_right = 0
			box.content_margin_top = 0
			box.content_margin_bottom = 0
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fill)
		col.add_child(bar)
		meters[key] = bar
	# Match the order of the care buttons, including Care before Rest.
	need_col.move_child(meters["Cleanliness"].get_parent(), 2)
	var menu_gap = Control.new()
	menu_gap.custom_minimum_size.x = 20
	header.add_child(menu_gap)
	header.add_child(camera_button)
	menu_button = UI.icon_button("Menu", preload("res://assets/manga/ui/menu.svg"), open_navigation, UI.PRIMARY)
	menu_button.custom_minimum_size = Vector2(78, 78) if size.y>size.x else Vector2(72,68)
	menu_button.get_meta("caption").visible = false
	menu_button.get_meta("picture").offset_bottom = -9
	menu_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	menu_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	UI.pill(menu_button,UI.PRIMARY)
	header.add_child(menu_button)
	body = UI.column(8)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(body)
	message_card = UI.card()
	message_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	layout.add_child(message_card)
	message = UI.hint_label("A little care makes a big world.", 22)
	message.custom_minimum_size.x = 300
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_card.add_child(message)
	actions = BoxContainer.new()
	actions.vertical = true
	actions.add_theme_constant_override("separation", 12)
	var dock_layer = Control.new()
	dock_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(dock_layer)
	action_dock = CenterContainer.new()
	action_dock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	action_dock.offset_left = -116
	action_dock.offset_right = 0
	action_dock.offset_top = -190
	action_dock.offset_bottom = 262
	action_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_layer.add_child(action_dock)
	action_dock.add_child(actions)
	var suggestion = UI.button("",func(): daily_shortcut(IslandMemories.suggestion(Game)),Color("fff6e5"))
	home_suggestion_card = suggestion
	suggestion.visible = false
	suggestion.tooltip_text="An optional idea. Tap to go there."
	suggestion.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	suggestion.offset_left = 0
	suggestion.offset_right = 210
	suggestion.offset_top = -140
	suggestion.offset_bottom = -12
	suggestion.grow_vertical = Control.GROW_DIRECTION_BEGIN
	utility_layer.add_child(suggestion)
	home_suggestion = UI.label("",22)
	home_suggestion.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home_suggestion.offset_left=18
	home_suggestion.offset_right=-18
	home_suggestion.offset_top=14
	home_suggestion.offset_bottom=-14
	home_suggestion.custom_minimum_size.x=174
	suggestion.add_child(home_suggestion)
	var action_colors = [Color("ffd387"), Color("9ed9b9"), Color("9ed9ed"), Color("c8bbec")]
	for i in 4:
		var kind: String = ["Feed", "Play", "Care", "Rest"][i]
		var b = UI.icon_button(IslandLife.action_label(kind), load("res://assets/manga/ui/" + kind.to_lower() + ".svg"), home_action.bind(kind), action_colors[i])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 44)
		b.add_theme_constant_override("h_separation", 12)
		b.custom_minimum_size = Vector2(116, 100)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		actions.add_child(b)
		if size.y>size.x: UI.dock_icon(b,kind,136)
		action_buttons[kind] = b
		if kind == "Rest":
			rest_button = b
	Game.notice.connect(_notice)
	last_coins = Game.coins
	Game.changed.connect(_update_needs)
	show_page("Home")
	_update_needs()
	dog_invitation = load("res://scripts/dog_invitation.gd").new()
	dog_invitation.host = self
	add_child(dog_invitation)
	if not Game.intro_seen:
		show_intro()
	if not Game.save_error.is_empty():
		_notice(Game.save_error)
	hud.set_meta("screen_layout_manual",true)
	resized.connect(func(): arrange_screen.call_deferred())
	arrange_screen.call_deferred()

func uses_scene_header() -> bool:
	if page in ["Fetch","Walk","Scent Trail"]: return true
	return page in LOCATION_PAGES or page.begins_with("Moment:") or page.begins_with("Festival:") or page in ["Life:Welcome Day","Surprise","Life:Playdate","Life:Training","Life:Beach Activities","Mystery"]

func arrange_header_space() -> void:
	header_space.visible=size.x>=size.y or not page_label.visible

func fit_title_paper() -> void:
	if not is_instance_valid(page_label) or not page_label.visible: return
	var font=page_label.get_theme_font("font")
	var extent=font.get_string_size(page_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,page_label.get_theme_font_size("font_size"))
	var paper=page_label.get_node("TitlePaper")
	paper.size=Vector2(minf(page_label.size.x,ceilf(extent.x)+24),page_label.size.y)

func arrange_screen() -> void:
	if not is_instance_valid(menu_button) or not is_instance_valid(action_dock): return
	var safe = UI.safe_insets(20)
	for edge in safe: hud.add_theme_constant_override("margin_"+edge,safe[edge])
	var portrait = size.y>size.x
	var home_care_row = portrait and page == "Home"
	if page in ["Fetch","Walk","Scent Trail"]:
		identity_card.visible = not portrait and page!="Scent Trail"
		needs_card.visible = not portrait
		page_label.visible = portrait or page=="Scent Trail"
	arrange_header_space()
	if page.begins_with("Festival:") and not event_finished:
		var destination="Fairground" if back_target()=="Fairground" else "Festivals"
		back_button.text=("‹ " if portrait else "‹ Back to ")+destination
		back_button.custom_minimum_size.x=150 if portrait else 190
	var available = size-Vector2(safe.left+safe.right,safe.top+safe.bottom)
	for item in [identity_card,needs_card]:
		var destination = utility_layer if portrait else header
		if item.get_parent()!=destination: item.reparent(destination)
	identity_line.vertical = not portrait
	identity_line.add_theme_constant_override("separation", 18 if portrait else 4)
	age_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if portrait else TextServer.OVERRUN_TRIM_ELLIPSIS
	status_paper.visible = portrait and identity_card.visible
	var surface=status_paper.get_theme_stylebox("panel")
	surface.set_border_width_all(0)
	var joined=portrait and uses_scene_header() and not identity_card.visible
	surface.set_corner_radius_all(38)
	for card in [identity_card,needs_card]:
		var paper = card.get_theme_stylebox("panel") as StyleBoxFlat
		var shared_paper = status_paper.visible and not (card==needs_card and home_care_row)
		paper.draw_center = not shared_paper
		paper.set_border_width_all(0 if shared_paper or home_care_row else 2)
		paper.content_margin_top = 0 if shared_paper and card==needs_card else 14
		if card==needs_card:
			paper.content_margin_top=144 if home_care_row else paper.content_margin_top
			paper.content_margin_bottom=24 if home_care_row else 14
			paper.set_corner_radius_all(40 if home_care_row else 24)
	var inline_needs = home_care_row or (portrait and available.x>=560)
	needs_card.get_child(0).columns = 4 if inline_needs else 2
	for key in meters:
		var col = meters[key].get_parent()
		var line = meter_labels[key].get_parent()
		var caption = col.get_node("Caption") if col.has_node("Caption") else line.get_node("Caption")
		var tip: Button = col.get_meta("tip_button")
		var tip_parent = meters[key] if home_care_row else line
		line.visible=not home_care_row
		meters[key].custom_minimum_size.y=16 if home_care_row else 10
		if tip.get_parent()!=tip_parent:
			tip.reparent(tip_parent)
			tip_parent.move_child(tip,0)
		tip.icon = null if home_care_row else UI.care_icon(key)
		tip.text=""
		if home_care_row:
			tip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			tip.offset_top=-12
			tip.offset_bottom=16
		else:
			tip.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		tip.accessibility_name = Game.need_label(key)+" details"
		tip.add_theme_font_size_override("font_size",24)
		caption.visible = not home_care_row
		meter_labels[key].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if home_care_row else HORIZONTAL_ALIGNMENT_RIGHT
		caption.add_theme_font_size_override("font_size",21 if inline_needs and available.x>=640 else 18)
		meter_labels[key].add_theme_font_size_override("font_size",27 if home_care_row else (23 if inline_needs else 20))
		var target = col if inline_needs else line
		if caption.get_parent()!=target:
			caption.reparent(target)
			target.move_child(caption, 0 if inline_needs else 1)
		meter_labels[key].size_flags_horizontal = Control.SIZE_EXPAND_FILL if inline_needs else Control.SIZE_FILL
		meters[key].custom_minimum_size.x = 0 if inline_needs else 166
	if portrait:
		header.add_theme_constant_override("separation",10)
		page_label.clip_text = true
		page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if joined else HORIZONTAL_ALIGNMENT_LEFT
		page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		identity_card.position = Vector2(0,0 if page=="Home" and not back_button.visible else 84)
		var width = available.x-(menu_button.get_combined_minimum_size().x+8 if page=="Home" else 0)
		identity_card.custom_minimum_size.x = width
		identity_card.size = Vector2(width,identity_card.get_combined_minimum_size().y)
		needs_card.position = Vector2(0,identity_card.position.y+(maxf(72,identity_card.size.y) if identity_card.visible else 0))
		needs_card.custom_minimum_size.x = available.x
		needs_card.size = Vector2(available.x,needs_card.get_combined_minimum_size().y)
		status_paper.position = identity_card.position
		status_paper.size = needs_card.position+needs_card.size-status_paper.position
		travel.vertical = false
		travel.add_theme_constant_override("separation",10)
		travel.position = Vector2(0,available.y-238)
		if home_care_row:
			status_paper.size = Vector2(available.x,maxf(72,identity_card.size.y))
			travel.position.y = status_paper.position.y + status_paper.size.y + 16
			needs_card.position.y = available.y-needs_card.size.y
		dismiss_task.visible=home_care_row
		travel.size = Vector2(available.x,80)
		for button in travel.get_children():
			button.custom_minimum_size.x = available.x*.40 if button==island_button else available.x*.60-10
			button.custom_minimum_size.y = 80
		actions.vertical = false
		actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action_dock.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		action_dock.offset_top = needs_card.get_rect().end.y+5
		action_dock.offset_bottom = action_dock.offset_top+112
		if home_care_row:
			action_dock.offset_top = needs_card.position.y+3
			action_dock.offset_bottom = action_dock.offset_top+136
		elif joined:
			status_paper.visible=true
			status_paper.position=Vector2.ZERO
			status_paper.size=Vector2(available.x,78)
		for button in action_buttons.values(): button.custom_minimum_size = Vector2((available.x-66)/4,136 if home_care_row else 100)
		camera_button.visible = false
		page_label.add_theme_font_size_override("font_size",20 if joined and size.x<540 else (26 if joined and page not in LOCATION_PAGES else 32))
		page_label.custom_minimum_size.x = 0
		page_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	else:
		header.add_theme_constant_override("separation",12 if page in ["Fetch","Walk","Scent Trail"] else 24)
		header.move_child(identity_card,2)
		var utility_index=mini(menu_button.get_index(),camera_button.get_index() if camera_button.get_parent()==header else menu_button.get_index())
		if needs_card.get_index()<utility_index: utility_index-=1
		header.move_child(needs_card,maxi(0,utility_index))
		identity_card.custom_minimum_size.x = 220
		needs_card.custom_minimum_size.x = 370
		travel.vertical = true
		travel.add_theme_constant_override("separation",16)
		travel.position = Vector2(0,196 if health_badge.visible else 156)
		travel.size = Vector2(210,0)
		for button in travel.get_children(): button.custom_minimum_size.x = 210
		actions.vertical = true
		action_dock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		action_dock.offset_left = -116
		action_dock.offset_top = -190
		action_dock.offset_bottom = 262
		for button in action_buttons.values(): button.custom_minimum_size = Vector2(116,100)
		camera_button.visible = false
	ScreenLayout.fit_content(body,available.x)
	for child in get_children():
		if child is Control and child!=hud and child!=world_host:
			ScreenLayout.fit_content(child,available.x)
	if is_instance_valid(habitat): habitat._resize_world()

var quiet_home_seconds=0.0
var offered_trick_day=""

func offer_favorite_trick(delta: float) -> void:
	if page!="Home" or not is_instance_valid(habitat) or not Game.home_greeted or not Game.is_processing() or Game.paused_at>0 or has_open_overlay() or not Game.can_explore():
		quiet_home_seconds=0
		return
	var dog=habitat.puppy
	if (dog.controlled or dog.napping or dog.awake_remaining<=dog.SETTLE_SECONDS
			or dog.carrying_toy or dog.returning_ball or dog.move_speed>1 or dog.position.distance_to(dog.target)>1
			or not dog.ready_for_growth_moment() or dog.expression_time>0 or habitat.shared_clock>=0):
		quiet_home_seconds=0
		return
	quiet_home_seconds+=delta
	if quiet_home_seconds<10.0: return
	quiet_home_seconds=0
	var today=IslandLife.today()
	if offered_trick_day==today: return
	var learned=[]
	for command in Game.life.training:
		if int(Game.life.training[command])>=5: learned.append(command)
	if learned.is_empty(): return
	offered_trick_day=today
	var command=learned[today.hash()%learned.size()]
	dog.react_to_care(command)
	show_feedback(Game.puppy_name+" remembers "+command+"!")

func _input(event: InputEvent) -> void:
	if page!="Home" or not is_instance_valid(habitat): return
	if not ((event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed)): return
	if Game.paused_at>0 or not Game.is_processing() or has_open_overlay(): return
	# Keep the HUD live so a tap on Feed, Brush, etc. still performs the action.
	quiet_home_seconds=0
	if habitat.puppy.home_press():
		habitat.wake_frame = Engine.get_process_frames()

func _process(delta: float) -> void:
	if page=="Home" and is_instance_valid(habitat):
		habitat.puppy.idle_paused = not Game.is_processing() or has_open_overlay() or habitat.shared_clock>=0
		update_home_care_feedback()
	offer_favorite_trick(delta)
	if page=="Home" and Game.intro_seen and not Game.home_greeted and Game.paused_at<=0 and Game.is_processing() and not has_open_overlay():
		greet_at_home()
	if not Game.pending_stage.is_empty() and Game.intro_seen and Game.paused_at<=0 and not has_open_overlay() and (page!="Home" or habitat.puppy.ready_for_growth_moment()):
		show_growth_moment()
	status_clock += delta
	message_card.visible = false
	if is_instance_valid(intro_overlay):
		return
	if status_clock > 8 and is_instance_valid(habitat) and page == "Home":
		message.text = home_hint() if Game.points == 0 else habitat.puppy.mood + "."
	for kind in action_buttons:
		var button: Button = action_buttons[kind]
		var remaining = float(Game.cooldowns.get(kind, 0))
		var blocked = Game.activity_block_reason() if kind == "Play" else ""
		button.disabled = remaining > 0 or not blocked.is_empty()
		var caption: Label = button.get_meta("caption")
		# Changing font overrides invalidates the layout. Only do that on a state change.
		var compact = not blocked.is_empty()
		var font_size = 17 if compact else (26 if size.y>size.x and size.x>=580 else 22)
		if caption.get_theme_font_size("font_size") != font_size:
			caption.add_theme_font_size_override("font_size",font_size)
		caption.offset_top = -58 if compact else (-46 if size.y>size.x else -36)
		var picture=button.get_meta("picture")
		if picture.anchor_bottom==0:
			picture.offset_bottom=minf(button.size.y-38,73 if compact else 89)
			picture.offset_top=8
			var low=Game.needs[{"Feed":"Hunger","Play":"Happiness","Care":"Cleanliness","Rest":"Energy"}[kind]]<35
			var pulse=0.045*sin(Time.get_ticks_msec()*.004) if low and not Game.reduce_motion and not button.disabled else 0.0
			picture.pivot_offset=picture.size*.5
			picture.scale=Vector2.ONE*(1.0+pulse)
			if button.get_meta("low_need",false)!=low:
				button.set_meta("low_need",low)
				button.get_theme_stylebox("normal").bg_color=Color("ffe4ad") if low else Color.TRANSPARENT
		else:
			picture.offset_bottom = -54 if compact else -36
		var action_name=IslandLife.action_label(kind)
		button.tooltip_text = blocked if not blocked.is_empty() else ("Getting ready. Try again shortly." if remaining > 0 else action_name)
		if kind != "Rest":
			var reason={"Visit Vet first":"Visit Vet", "Wake at Home first":"Wake first", "Needs a nap":"Needs rest"}.get(blocked,blocked)
			UI.button_caption(button,action_name if blocked.is_empty() else action_name+"\n"+reason)
			UI.button_wait(button, remaining, 6.0)
	if is_instance_valid(home_suggestion_card):
		var hint = home_hint() if page=="Home" and size.x>=size.y else ""
		var previous_hint = home_suggestion.text
		var was_visible = home_suggestion_card.visible
		home_suggestion_card.visible = page == "Home" and size.x>=size.y and not hint.is_empty() and not is_instance_valid(photo_overlay) and not is_instance_valid(notice_overlay) and not (is_instance_valid(dog_invitation) and dog_invitation.visible)
		home_suggestion.text = hint
		if home_suggestion_card.visible and (hint!=previous_hint or not was_visible or home_suggestion_card.get_meta("view_size",Vector2.ZERO)!=size):
			arrange_home_hint.call_deferred()
	refresh_save_notice()

func refresh_save_notice() -> void:
	if not Game.save_error.is_empty():
		if reported_save_error != Game.save_error or not is_instance_valid(notice_overlay) or not notice_overlay.get_meta("save_error", false):
			reported_save_error = Game.save_error
			show_feedback(Game.save_error, true)
		notice_overlay.visible = not is_instance_valid(resident_overlay) and not photo_busy
	elif not reported_save_error.is_empty():
		reported_save_error = ""
		if is_instance_valid(notice_overlay) and notice_overlay.get_meta("save_error", false):
			notice_overlay.queue_free()
			notice_overlay = null

func home_hint() -> String:
	if PuppyHealth.unwell(Game):
		return "Visit Leah for a free checkup."
	if Game.resting:
		return "A cozy nap. Choose Wake when ready."
	var lowest = "Hunger"
	for key in Game.NEEDS:
		if Game.needs[key] < Game.needs[lowest]:
			lowest = key
	if Game.needs[lowest] >= 45:
		return "Try next →\n"+IslandMemories.suggestion(Game).text if Game.points>0 else "Try Feed, Play or Brush."
	return Game.puppy_name + {"Hunger":" could use a meal.","Happiness":" would enjoy a little play.","Energy":" could use a nap.","Cleanliness":" could use a brush."}[lowest]

func _notice(text: String) -> void:
	message.text = text
	status_clock = 0
	show_feedback(text)

func home_message_position(message_size: Vector2) -> Vector2:
	var safe = UI.safe_insets(20)
	var preferred = Vector2(safe.left,identity_card.get_global_rect().end.y+12)
	if size.y>size.x:
		preferred.x=(size.x-message_size.x)*.5
		preferred.y=travel.get_global_rect().end.y+20
	var blocked: Array[Rect2] = []
	if is_instance_valid(reward_notice) and reward_notice.visible: blocked.append(reward_notice.get_global_rect().grow(8))
	for control in [identity_card,island_button,daily_button,camera_button,needs_card,menu_button,actions]:
		if control.is_visible_in_tree(): blocked.append(control.get_global_rect().grow(8))
	if is_instance_valid(habitat):
		blocked.append(habitat.puppy.sprite.get_global_transform()*habitat.puppy.sprite.get_rect())
		for prop in habitat.decor_sprites.values():
			blocked.append(prop.get_global_transform()*prop.get_rect())
	var xs = [preferred.x,safe.left,size.x-safe.right-message_size.x]
	var ys = [preferred.y,size.y-safe.bottom-message_size.y]
	for rect in blocked:
		xs.append(rect.end.x+8)
		xs.append(rect.position.x-message_size.x-8)
		ys.append(rect.end.y+8)
		ys.append(rect.position.y-message_size.y-8)
	var best = preferred
	var distance = INF
	for x in xs:
		for y in ys:
			var candidate = Rect2(Vector2(x,y),message_size)
			if x<safe.left or y<safe.top or candidate.end.x>size.x-safe.right or candidate.end.y>size.y-safe.bottom: continue
			var free = true
			for rect in blocked:
				if candidate.intersects(rect):
					free = false
					break
			var score = absf(x-preferred.x)*2+absf(y-preferred.y)
			if free and score<distance:
				best = candidate.position
				distance = score
	return best

func arrange_home_hint() -> void:
	if not is_instance_valid(home_suggestion_card) or not home_suggestion_card.visible: return
	home_suggestion_card.custom_minimum_size.y=maxf(84,home_suggestion.get_minimum_size().y+28)
	home_suggestion_card.size = Vector2(210,home_suggestion_card.get_combined_minimum_size().y)
	home_suggestion_card.global_position = home_message_position(home_suggestion_card.size)
	home_suggestion_card.set_meta("view_size",size)

func arrange_home_notice(notice_ref: WeakRef, card_ref: WeakRef, width: float) -> void:
	var notice=notice_ref.get_ref()
	var card=card_ref.get_ref()
	if not is_instance_valid(notice) or not is_instance_valid(card) or notice.is_queued_for_deletion(): return
	notice.size=Vector2(width,card.get_combined_minimum_size().y)
	notice.position=home_message_position(notice.size)

func show_feedback(text: String, persistent_save_error: bool = false) -> void:
	if notice_tween != null and notice_tween.is_valid():
		notice_tween.kill()
	if is_instance_valid(notice_overlay):
		notice_overlay.queue_free()
	var overlay = CenterContainer.new()
	notice_overlay = overlay
	overlay.set_meta("save_error", persistent_save_error)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var at_home = page == "Home"
	var portrait_home = at_home and size.y>size.x
	var notice_width=210.0
	if at_home:
		var safe = UI.safe_insets(20)
		if portrait_home:
			notice_width=minf(clampf(text.length()*15+48,310,570),size.x-safe.left-safe.right)
		overlay.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		overlay.offset_left = safe.left
		overlay.offset_right = safe.left+notice_width
		overlay.offset_top = -safe.bottom-150
		overlay.offset_bottom = -safe.bottom
		overlay.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
		overlay.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		overlay.offset_top = 175
		overlay.offset_bottom = 255
	add_child(overlay)
	var panel = UI.card()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(panel)
	var text_label = UI.hint_label(text, 26 if portrait_home else 22)
	if portrait_home:
		var paper=UI.style(BeachStyle.PAPER,34)
		paper.set_border_width_all(0)
		panel.add_theme_stylebox_override("panel",paper)
	text_label.custom_minimum_size.x = notice_width-40 if at_home else clampf(text.length() * 9.0, 220, 520)
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(text_label)
	if at_home:
		var overlay_ref = weakref(overlay)
		var panel_ref = weakref(panel)
		panel.minimum_size_changed.connect(arrange_home_notice.bind(overlay_ref,panel_ref,notice_width))
		# A user can close the whole scene before the next layout pass.
		call_deferred("arrange_home_notice",overlay_ref,panel_ref,notice_width)
	if persistent_save_error:
		return
	notice_tween = create_tween()
	notice_tween.tween_interval(clampf(text.length()*.048,2.2,4.8))
	notice_tween.tween_property(overlay, "modulate:a", 0.0, 0.3)
	notice_tween.tween_callback(overlay.queue_free)

func _update_needs() -> void:
	var task = IslandJourney.next(Game)
	var gift_ready = not DailyCheckIn.pending(Game).is_empty() and not task.has("thread") and not PuppyHealth.unwell(Game)
	var task_name: String = "Collect your gift" if gift_ready else task.get("title","All done today")
	var heading = "Gift ready" if gift_ready else task.get("thread","To-do Today")
	if daily_button.text!=task_name or daily_heading.text!=heading:
		daily_heading.text=heading
		UI.button_caption(daily_button,task_name)
		var prompt=task_name if gift_ready else task.get("short_title",task_name)
		var art=preload("res://assets/manga/ui/coin.svg") if gift_ready else load("res://assets/manga/ui/"+task.get("icon","sunset")+".svg")
		if not gift_ready and task.get("focus","")=="Feed" and size.y>size.x:
			prompt="Feed "+Game.puppy_name
			art=UI.island_icon("Feed")
		daily_button.get_meta("caption").text=prompt
		daily_button.get_meta("picture").texture=art
		daily_button.tooltip_text = heading+" · "+task_name
		daily_button.accessibility_name = daily_button.tooltip_text
	daily_button.visible=page=="Home" and dismissed_task!=task_name+IslandLife.today()
	var gained = Game.coins - last_coins
	last_coins = Game.coins
	if gained > 0 and is_inside_tree():
		show_coin_reward(gained)
	for key in meters:
		if key=="Hunger" and page=="Home" and is_instance_valid(habitat):
			continue
		set_meter(key,Game.needs[key])
		meter_labels[key].text = str(int(Game.needs[key]))
		meter_labels[key].tooltip_text = "%s: %d" % [Game.need_label(key), int(Game.needs[key])]
	name_label.text = Game.puppy_name
	var stage = Game.growth_stage()
	if age_label.text != stage:
		age_label.text = stage
		age_label.add_theme_font_size_override("font_size",20 if stage.length()>14 else 24)
	days_label.text = "Day %d" % Game.days_played()
	health_badge.visible = page == "Home" and PuppyHealth.unwell(Game)
	if is_instance_valid(travel) and size.x>=size.y:
		travel.position.y = 196 if health_badge.visible else 156
	update_home_care_feedback()

func set_meter(key: String, value: float) -> void:
	var bar=meters[key]
	var previous=bar.get_meta("target",-1.0)
	if is_equal_approx(previous,value): return
	bar.set_meta("target",value)
	if meter_tweens.has(key): meter_tweens[key].kill()
	if previous<0 or absf(value-bar.value)<1 or Game.reduce_motion or page!="Home":
		bar.value=value
		return
	meter_tweens[key]=bar.create_tween()
	meter_tweens[key].tween_property(bar,"value",value,.35).set_trans(Tween.TRANS_SINE)

func update_home_care_feedback() -> void:
	if is_instance_valid(meter_tip):
		var stat=meter_tip.get_meta("stat")
		var score=int(Game.needs[stat])
		if stat=="Hunger" and is_instance_valid(habitat) and habitat.puppy.waiting_for_bite():
			score=int(meter_labels.Hunger.text)
		meter_tip.get_meta("score_label").text="%s  %d/100" % [Game.need_label(stat),score]
	var resting_caption = "Wake" if Game.resting else "Rest"
	if page=="Home" and is_instance_valid(habitat) and is_instance_valid(habitat.puppy):
		var dog = habitat.puppy
		if Game.resting and dog.settling_for_rest:
			resting_caption = "Settling…"
		if not dog.waiting_for_bite() and meter_labels.Hunger.text!=str(int(Game.needs.Hunger)):
			set_meter("Hunger",Game.needs.Hunger)
			meter_labels.Hunger.text = str(int(Game.needs.Hunger))
			meter_labels.Hunger.tooltip_text = "Fullness: %d" % int(Game.needs.Hunger)
	if rest_button.get_meta("caption").text != resting_caption:
		UI.button_caption(rest_button,resting_caption)

func clear_body() -> void:
	clear_meter_tip()
	habitat = null
	for parent in [body, world_host]:
		for child in parent.get_children():
			parent.remove_child(child)
			child.queue_free()

func update_navigation() -> void:
	ScreenLayout.schedule()
	for button in [back_button,camera_button]:
		if page in LOCATION_PAGES or page == "Home":
			BeachStyle.style_button(button,BeachStyle.PAPER)
		else:
			BeachStyle.restore_button(button)
	if size.y>size.x and uses_scene_header(): UI.toolbar_action(back_button)
	camera_button.icon = preload("res://assets/manga/ui/beach_camera.svg")
	var header = menu_button.get_parent()
	# Keep map controls together on the left, clear of the distant tower.
	var compact_header = size.x>=size.y and page in ["Island","Lighthouse"]
	header.move_child(menu_button,page_label.get_index()+1 if compact_header else header.get_child_count()-1)
	page_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if compact_header else Control.SIZE_EXPAND_FILL
	var camera_parent = menu_button.get_parent()
	if camera_button.get_parent() != camera_parent:
		camera_button.reparent(camera_parent)
	if page != "Home":
		var camera_index = menu_button.get_index()-(1 if camera_button.get_index() < menu_button.get_index() else 0)
		camera_parent.move_child(camera_button,camera_index)
	camera_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	camera_button.visible = false
	var scene_page = page in ["Home", "Park", "Beach", "Puppy Club", "Vet Clinic", "Lighthouse", "Harbor", "Keeper’s Cottage", "Lighthouse Room", "Fetch", "Walk", "Scent Trail"]
	identity_card.visible = page == "Home" or (size.x>=size.y and page in ["Fetch", "Walk"])
	bag_button.visible = false
	island_button.visible = page == "Home"
	home_button.visible = false
	back_button.visible = page != "Home" or back_target()=="Life:Friends"
	back_button.text = "‹ Back to Lighthouse" if page == "Lighthouse Room" else ("‹ Back to Park" if page == "Scent Trail" else ("‹ Back to Island" if page in LOCATION_PAGES else ("‹ Back to Beach" if page == "Life:Beach Activities" else "‹ Back")))
	back_button.custom_minimum_size = Vector2(220 if page == "Lighthouse Room" else (190 if page in LOCATION_PAGES or page == "Life:Beach Activities" else 112), 68)
	page_label.visible = page != "Home" and (size.y>size.x or page not in ["Fetch", "Walk"])
	if page == "Life:Welcome Day":
		back_button.text = "‹ Back to Puppy Club"
		back_button.custom_minimum_size.x = 250
	page_label.text = {"Life:Photos":"Photo Album", "Life:Home":"Home Décor", "Life:Finds":"Keepsakes", "Life:Dog":"My Dog", "Life:Training":"Training", "Life:Wardrobe":"Wardrobe", "Life:Friends":"Friends", "Lighthouse Room":"Lighthouse Visit", "Life:Stories":"Island Stories", "Life:Dog Friends":"Dog Friends", "Life:Beach Activities":"Beach games", "Life:Daily":"To-do Today", "Life:Health Record": "Health History", "Life:Lantern":"Harbor light", "Life:Deliveries": "Harbor Parcels", "Life:Playdate": "Puppy Playdate", "Island": "Island Map", "Shop": "June’s Shop", "Vet Supplies": "Vet Supplies", "Bag": "Your Bag", "Journal": "Puppy Journal", "My Dogs": "My Dog"}.get(page, "Puppy Playdate" if page == "Life:Playdate" else ("Island Life" if page.begins_with("Life") else page))
	daily_button.visible = page=="Home" and dismissed_task!=daily_button.text+IslandLife.today()
	if page.begins_with("Moment:"):
		page_label.text = IslandMoments.PLACES.get(page.get_slice(":",1),"Island moment")
		if size.y>size.x:
			page_label.text = IslandMoments.TITLES[page.get_slice(":",1)]
		back_button.text = "‹ Back"
		camera_button.visible = false
	if page == "Life:Welcome Day":
		page_label.text = "Welcome Day"
	if page in ["Life:Club Plans","Shop Goods","Vet Supplies"]: page_label.visible=false
	if page.begins_with("Plans:"): page_label.visible=false
	if page=="Surprise": page_label.text="Little visits" if Game.life.surprises.kind=="Visit" else "Neighbor help"
	if page.begins_with("Festival:"):
		page_label.text=IslandFestivals.EVENTS.get(page.get_slice(":",1),{}).get("name","Island gathering")
	if page=="Life:Events": page_label.text="Festivals"
	if page_label.text=="Keeper’s Cottage" and (page.begins_with("Moment:") or size.y>size.x): page_label.text="Cottage"
	if page=="Lighthouse Room" and size.y>size.x: page_label.text="Lookout"
	var back_to = back_target()
	var back_name: String = {"My Dogs":"My Dog","Life:Dog":"My Dog","Life:Home":"Home Décor","Life:Photos":"Photo Album","Life:Finds":"Keepsakes","Life:Events":"Festivals","Shop":"Shop","Life:Daily":"Today","Life:Wardrobe":"Wardrobe","Life:Dog Friends":"Dog Friends","Life:Health Record":"Health History","Shop Goods":"Shop","Life":"Island life"}.get(back_to,back_to.get_slice(":",1) if back_to.begins_with("Life:") else back_to)
	if back_to.begins_with("Plans:"): back_name={"Keeper’s Cottage":"Cottage plans","Vet Clinic":"More care","Shop":"Picks & errands","Lighthouse Room":"Lookout plans"}.get(back_to.get_slice(":",1),back_to.get_slice(":",1)+" plans")
	if page.begins_with("Plans:"): back_name={"Keeper’s Cottage":"Cottage","Lighthouse Room":"Lookout room"}.get(back_to,back_name)
	if size.y>size.x and back_name=="Keeper’s Cottage": back_name="Cottage"
	if back_name.length()<=16 and not back_to.begins_with("Moment:"):
		back_button.text = "‹ Back to "+back_name
		back_button.custom_minimum_size.x = 190 if back_name.length()<11 else 250
		if page in ["Fetch","Walk"] or (size.y>size.x and (uses_scene_header() or back_name.length()+page_label.text.length()>21)):
			back_button.text="‹ "+back_name
			back_button.custom_minimum_size.x=112
	if page.begins_with("Festival:") and not event_finished and size.y>size.x:
		back_button.text="‹ "+back_name
		back_button.custom_minimum_size.x=150
	if page.begins_with("Moment:") and size.y>size.x:
		back_button.text="‹ "+back_name
		back_button.custom_minimum_size.x=112
		if size.x<540:
			page_label.text={"Beach":"Shell hunt","Recall":"Recall","Home":"Play","Lighthouse":"Gathering","Cottage":"Help Ren"}[page.get_slice(":",1)]
	if size.y>size.x and size.x<540 and uses_scene_header():
		back_button.text="‹"
		back_button.custom_minimum_size.x=56
		back_button.accessibility_name="Back to "+back_name
	else:
		back_button.accessibility_name=""
	fit_title_paper.call_deferred()
	island_button.get_parent().visible = page == "Home"
	actions.visible = page == "Home"
	needs_card.visible = page=="Home" or (size.x>=size.y and page in ["Fetch","Walk","Scent Trail"])
	message_card.visible = false
	health_badge.visible = page == "Home" and PuppyHealth.unwell(Game)
	for key in nav_buttons:
		nav_buttons[key].visible = page not in ["Fetch", "Walk"] or key == "Home"
		nav_buttons[key].modulate = Color("ffe3a5") if key == page else Color.WHITE

func set_scenery(location: String) -> void:
	habitat = preload("res://scenes/home.tscn").instantiate()
	habitat.location = location
	habitat.scene_page = page
	habitat.indoor_page = page.begins_with("Plans:") or page in ["Shop Goods","Vet Supplies","Life:Club Plans","Life:Health Record","Life:Dog Friends","Life:Friends","Life:Stories","Life:Events","Life:Deliveries","Life:Lantern"]
	habitat.location_presentation = habitat.indoor_page or page in LOCATION_PAGES or page == "Life:Beach Activities"
	habitat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_host.add_child(habitat)
	if habitat.indoor_page:
		habitat.present_location_dog()
	if page in ["Harbor","Park","Puppy Club","Beach","Shop","Fairground"]:
		var keepsakes=load("res://scripts/festival_decor.gd").new()
		keepsakes.place=page
		habitat.background.add_child(keepsakes)
	if page == "Home" and not Game.pending_home_reaction.is_empty():
		habitat.puppy.react_to_care(Game.pending_home_reaction)
		Game.pending_home_reaction = ""
		Game.first_home_visit_today = false
		Game.home_greeted = true
		Game.welcome_away_seconds = 0.0
	elif page=="Home" and Game.intro_seen and not Game.home_greeted:
		greet_at_home()

func greet_at_home() -> void:
	if not is_instance_valid(habitat): return
	var first_today=Game.first_home_visit_today
	Game.first_home_visit_today=false
	Game.home_greeted = true
	return_memory_pending = Game.welcome_away_seconds>=1800 or Game.fetches>0
	var dog=habitat.puppy
	dog.welcome_player(Game.welcome_away_seconds)
	if dog.welcome_ball and dog.welcome_duration>0:
		var show_ball_note=func():
			if page=="Home" and is_instance_valid(dog) and dog.welcome_duration>0 and dog.expression_time>0 and not has_open_overlay() and not is_instance_valid(notice_overlay):
				show_feedback(Game.puppy_name+" brought the ball!")
		get_tree().create_timer(.2+dog.welcome_hops*.6).timeout.connect(show_ball_note,CONNECT_ONE_SHOT)
	elif first_today and Game.pending_stage.is_empty() and Game.can_explore() and Game.save_error.is_empty():
		# Defer until Home has laid out its controls. Never replace a task response or celebration.
		var greeting={
			"Playful":"Mochi is ready to play!",
			"Curious":"Where will you and Mochi explore today?",
			"Cuddly":"Mochi would love a pat."
		}[IslandLife.personality(Game)]
		if dog.napping: greeting="Mochi is dreaming of you."
		show_daily_greeting.call_deferred(dog,Game.personalize(greeting))
	Game.welcome_away_seconds = 0.0

func show_daily_greeting(dog: PuppyActor, greeting: String) -> void:
	if page!="Home" or not is_instance_valid(dog) or not is_instance_valid(habitat) or dog!=habitat.puppy: return
	if has_open_overlay() or is_instance_valid(notice_overlay) or not Game.is_processing(): return
	show_feedback(greeting)

func open_item_browser() -> Control:
	var browser = body.get_node_or_null("GoodsBrowser") if is_instance_valid(body) else null
	if browser and is_instance_valid(browser.detail_overlay) and browser.detail_overlay.is_visible_in_tree():
		return browser
	return null

func album_browser() -> Control:
	if page == "Life:Photos" and body.get_child_count() > 0:
		var browser = body.get_child(0)
		if is_instance_valid(browser.album_overlay): return browser
	return null

func has_open_overlay() -> bool:
	if open_item_browser() or album_browser(): return true
	for overlay in [intro_overlay,stage_overlay,resident_overlay,tip_overlay,navigation_overlay,photo_overlay,leave_overlay]:
		if is_instance_valid(overlay): return true
	return false

func show_page(dest: String, defer_picnic: bool = false) -> void:
	if is_instance_valid(navigation_overlay): close_navigation()
	if dest.begins_with("Festival:") and dest.get_slice(":",1) not in IslandFestivals.EVENTS:
		dest = "Life:Events"
	if dest=="Tug" and (not Game.can_explore() or Game.cooldowns.get("Play",0)>0):
		show_feedback("A little rest or breather first. Tug will wait.")
		return
	if dest=="Mystery" and Game.life.connections.mystery not in [1,2,3]:
		dest = "Puppy Club"
	if dest=="Plans:Fairground": dest="Fairground"
	if dest=="Fairground" and not IslandFestivals.fairground_open(Game):
		show_feedback("Join two different neighbor festivals to open the Fairground.")
		return
	if dest == "Lighthouse Room" and not IslandAdventure.tower_open(Game):
		show_feedback("Help Ren finish the cottage restoration first.")
		return
	if is_instance_valid(reward_notice):
		reward_notice.queue_free()
		reward_notice = null
		reward_total = 0
		reward_version += 1
	if notice_tween != null and notice_tween.is_valid():
		notice_tween.kill()
	if is_instance_valid(notice_overlay):
		notice_overlay.queue_free()
	notice_overlay = null
	if dest == "Menu":
		if not Game.save_game():
			_notice(Game.save_error)
			return
		get_tree().change_scene_to_file("res://scenes/start_menu.tscn")
		return
	if release_resident.is_valid():
		release_resident.call()
		pending_location_refresh=""
	if dest not in ["Shop","Shop Goods","Plans:Shop"]:
		shop_toy_seen_this_visit=false
	var leaving_festival = page.begins_with("Festival:") and dest=="Life:Events"
	if leaving_festival:
		event_origin = festival_list_origin
		# A featured event can also be entered directly from the Club.
		if not page_history.is_empty() and page_history.back()==dest:
			page_history.pop_back()
	elif dest == "Home" and favor_return_place!="Home":
		page_history.clear()
	elif not returning_to_page and page != dest:
		page_history.append(activity_origin if page in ["Fetch", "Walk"] else page)
		if page_history.size() > 20:
			page_history.pop_front()
	if page in LOCATION_PAGES:
		event_origin = page
	elif not (leaving_festival or page.begins_with("Plans:") or page.begins_with("Moment:") or page in ["Life:Club Plans","Life:Events","Life:Welcome Day","Life:Training","Life:Dog Friends","Life:Beach Activities"]):
		event_origin = "Home"
	event_finished = false
	if dest!=favor_return_place and dest not in ["Fetch","Walk"]:
		favor_return_place = ""
	if dest!=page and (page in ["Home","Island"] or page in LOCATION_PAGES) and dest in IslandConnections.FAVORITE_LINES:
		IslandConnections.record_outing(Game,dest)
	page = dest
	if dest.begins_with("Festival:"):
		festival_list_origin = event_origin
	if dest in Art.BACKGROUNDS:
		current_place = {"Lighthouse Room":"Lighthouse","Fairground":"Puppy Club"}.get(dest,dest)
	clear_body()
	update_navigation()
	if dest=="Mystery":
		current_place = IslandConnections.mystery_step(Game).place
		page_label.text = "The missing welcome star"
		set_scenery(current_place)
		var mystery = load("res://scripts/island_mystery_view.gd").new()
		mystery.host = self
		world_host.add_child(mystery)
		return
	if dest.begins_with("Festival:"):
		var id=dest.get_slice(":",1)
		current_place=IslandFestivals.EVENTS[id].place
		set_scenery(current_place)
		var festival=load("res://scripts/festival_view.gd").new()
		festival.host=self
		festival.event_id=id
		world_host.add_child(festival)
		return
	if dest.begins_with("Plans:"):
		var place=dest.get_slice(":",1)
		if place not in LOCATION_PAGES:
			show_page("Island")
			return
		if place=="Puppy Club":
			show_page("Life:Club Plans")
			return
		if place=="Lighthouse Room" and not IslandAdventure.tower_open(Game):
			show_page("Lighthouse")
			return
		current_place=place
		set_scenery(place)
		var hub=load("res://scripts/location_hub.gd").new()
		hub.host=self
		hub.location=place
		hub.plans_mode=true
		hub.size_flags_vertical=Control.SIZE_EXPAND_FILL
		body.add_child(hub)
		return
	if dest=="Surprise":
		if Game.life.surprises.kind.is_empty():
			show_page("Home")
			return
		if not Game.can_explore():
			show_page("Home")
			show_feedback("A little rest or recovery first. Your visitor and clues will wait.")
			return
		if not Game.life.surprises.accepted:
			var reply=IslandSurprises.respond(Game,true,event_origin)
			if not reply.ok:
				show_page("Home")
				show_feedback(reply.text)
				return
		event_origin=Game.life.surprises.get("origin","Home")
		current_place=IslandSurprises.place(Game)
		set_scenery(current_place)
		var surprise=load("res://scripts/neighbor_surprise_view.gd").new()
		surprise.host=self
		world_host.add_child(surprise)
		return
	if dest.begins_with("Moment:"):
		var kind = dest.get_slice(":",1)
		if kind in IslandMoments.PLACES:
			current_place = IslandMoments.PLACES[kind]
			set_scenery(current_place)
			var moment = load("res://scripts/island_moment_view.gd").new()
			moment.host = self
			moment.kind = kind
			world_host.add_child(moment)
		return
	if dest.begins_with("Life"):
		life_page(dest.get_slice(":", 1) if ":" in dest else "Dog")
		return
	match dest:
		"Tug":
			set_scenery("Home")
			var tug = load("res://scripts/tug.gd").new()
			tug.host = self
			world_host.add_child(tug)
		"Scent Trail":
			set_scenery("Park")
			var trail = load("res://scripts/scent_trail.gd").new()
			trail.host = self
			trail.size_flags_vertical = Control.SIZE_EXPAND_FILL
			body.add_child(trail)
		"Home":
			set_scenery("Home")
			_update_needs()
			# Start on the saved values. Only changes during this visit should animate.
			for key in meters:
				if meter_tweens.has(key): meter_tweens[key].kill()
				meters[key].value=Game.needs[key]
				meters[key].set_meta("target",Game.needs[key])
				meter_labels[key].text=str(int(Game.needs[key]))
			var open_space = Control.new()
			open_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
			open_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
			body.add_child(open_space)
		"Island": island()
		"Journal": journal_page()
		"My Dogs": dogs_page()
		"Fairground", "Puppy Club", "Shop", "Vet Clinic", "Lighthouse", "Lighthouse Room", "Park", "Beach", "Harbor", "Keeper’s Cottage": location_page(dest,defer_picnic)
		"Bag": goods_page(false)
		"Shop Goods": goods_page(true)
		"Vet Supplies": goods_page(true, true)

func return_neighbor_item() -> void:
	var request: Dictionary = Game.life.surprises
	if not request.kind in IslandSurprises.REQUESTS: return
	var place: String = IslandSurprises.REQUESTS[request.kind].place
	if not IslandSurprises.ready_at(Game,place) or Game.paused_at>0: return
	show_page(place)
	body.get_child(0).complete_neighbor_request()

func set_event_finished(done: bool) -> void:
	if event_finished == done: return
	event_finished = done
	if done and is_instance_valid(habitat) and is_instance_valid(habitat.puppy):
		habitat.puppy.finish_moment()
	update_navigation()

func back_target() -> String:
	if event_finished: return event_origin
	if page==favor_return_place and not favor_return_place.is_empty():
		return "Life:Friends"
	if page=="Surprise": return IslandSurprises.place(Game)
	if page.begins_with("Plans:"): return page.get_slice(":",1)
	if page in ["Life:Club Plans","Fairground"]: return "Puppy Club"
	if page.begins_with("Festival:"): return "Fairground" if festival_list_origin=="Fairground" else "Life:Events"
	if page=="Tug": return "Home"
	if page=="Mystery": return current_place
	if page.begins_with("Moment:"): return IslandMoments.PLACES.get(page.get_slice(":",1),"Home")
	if page=="Life:Welcome Day": return "Puppy Club"
	if page=="Lighthouse Room": return "Lighthouse"
	if page=="Scent Trail": return "Park"
	if page in LOCATION_PAGES: return "Island"
	if page in ["Fetch","Walk"]: return activity_origin
	if page=="Life:Beach Activities": return "Beach"
	if not page_history.is_empty(): return page_history.back()
	return {"Life:Training":"Park","Life:Playdate":"Puppy Club","Life:Deliveries":"Harbor","Life:Health Record":"Vet Clinic","Vet Supplies":"Vet Clinic","Shop Goods":"Shop"}.get(page,"Home")

func go_back() -> void:
	var album = album_browser()
	if album:
		album.close_album_overlay()
		return
	var browser = open_item_browser()
	if browser:
		browser.close_details()
		return
	if page==favor_return_place and not event_finished and not favor_return_place.is_empty():
		while not page_history.is_empty():
			if page_history.pop_back()=="Life:Friends": break
		returning_to_page = true
		show_page("Life:Friends")
		returning_to_page = false
		return
	if event_finished:
		request_page(event_origin)
		return
	if page=="Surprise":
		request_page(IslandSurprises.place(Game))
		return
	if page.begins_with("Plans:"):
		request_page(page.get_slice(":",1))
		return
	if page in ["Life:Club Plans","Fairground"]:
		request_page("Puppy Club")
		return
	if page.begins_with("Festival:"):
		request_page(back_target())
		return
	if page=="Tug":
		request_page("Home")
		return
	if page=="Mystery":
		request_page(current_place)
		return
	if page.begins_with("Moment:"):
		request_page(IslandMoments.PLACES.get(page.get_slice(":",1),"Home"))
		return
	if page == "Life:Welcome Day":
		request_page("Puppy Club")
		return
	if page == "Lighthouse Room":
		request_page("Lighthouse")
		return
	if page == "Scent Trail":
		request_page("Park")
		return
	if page in LOCATION_PAGES:
		page_history.clear()
		returning_to_page = true
		request_page("Island")
		returning_to_page = false
		return
	if page in ["Fetch", "Walk"]:
		request_page(activity_origin)
		return
	if page in ["Life:Training", "Life:Playdate", "Life:Deliveries", "Life:Health Record", "Vet Supplies", "Shop Goods"]:
		var origin = {"Life:Training":"Park", "Life:Playdate":"Puppy Club", "Life:Deliveries":"Harbor", "Life:Health Record":"Vet Clinic", "Vet Supplies":"Vet Clinic", "Shop Goods":"Shop"}[page]
		if not page_history.is_empty():
			origin = page_history.pop_back()
		returning_to_page = true
		request_page(origin)
		returning_to_page = false
		return
	if page == "Life:Beach Activities":
		request_page("Beach")
		return
	var destination = page_history.pop_back() if not page_history.is_empty() else "Home"
	returning_to_page = true
	show_page(destination)
	returning_to_page = false

func start_activity(kind: String, return_to: String="") -> void:
	if not Game.can_explore():
		_notice(Game.personalize("Mochi needs to recover first. Visit Vet Clinic for a free checkup." if PuppyHealth.unwell(Game) else "Rest at Home first. Mochi needs to be awake with 15 energy."))
		return
	activity_origin = page if page in LOCATION_PAGES else ("Home" if page in ["Home","Surprise"] and Game.life.surprises.kind=="Visit" else ("Park" if kind == "Fetch" else "Beach"))
	if not return_to.is_empty(): activity_origin=return_to
	event_finished = false
	clear_body()
	page = kind
	current_place = "Park" if kind == "Fetch" else "Beach"
	update_navigation()
	set_scenery("Park" if kind == "Fetch" else "Beach")
	var scene = load("res://scenes/" + kind.to_lower() + ".tscn").instantiate()
	scene.habitat = habitat
	scene.return_place = activity_origin
	scene.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scene.finished.connect(show_page.bind(activity_origin))
	body.add_child(scene)

func island() -> void:
	var map = load("res://scripts/island_map.gd").new()
	Sound.set_location("Island")
	map.host = self
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_host.add_child(map)
	var spacer = Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(spacer)

func visit(place: String) -> void:
	match place:
		"Home": show_page("Home")
		"Park": show_page("Park")
		"Beach": show_page("Beach")
		"Puppy Club", "Shop", "Vet Clinic", "Harbor", "Keeper’s Cottage": show_page(place)
		"Lighthouse (Later)", "Lighthouse": show_page("Lighthouse")
	show_arrival(place)

func page_panel(compact: bool=false) -> VBoxContainer:
	var bg = TextureRect.new()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.75, 0.78, 0.76)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_host.add_child(bg)
	Daylight.apply_home(bg)
	var inset = MarginContainer.new()
	inset.add_theme_constant_override("margin_left", 0)
	inset.size_flags_vertical = Control.SIZE_SHRINK_CENTER if compact else Control.SIZE_EXPAND_FILL
	body.add_child(inset)
	var panel = UI.card()
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER if compact else Control.SIZE_EXPAND_FILL
	inset.add_child(panel)
	var col = UI.column(12)
	panel.add_child(col)
	return col

func journal_page() -> void:
	var col = page_panel()
	col.add_child(UI.label(Game.puppy_name + "'s Growth Journey", 30))
	col.add_child(UI.button("Photos",show_page.bind("Life:Photos"),Color("c2ecf4")))
	col.add_child(UI.button("Island stories",show_page.bind("Life:Stories"),Color("f9d8e2")))
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var content = UI.column(14)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	var sections=content
	content=UI.column(12)
	sections.add_child(content)
	var goals=content
	var memories=UI.column(12)
	memories.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	sections.add_child(memories)
	memories.hide()
	var tabs=HBoxContainer.new()
	col.add_child(tabs)
	col.move_child(tabs,1)
	var group=ButtonGroup.new()
	for name in ["Goals","Memories"]:
		var tab=UI.button(name,func():
			goals.visible=name=="Goals"
			memories.visible=not goals.visible
			scroll.scroll_vertical=0
		,Color("c8eddd"))
		tab.icon=preload("res://assets/manga/ui/welcome_ribbon.svg") if name=="Goals" else preload("res://assets/manga/ui/camera.svg")
		tab.expand_icon=true
		tab.add_theme_constant_override("icon_max_width",38)
		tab.toggle_mode=true
		tab.button_group=group
		tab.button_pressed=name=="Goals"
		tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tabs.add_child(tab)
	content.add_child(UI.label(Game.growth_stage(), 28, UI.TEAL))
	var milestone = Game.growth_milestone()
	if Game.is_puppy():
		content.add_child(UI.label("Next milestone · %s   %d%%" % [milestone.name, floori(milestone.progress)], 25, UI.TEAL))
		var milestone_bar = ProgressBar.new()
		milestone_bar.custom_minimum_size.y = 14
		milestone_bar.value = milestone.progress
		milestone_bar.show_percentage = false
		milestone_bar.add_theme_stylebox_override("background", meters.Happiness.get_theme_stylebox("background"))
		milestone_bar.add_theme_stylebox_override("fill", meters.Happiness.get_theme_stylebox("fill"))
		content.add_child(milestone_bar)
	content.add_child(UI.label(milestone.hint,23))
	content.add_child(dog_portrait(130))
	if Game.first_day.values().count(true)==3: content=memories
	content.add_child(UI.label("Your first island day", 26, UI.TEAL))
	content.add_child(UI.label("Three little moments, at your own pace.", 22))
	for goal in ["Care", "Nora", "Outing"]:
		var done: bool = Game.first_day.get(goal, false)
		var caption: String = {"Care": "Care for your dog at Home", "Nora": "Meet Nora at the Puppy Club", "Outing": "Finish a Walk or Fetch"}[goal]
		var destination: String = {"Care": "Home", "Nora": "Puppy Club", "Outing": "Island"}[goal]
		var button = UI.button(("✓  " if done else "○  ") + caption, request_page.bind(destination), Color("bdeab0") if done else Color("fff5e2"))
		button.icon = load("res://assets/manga/ui/" + {"Care": "care", "Nora": "club", "Outing": "map"}[goal] + ".svg")
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 32)
		content.add_child(button)
	if Game.first_day.values().count(true) == 3:
		content.add_child(UI.label("You're settling in! Keep making little memories together.", 22, UI.TEAL))
	content=goals
	if Game.is_puppy():
		content.add_child(UI.label("Care and time together help your puppy grow. Nora shares milestones on a new day.",21))
	content.add_child(UI.label("Health: " + PuppyHealth.status(Game), 25, UI.TEAL))
	if PuppyHealth.unwell(Game):
		content.add_child(UI.button("Visit Vet Clinic", request_page.bind("Vet Clinic"), Color("f9d8e2")))
	var next=IslandJourney.next(Game)
	if not next.is_empty():
		content.add_child(UI.label(next.get("thread","Today"),27,UI.TEAL))
		if next.has("why"): content.add_child(UI.hint_label(next.why,23))
		content.add_child(UI.button(next.title,daily_shortcut.bind(next),Color("c2ecf4")))
	if next.get("thread","")!="Harbor lights" and not Game.life.story.get("beacon_checked",false):
		var chapter=IslandStory.next_step(Game)
		content.add_child(UI.button("Harbor story · "+chapter.button,request_page.bind(chapter.place),Color("fff0cf")))
	if Game.life.moments.gathered:
		var hosted=IslandJourney.SEASONS.keys().filter(func(key): return Game.life.picture_pages.has(key)).size()
		content.add_child(UI.label("Seasons hosted · %d of 4" % hosted,23,UI.TEAL))
	content.add_child(UI.button("Island life: training, friends and keepsakes", show_page.bind("Life"), Color("c8eddd")))
	content=memories
	for key in IslandMemories.PAGE_TITLES:
		if not Game.life.picture_pages.has(key): continue
		var page_memory: Dictionary=Game.life.picture_pages[key]
		var title: String=IslandMemories.PAGE_TITLES[key]
		if key=="buddy" and page_memory.day.is_empty(): title="Best friends with "+page_memory.buddy
		var heading=page_memory.name+" · "+title
		if not page_memory.day.is_empty(): heading+=" · "+page_memory.day
		var strip=preload("res://scripts/memory_strip.gd").new()
		var fold=UI.button(heading,func(): strip.visible=not strip.visible,Color("fff0cf"))
		fold.custom_minimum_size.y=60
		fold.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		content.add_child(fold)
		content.add_child(strip)
		strip.illustrate(key,page_memory)
		strip.hide()
	var keepsakes = preload("res://scripts/room_keepsake.gd")
	keepsakes.add_album(content,keepsakes.collected(Game.life.memories))
	content.add_child(UI.label("Little memories", 26))
	for key in IslandMemories.ENTRIES:
		if not Game.life.memories.has(key) or str(key).begins_with("room_"): continue
		var memory: Dictionary=IslandMemories.ENTRIES[key]
		content.add_child(UI.label("♥ "+memory.title+" · "+Game.life.memories[key],22,UI.TEAL))
	if Game.life.welcome_day.started:
		var memory = UI.location_button("Our Welcome Day memory" if Game.life.welcome_day.celebrated else "Nora's Welcome Day invitation", preload("res://assets/manga/ui/heart.svg"), request_page.bind("Life:Welcome Day"), Color("f9d8e2"))
		memory.custom_minimum_size.y = 76
		content.add_child(memory)
	if Game.journal.is_empty():
		content.add_child(UI.label("Care for your dog at Home to save your first memory.", 22))
	for entry in Game.journal:
		if str(entry).begins_with("Memory: ") or "] Memory: " in str(entry): continue
		content.add_child(UI.label("• " + str(entry), 22))

func dog_portrait(height: float) -> TextureRect:
	var picture=TextureRect.new()
	var dressed=Game.items.get(Game.life.accessory,0)>0 and Goods.ITEMS.get(Game.life.accessory,{}).has("color")
	picture.texture=Art.dog_pose(Game.breed,false,dressed)
	picture.material=UI.art_cutout()
	if dressed:
		var ink=ShaderMaterial.new()
		ink.shader=preload("res://scripts/dog_style.gdshader")
		ink.set_shader_parameter("recolor",true)
		ink.set_shader_parameter("bandana",Goods.ITEMS[Game.life.accessory].color)
		picture.material=ink
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.custom_minimum_size.y=height
	return picture

func dogs_page() -> void:
	var col = page_panel(true)
	col.add_child(UI.label(Game.puppy_name, 30))
	col.add_child(dog_portrait(clampf(size.y*.23,150,320)))
	col.add_child(UI.label(Game.breed+" · "+Game.growth_stage(),24,UI.TEAL))
	col.add_child(UI.button("To-do Today",show_page.bind("Life:Daily"),Color("fff0bd")))
	col.add_child(UI.button("Growth Journal",show_page.bind("Journal"),Color("c8eddd")))
	col.add_child(UI.button("Personality, Wardrobe and Photos",show_page.bind("Life"),Color("f9d8e2")))

func show_intro() -> void:
	if is_instance_valid(intro_overlay):
		return
	intro_step = 0
	Game.set_process(false)
	hud.visible = false
	intro_overlay = Control.new()
	intro_overlay.name = "PuppyWelcome"
	intro_overlay.gui_input.connect(welcome_touch)
	intro_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(intro_overlay)
	var col = UI.conversation_body(intro_overlay,"Nora")
	var heading = col.get_parent().get_child(0)
	heading.get_child(0).custom_minimum_size=Vector2(88,88)
	heading.get_child(1).add_theme_font_override("font",UI.control_font())
	intro_progress = UI.label("", 21, UI.TEAL)
	intro_progress.autowrap_mode = TextServer.AUTOWRAP_OFF
	heading.add_child(intro_progress)
	intro_text = UI.hint_label("", 27)
	intro_text.custom_minimum_size.y = 100
	col.add_child(intro_text)
	intro_next = UI.button("Next", advance_intro, UI.PRIMARY)
	UI.pill(intro_next,UI.PRIMARY)
	intro_next.custom_minimum_size = Vector2(230, 88)
	col.add_child(intro_next)
	update_intro()

func welcome_touch(event: InputEvent) -> void:
	if intro_step!=1 or not is_instance_valid(habitat): return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		var sprite=habitat.puppy.sprite
		if sprite.get_rect().has_point(sprite.to_local(intro_overlay.get_global_transform()*event.position)):
			intro_overlay.accept_event()
			advance_intro()

func update_intro() -> void:
	intro_progress.text = "●".repeat(intro_step + 1) + "○".repeat(INTRO_PAGES.size() - intro_step - 1)
	intro_text.set_hint(Game.personalize(INTRO_PAGES[intro_step]))
	intro_next.text = ["Meet my puppy","Give a gentle pat","Next","Let's go home!"][intro_step]

func advance_intro() -> void:
	if not is_instance_valid(intro_overlay): return
	if intro_step==1 and is_instance_valid(habitat):
		# Show a real response while needs are paused. Replaying the guide earns no extra credit.
		habitat.puppy.react_to_care("Pet")
		Sound.play_effect("happy",-24)
	if intro_step < INTRO_PAGES.size() - 1:
		intro_step += 1
		update_intro()
		return
	if not Game.intro_seen:
		Game.remember("Gave Mochi a first gentle pat at home.")
	Game.intro_seen = true
	Game.save_game()
	intro_overlay.hide()
	intro_overlay.queue_free()
	intro_overlay = null
	hud.visible = true
	Game.set_process(true)
	show_page("Home")

func show_growth_moment() -> void:
	stage_overlay=preload("res://scripts/growth_celebration.gd").new()
	var previous_mode=process_mode
	var was_processing=Game.is_processing()
	stage_overlay.tree_exiting.connect(func():
		process_mode=previous_mode
		Game.set_process(was_processing)
	,CONNECT_ONE_SHOT)
	stage_overlay.finished.connect(close_growth_moment)
	Game.set_process(false)
	add_child(stage_overlay)
	process_mode=Node.PROCESS_MODE_DISABLED

func close_growth_moment() -> void:
	if not is_instance_valid(stage_overlay) or Game.pending_stage!=Game.growth_stage(): return
	Game.pending_stage = ""
	Game.save_game()
	remove_child(stage_overlay)
	stage_overlay.queue_free()
	stage_overlay = null

func location_page(location: String, defer_picnic: bool = false) -> void:
	set_scenery(location)
	if not defer_picnic and IslandSurprises.picnic_waiting(Game,location) and Game.can_explore() and not IslandSurprises.ready_at(Game,location):
		var picnic = preload("res://scripts/june_picnic.gd").new()
		picnic.host = self
		picnic.place = location
		world_host.add_child(picnic)
		return
	show_location_hub(location)

func show_location_hub(location: String) -> void:
	var hub = load("res://scripts/location_hub.gd").new()
	hub.host = self
	hub.location = location
	hub.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(hub)
	if location=="Puppy Club":
		habitat.background.z_index=-3
		var neighbors=load("res://scripts/club_neighbors.gd").new()
		neighbors.host = self
		neighbors.habitat = habitat
		neighbors.player = habitat.puppy
		world_host.add_child(neighbors)

func show_resident(_texture: Texture2D, character_name: String, _role: String, text: String, illustration: Texture2D = null, return_to: String = "", at_work: bool = false, picnic_invitation: bool = false) -> void:
	if has_open_overlay():
		return
	if is_instance_valid(notice_overlay):
		notice_overlay.visible = false
	IslandLife.talk(Game, character_name)
	var was_processing = Game.is_processing()
	if page in ["Life:Playdate","Life:Beach Activities"]: pause_outing_for_dialog()
	var greeting = world_host.get_node_or_null("LocationGreeting")
	var actor: Control
	var original_art: Texture2D
	var actor_processing := false
	var clinic_action = illustration and illustration.resource_path in [Art.CLINIC_CHECK_PATH,Art.CLINIC_GROOM_PATH] and is_instance_valid(habitat.clinic_station)
	if is_instance_valid(greeting):
		greeting.get_child(1).modulate.a=0.0
		if greeting.character_name==character_name:
			actor = habitat.clinic_station if character_name=="Leah" else greeting.get_child(0)
			var pup=habitat.puppy
			if not clinic_action and not pup.is_contact_pose() and pup.illustrated_pose.is_empty():
				pup.notice_point(habitat.world.to_local(actor.get_global_rect().get_center()))
				pup.welcome_listen=1.35
	if is_instance_valid(actor) and not clinic_action and (illustration or at_work):
		original_art=actor.texture
		actor_processing=actor.is_processing()
		actor.set_process(false)
		actor.texture=illustration if illustration else Art.work_frames(character_name)[1]
	if clinic_action:
		actor=habitat.clinic_station
		habitat.set_clinic_service(illustration.resource_path==Art.CLINIC_GROOM_PATH)
	Game.set_process(false)
	resident_overlay = Control.new()
	resident_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(resident_overlay)
	var dialogue=resident_overlay
	UI.reveal(dialogue)
	var hub=body.get_child(0) if body.get_child_count()>0 and body.get_child(0) is LocationHub else null
	# Switch only the controls. The resident, dog and scenery stay in place.
	if hub: hub.hide()
	release_resident=func():
		dialogue.hide()
		dialogue.queue_free()
		resident_overlay = null
		if is_instance_valid(hub): hub.show()
		if clinic_action and is_instance_valid(habitat) and is_instance_valid(habitat.clinic_station):
			habitat.end_clinic_service()
		elif original_art and is_instance_valid(actor):
			actor.texture=original_art
			actor.set_process(actor_processing)
		Game.set_process(was_processing)
		if page in ["Life:Playdate","Life:Beach Activities"]: resume_outing_after_dialog()
		release_resident=Callable()
	var close_button = UI.button("Back to "+return_to if not return_to.is_empty() else "Close", func():
		if resident_overlay!=dialogue or dialogue.is_queued_for_deletion(): return
		var sequence=dialogue.get_node_or_null("ClinicVisit")
		if is_instance_valid(sequence) and sequence.is_processing():
			sequence.reveal()
			return
		release_resident.call()
		if not return_to.is_empty():
			pending_location_refresh = ""
			show_page(return_to,picnic_invitation)
		elif not pending_location_refresh.is_empty():
			var location = pending_location_refresh
			pending_location_refresh = ""
			location_story_refresh(location)
		refresh_save_notice()
	, Color("e5efe7"))
	close_button.custom_minimum_size = Vector2(108, 64)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.add_theme_font_size_override("font_size",22)
	if return_to.is_empty():
		UI.toolbar_action(close_button)
		close_button.custom_minimum_size = Vector2(80,56)
	dialogue.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			dialogue.accept_event()
			if not event.pressed and not event.canceled: close_button.pressed.emit()
	)
	var content = UI.conversation_body(dialogue,character_name,close_button,actor)
	var speech=preload("res://scripts/speech_pages.gd").new()
	content.add_child(speech)
	if is_instance_valid(actor) and return_to.is_empty() and size.x>=350 and size.y>size.x:
		speech.use_heading(close_button,actor.has_meta("club_host"))
	speech.say(text)
	var readings: PanelContainer
	if illustration==Art.CLINIC_CHECK and not PuppyHealth.unwell(Game):
		readings=UI.checkup_card(dialogue,actor,Game.puppy_name,Game.needs)
	if picnic_invitation:
		var state: Dictionary = Game.life.surprises
		if state.picnic_shared:
			speech.say(text+" Milo still remembers our picnic at the "+state.picnic_place+"!")
		elif state.picnic_place != "":
			speech.say(text+" Milo and I will meet you at the "+state.picnic_place+".")
		else:
			speech.say(text+" Where shall we take Milo for a picnic?")
			var choices = HBoxContainer.new()
			content.add_child(choices)
			for place in IslandSurprises.PICNIC_PLACES:
				var choose = UI.button(place,func():
					if IslandSurprises.plan_picnic(Game,place):
						choices.hide()
						speech.say("It's a date! Look for our blanket at the "+place+".")
				,Color("c8eddd"))
				choose.custom_minimum_size.y = 56
				choices.add_child(choose)
	if clinic_action and not Game.reduce_motion:
		var visit=preload("res://scripts/clinic_visit.gd").new()
		visit.grooming=illustration.resource_path==Art.CLINIC_GROOM_PATH
		visit.station=habitat.clinic_station
		visit.patient=habitat.puppy
		visit.result=speech.words
		visit.readings=readings
		visit.pager=speech.paging
		visit.close_button=close_button
		resident_overlay.add_child(visit)

var shop_toy_seen_this_visit := false
var shop_shelf := "Food"

func goods_page(shop: bool, vet_supplies: bool = false) -> void:
	set_scenery("Vet Clinic" if vet_supplies else ("Shop" if shop else "Home"))
	var browser = load("res://scripts/goods_browser.gd").new()
	browser.name = "GoodsBrowser"
	browser.host = self
	browser.shopping = shop
	if shop and not vet_supplies: browser.category = shop_shelf
	browser.vet_supplies = vet_supplies
	browser.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(browser)

func pause_outing_for_dialog() -> void:
	if not outing_pause.is_empty():
		return
	var activity: Node
	var timer: Timer
	var tween: Tween
	if page in ["Fetch","Walk","Scent Trail"]:
		if body.get_child_count()==0: return
		activity = body.get_child(0)
		if page != "Scent Trail":
			if activity.complete: return
			if page=="Walk": timer = activity.timer
	elif page in ["Life:Playdate","Life:Welcome Day","Life:Beach Activities","Life:Training"]:
		activity = habitat
		habitat.cancel_picnic_drag()
		if habitat.playdate_tween and habitat.playdate_tween.is_running():
			tween = habitat.playdate_tween
			tween.pause()
	elif page.begins_with("Festival:"):
		activity=world_host.get_node_or_null("IslandFestivalView")
		if not is_instance_valid(activity): return
	elif page=="Surprise":
		activity=world_host.get_node_or_null("NeighborSurpriseView")
		if not is_instance_valid(activity): return
	elif page.begins_with("Moment:"):
		activity = world_host.get_node_or_null("IslandMomentView")
		if not is_instance_valid(activity) or activity.phase=="done": return
		activity.cancel_drag()
	else:
		return
	outing_pause = {"activity": weakref(activity), "puppy": weakref(habitat.puppy), "game_processing": Game.is_processing(), "activity_processing": activity.is_processing(), "puppy_processing": habitat.puppy.is_processing(), "timer":weakref(timer) if is_instance_valid(timer) else null, "timer_paused":timer.paused if is_instance_valid(timer) else false}
	outing_pause["tween"] = tween
	Game.set_process(false)
	activity.set_process(false)
	if is_instance_valid(timer): timer.paused = true
	activity.set_meta("dialog_paused", true)
	habitat.puppy.set_process(false)

func resume_outing_after_dialog() -> void:
	if outing_pause.is_empty():
		return
	var activity = outing_pause.activity.get_ref()
	var puppy = outing_pause.puppy.get_ref()
	var timer = outing_pause.timer.get_ref() if outing_pause.timer != null else null
	if is_instance_valid(activity):
		activity.remove_meta("dialog_paused")
		activity.set_process(outing_pause.activity_processing)
	if is_instance_valid(timer): timer.paused = outing_pause.timer_paused or Game.paused_at > 0
	var tween: Tween = outing_pause.tween
	if tween and tween.is_valid(): tween.play()
	if is_instance_valid(puppy):
		puppy.set_process(outing_pause.puppy_processing)
	Game.set_process(outing_pause.game_processing)
	outing_pause.clear()

func request_page(dest: String) -> void:
	if page in ["Fetch", "Walk"] and body.get_child_count() > 0 and not body.get_child(0).complete:
		if is_instance_valid(leave_overlay):
			return
		pause_outing_for_dialog()
		leave_overlay = Control.new()
		leave_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(leave_overlay)
		var shade = ColorRect.new()
		shade.color = Color(0.1, 0.18, 0.22, 0.55)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		leave_overlay.add_child(shade)
		var center = CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		leave_overlay.add_child(center)
		var panel = UI.card()
		panel.custom_minimum_size.x = 740
		center.add_child(panel)
		var content = UI.column(16)
		content.custom_minimum_size.x = 700
		panel.add_child(content)
		content.add_child(UI.label("Take a break from this outing?", 32, UI.TEAL))
		content.add_child(UI.label("Completed throws and discoveries are saved. The current step will restart when you return from the map.", 25))
		content.add_child(UI.button("Keep playing", close_leave_prompt, Color("bdeab0")))
		content.add_child(UI.button("Leave outing", func():
			close_leave_prompt()
			show_page(dest)
		, Color("ffe0b0")))
		return
	show_page(dest)

func close_leave_prompt() -> void:
	resume_outing_after_dialog()
	if is_instance_valid(leave_overlay):
		leave_overlay.hide()
		leave_overlay.queue_free()
	leave_overlay = null

func open_navigation() -> void:
	clear_meter_tip()
	if has_open_overlay():
		return
	pause_outing_for_dialog()
	navigation_overlay = Control.new()
	navigation_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(navigation_overlay)
	navigation_overlay.set_meta("screen_layout_manual",true)
	var outside=Button.new()
	for state in ["normal","hover","pressed","focus"]:
		outside.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	outside.flat=true
	outside.mouse_default_cursor_shape=Control.CURSOR_ARROW
	outside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outside.pressed.connect(close_navigation)
	navigation_overlay.add_child(outside)
	var center=CenterContainer.new()
	center.mouse_filter=Control.MOUSE_FILTER_IGNORE
	navigation_overlay.add_child(center)
	var panel=UI.card()
	var sheet=UI.style(BeachStyle.PAPER,40)
	sheet.set_border_width_all(0)
	sheet.content_margin_top=22
	sheet.content_margin_bottom=22
	panel.add_theme_stylebox_override("panel",sheet)
	center.add_child(panel)
	var content=UI.column(12)
	panel.add_child(content)
	var header_row=HBoxContainer.new()
	content.add_child(header_row)
	var title=UI.control_caption("Menu",36,BeachStyle.PAPER)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header_row.add_child(title)
	var camera=UI.button("Take photo",func():
		close_navigation()
		open_photo_mode()
	)
	camera.visible=page in ["Home"]+LOCATION_PAGES or page.begins_with("Moment:")
	camera.icon=preload("res://assets/manga/ui/camera.svg")
	camera.expand_icon=true
	camera.add_theme_constant_override("icon_max_width",36)
	camera.custom_minimum_size=Vector2(172,60)
	camera.add_theme_font_size_override("font_size",20)
	UI.toolbar_action(camera)
	header_row.add_child(camera)
	var close=UI.button("×",close_navigation,UI.PRIMARY)
	UI.pill(close,UI.PRIMARY)
	close.accessibility_name="Close menu"
	close.custom_minimum_size=Vector2(64,64)
	close.size_flags_horizontal=Control.SIZE_SHRINK_END
	header_row.add_child(close)
	var scroller=ScrollContainer.new()
	scroller.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroller.follow_focus=true
	content.add_child(scroller)
	var grid=GridContainer.new()
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("v_separation",10)
	scroller.add_child(grid)
	var preferences=UI.column(10)
	preferences.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	preferences.hide()
	scroller.add_child(preferences)
	UI.add_preferences(preferences)
	var title_button=UI.button("Title screen",func():
		close_navigation()
		request_page("Menu")
	,Color("fff0da"))
	title_button.custom_minimum_size.y=66
	preferences.add_child(title_button)
	var arrange=func():
		if not is_instance_valid(center) or not center.is_inside_tree() or not center.is_visible_in_tree(): return
		var safe=UI.safe_insets(20)
		var portrait=size.y>size.x
		var width=minf(760,size.x-safe.left-safe.right)
		var available=size.y-safe.top-safe.bottom
		title.visible=width>=460 or not camera.visible
		title.autowrap_mode=TextServer.AUTOWRAP_OFF
		title.add_theme_font_size_override("font_size",36 if width>=460 else 26)
		var tile_height=166 if portrait and width>=580 else 122
		grid.columns=3 if width>=480 else 2
		for tile in grid.get_children():
			tile.custom_minimum_size.y=tile_height
			tile.add_theme_font_size_override("font_size",24 if width>=580 else 20)
			tile.add_theme_constant_override("icon_max_width",tile_height-54)
		var rows=ceili(float(grid.get_child_count())/grid.columns)
		scroller.custom_minimum_size.y=minf(available-130,preferences.get_combined_minimum_size().y if preferences.visible else rows*(tile_height+10))
		panel.custom_minimum_size.x=width
		center.size=Vector2(width,0)
		center.reset_size()
		center.position=Vector2((size.x-width)*.5,size.y-safe.bottom-center.size.y if portrait else safe.top+(available-center.size.y)*.5)
		# Extend the paper, keeping all touch targets within the device insets.
		var phone=portrait and size.x<=860
		sheet.expand_margin_left=center.position.x if phone else 0
		sheet.expand_margin_right=center.position.x if phone else 0
		sheet.expand_margin_bottom=safe.bottom+44 if phone else 0
		# Frame the whole Home illustration together, without moving the puppy
		# relative to its bowl or changing the simulation's coordinates.
		if page=="Home":
			travel.visible=not phone
			var lift=clampf(size.y*.82-center.position.y,0,size.y*.36) if phone else 0.0
			world_host.position.y=-lift
	var settings=func(active: bool):
		title.text="Settings" if active else "Menu"
		grid.visible=not active
		preferences.visible=active
		camera.visible=not active and (page in ["Home"]+LOCATION_PAGES or page.begins_with("Moment:"))
		scroller.scroll_vertical=0
		arrange.call_deferred()
	var back=UI.button("‹ Menu",settings.bind(false))
	back.custom_minimum_size.y=62
	preferences.add_child(back)
	for entry in [["My Puppy","My Dogs"],["Island Map","Island"],["Bag","Bag"],["Memories","Journal"],["Events","Life:Events"],["Settings","Settings"]]:
		var dest=entry[1]
		var tile=UI.button(entry[0],func():
			if dest=="Settings":
				settings.call(true)
				return
			close_navigation()
			if dest==page: return
			var leaving_festival=page.begins_with("Festival:")
			request_page(dest)
			# Preserve the host restored by show_page when returning from a festival.
			if dest=="Life:Events" and page==dest and not leaving_festival: event_origin="Home"
		)
		tile.icon=UI.island_icon(entry[0])
		tile.expand_icon=true
		tile.clip_text=true
		tile.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		tile.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		tile.alignment=HORIZONTAL_ALIGNMENT_CENTER
		tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		UI.toolbar_action(tile)
		grid.add_child(tile)
		if entry[0]=="Events" and Game.life.festivals[IslandFestivals.featured()].claimed<IslandLife.today(): UI.event_dot(tile)
	navigation_overlay.resized.connect(arrange)
	arrange.call()
	arrange.call_deferred()

func close_navigation() -> void:
	if is_instance_valid(navigation_overlay) and navigation_overlay.find_children("*","HSlider",true,false).any(func(slider):return slider.is_visible_in_tree()):
		Game.save_game()
	resume_outing_after_dialog()
	if is_instance_valid(navigation_overlay):
		world_host.position.y=0
		travel.visible=page=="Home"
		navigation_overlay.hide()
		navigation_overlay.queue_free()
	navigation_overlay = null

func life_page(section: String) -> void:
	if section == "Welcome Day":
		set_scenery("Puppy Club")
		habitat.background.texture = load("res://assets/manga/backgrounds/club_picnic_anime.png")
		var welcome = load("res://scripts/welcome_day_view.gd").new()
		welcome.host = self
		world_host.add_child(welcome)
		return
	var scenery = {"Club Plans":"Puppy Club", "Beach Activities":"Beach", "Lantern":"Harbor", "Deliveries":"Harbor", "Health Record":"Vet Clinic", "Playdate":"Puppy Club", "Training":"Park", "Events":"Puppy Club", "Friends":"Puppy Club", "Dog Friends":"Puppy Club", "Stories":"Puppy Club"}.get(section,"Home")
	set_scenery(scenery)
	var browser = load("res://scripts/life_browser.gd").new()
	browser.host = self
	browser.mode = section if section in browser.MODES or section in ["Club Plans", "Playdate", "Health Record", "Lantern", "Deliveries", "Beach Activities", "Daily", "Dog Friends", "Stories"] else "Dog"
	browser.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if section == "Beach Activities":
		browser.beach_mode = pending_beach_mode
		pending_beach_mode = ""
		habitat.present_location_dog()
	body.add_child(browser)

func start_welcome_lesson() -> void:
	request_page("Moment:Recall")

func home_action(kind: String) -> void:
	if kind == "Play" and Game.can_explore() and Game.cooldowns.get("Play",0)<=0:
		request_page("Moment:Home")
	else:
		Game.action(kind)

func open_photo_mode() -> void:
	if has_open_overlay():
		return
	if not page.begins_with("Moment:") and page not in ["Home", "Life", "Life:Dog", "Life:Photos"] + LOCATION_PAGES:
		show_page("Home")
	var moment = world_host.get_node_or_null("IslandMomentView")
	if not is_instance_valid(moment): moment = world_host.get_node_or_null("JunePicnic")
	photo_moment = weakref(moment) if is_instance_valid(moment) else null
	if is_instance_valid(moment): moment.set_photo_mode(true)
	photo_reward = weakref(reward_notice) if is_instance_valid(reward_notice) else null
	photo_reward_was_visible = reward_notice.visible if is_instance_valid(reward_notice) else false
	if is_instance_valid(reward_notice):
		reward_notice.visible = false
	var greeting = world_host.get_node_or_null("LocationGreeting")
	photo_greeting = weakref(greeting) if is_instance_valid(greeting) else null
	photo_greeting_was_visible = greeting.visible if is_instance_valid(greeting) else false
	if is_instance_valid(greeting):
		greeting.visible = false
	photo_was_processing = Game.is_processing()
	if is_instance_valid(arrival_overlay):
		arrival_overlay.queue_free()
	Game.set_process(false)
	hud.visible = false
	if page == "Lighthouse Room":
		photo_stamp = Control.new()
		photo_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		photo_stamp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(photo_stamp)
		var border = Panel.new()
		var frame = UI.style(Color.TRANSPARENT,12)
		frame.border_color = Color("fff6e5")
		frame.set_border_width_all(5)
		border.add_theme_stylebox_override("panel",frame)
		border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		border.offset_left = 20
		border.offset_right = -20
		border.offset_top = 20
		border.offset_bottom = -20
		border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		photo_stamp.add_child(border)
		var caption = UI.label(Game.puppy_name+" · Our lighthouse visit",22,Color("fff6e5"))
		caption.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		caption.offset_top = 34
		caption.offset_bottom = 70
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_color_override("font_shadow_color",UI.INK)
		caption.add_theme_constant_override("shadow_offset_x",1)
		caption.add_theme_constant_override("shadow_offset_y",1)
		photo_stamp.add_child(caption)
	photo_overlay = Control.new()
	photo_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	photo_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(photo_overlay)
	var row = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	var safe = UI.safe_insets()
	row.offset_left = safe.left
	row.offset_right = -safe.right
	row.offset_top = -110 - safe.bottom
	row.offset_bottom = -safe.bottom
	photo_overlay.add_child(row)
	var arrange_photo=func():
		var edges=UI.safe_insets()
		row.offset_left=edges.left
		row.offset_right=-edges.right
		row.offset_top=-110-edges.bottom
		row.offset_bottom=-edges.bottom
	photo_overlay.resized.connect(arrange_photo)
	row.add_child(UI.icon_button("Back", UI.place_icon("Home"), close_photo_mode, Color("ffdfb5")))
	row.add_child(UI.icon_button("Capture", preload("res://assets/manga/ui/camera.svg"), capture_photo, Color("f9d8e2")))
	row.add_child(UI.icon_button("Album", preload("res://assets/manga/ui/menu_journal.svg"), func():
		if photo_busy:
			return
		close_photo_mode()
		if page != "Life:Photos": show_page("Life:Photos")
	))

func close_photo_mode() -> void:
	if photo_busy:
		return
	if is_instance_valid(photo_stamp):
		photo_stamp.queue_free()
	photo_stamp = null
	if is_instance_valid(photo_overlay):
		photo_overlay.hide()
		photo_overlay.queue_free()
	photo_overlay = null
	if photo_greeting != null and is_instance_valid(photo_greeting.get_ref()):
		photo_greeting.get_ref().visible = photo_greeting_was_visible
	photo_greeting = null
	if photo_moment != null and is_instance_valid(photo_moment.get_ref()):
		photo_moment.get_ref().set_photo_mode(false)
	photo_moment = null
	if photo_reward != null and is_instance_valid(photo_reward.get_ref()):
		photo_reward.get_ref().visible = photo_reward_was_visible
	photo_reward = null
	hud.visible = true
	Game.set_process(photo_was_processing)
	if page == "Life:Photos" and body.get_child_count() > 0:
		body.get_child(0).render()

func capture_photo() -> void:
	if photo_busy:
		return
	if Game.life.photos.size() >= 20:
		show_feedback("Your album has 20 memories. All your photos are kept safely on this device.")
		return
	photo_busy = true
	photo_overlay.visible = false
	if is_instance_valid(notice_overlay):
		notice_overlay.visible = false
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	var texture = get_viewport().get_texture()
	var image = texture.get_image() if texture and texture.get_rid().is_valid() else null
	var directory = ProjectSettings.globalize_path("user://photos")
	var result = DirAccess.make_dir_recursive_absolute(directory) if image and not image.is_empty() else ERR_CANT_ACQUIRE_RESOURCE
	var filename = "puppy_photo_soft1_" + str(int(Time.get_unix_time_from_system())) + "_" + str(Time.get_ticks_usec()) + ".png"
	if result == OK:
		result = image.save_png("user://photos/" + filename)
	if result == OK:
		Game.life.photos.push_front(filename)
		if not Game.save_game():
			photo_overlay.visible = true
			photo_busy = false
			show_feedback("Photo saved on this device. " + Game.save_error)
			return
	photo_overlay.visible = true
	photo_busy = false
	show_feedback("Photo saved to your island album." if result == OK else "Photo could not be saved. Please try again.")

var meter_tip: PanelContainer

func clear_meter_tip() -> void:
	if is_instance_valid(meter_tip):
		meter_tip.hide()
		meter_tip.queue_free()
		meter_tip=null

func show_need_tip(key: String) -> void:
	if has_open_overlay(): return
	if page=="Home" and size.y>size.x:
		clear_meter_tip()
		var tip=UI.card()
		meter_tip=tip
		tip.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var line=HBoxContainer.new()
		line.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tip.add_child(line)
		var image=TextureRect.new()
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.custom_minimum_size=Vector2(48,44)
		image.texture=UI.island_icon({"Hunger":"Feed","Happiness":"Play","Cleanliness":"Care","Energy":"Rest"}[key])
		image.mouse_filter=Control.MOUSE_FILTER_IGNORE
		line.add_child(image)
		var value=UI.control_caption("%s  %d/100" % [Game.need_label(key),int(Game.needs[key])],26,BeachStyle.PAPER)
		value.mouse_filter=Control.MOUSE_FILTER_IGNORE
		value.autowrap_mode=TextServer.AUTOWRAP_OFF
		tip.name="CareReading"
		tip.set_meta("stat",key)
		line.add_child(value)
		tip.set_meta("score_label",value)
		add_child(tip)
		tip.reset_size()
		var x=meters[key].get_global_rect().get_center().x-tip.size.x*.5
		tip.position=Vector2(clampf(x,20,size.x-tip.size.x-20),needs_card.global_position.y-tip.size.y-8)
		get_tree().create_timer(2).timeout.connect(tip.queue_free)
		return
	pause_outing_for_dialog()
	var tips = {"Hunger": "Feed a fresh meal at Home. Treats add a little extra.", "Happiness": "Play, pet your puppy, or enjoy a Walk or Fetch together.", "Energy": "Choose Rest for a cozy nap. Wake when you're ready.", "Cleanliness": "Choose Brush at Home, or use shampoo from your Bag."}
	tip_overlay = Control.new()
	tip_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(tip_overlay)
	var shade = ColorRect.new()
	shade.color = Color(0.1, 0.18, 0.22, 0.18)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tip_overlay.add_child(shade)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tip_overlay.add_child(center)
	var panel = UI.card()
	panel.custom_minimum_size.x = 620
	center.add_child(panel)
	var content = UI.column(16)
	content.custom_minimum_size.x = 580
	panel.add_child(content)
	content.add_child(UI.label(Game.need_label(key), 32, UI.TEAL))
	content.add_child(UI.hint_label(tips[key], 27))
	content.add_child(UI.label("Fuller bars mean your puppy feels better.", 23))
	content.add_child(UI.button("Got it", func():
		tip_overlay.hide()
		tip_overlay.queue_free()
		tip_overlay = null
		resume_outing_after_dialog()
	, Color("bdeab0")))

func show_arrival(place: String) -> void:
	if is_instance_valid(arrival_overlay):
		arrival_overlay.queue_free()
	arrival_overlay=null
	if Game.reduce_motion: return
	var overlay = Control.new()
	arrival_overlay = overlay
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var wash = ColorRect.new()
	wash.color = Color(1.0,0.965,0.90,0.16)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(wash)
	overlay.set_meta("destination",place)
	var transition = overlay.create_tween()
	transition.tween_property(wash, "modulate:a", 0.0, 0.22)
	transition.tween_callback(overlay.queue_free)

func location_story_refresh(location: String) -> void:
	if world_host.has_node("JunePicnic"): return
	if page not in [location,"Plans:"+location] or not is_instance_valid(habitat):
		return
	if is_instance_valid(resident_overlay):
		pending_location_refresh = location
		return
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var hub = load("res://scripts/location_hub.gd").new()
	hub.host = self
	hub.location = location
	hub.plans_mode=page.begins_with("Plans:")
	hub.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(hub)

func open_beach_activity(kind: String) -> void:
	pending_beach_mode = kind
	request_page("Life:Beach Activities")

func browse_shop(category: String = "Food") -> void:
	shop_shelf = category
	show_page("Shop Goods")

func visit_for_favor(place: String) -> void:
	favor_return_place = place
	show_page(place)

func daily_shortcut(idea: Dictionary) -> void:
	if idea.place=="Return item":
		return_neighbor_item()
		return
	if idea.place in ["Fetch","Walk"]:
		start_activity(idea.place,"Home")
		return
	request_page(idea.place)
	if idea.get("focus", "") in action_buttons:
		var target: Button = action_buttons[idea.focus]
		target.grab_focus()
		var pulse = target.create_tween()
		pulse.tween_property(target,"modulate",Color("fff0b0"),0.25)
		pulse.tween_property(target,"modulate",Color.WHITE,0.4)

func show_coin_reward(amount: int) -> void:
	if page.begins_with("Festival:"): return
	if page in ["Fetch","Walk","Scent Trail","Life:Playdate","Life:Beach Activities","Life:Daily"]:
		return
	reward_total = reward_total + amount if is_instance_valid(reward_notice) else amount
	if is_instance_valid(reward_notice):
		reward_notice.queue_free()
	reward_version += 1
	var version = reward_version
	var card = UI.card()
	reward_notice = card
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	var safe = UI.safe_insets()
	card.offset_left = -safe.right - 190
	card.offset_right = -safe.right
	card.offset_top = travel.get_global_rect().end.y+14 if page=="Home" and size.y>size.x else safe.top+110
	card.offset_bottom = card.offset_top+52
	add_child(card)
	card.add_child(UI.label("+%d coins" % reward_total,26,Color("28784f")))
	var tween = card.create_tween()
	tween.tween_interval(2.0)
	tween.tween_property(card,"modulate:a",0.0,0.4)
	tween.tween_callback(func():
		if reward_version == version:
			reward_notice = null
		card.queue_free()
	)

func enter_lighthouse() -> void:
	if not IslandAdventure.visit_tower(Game):
		show_resident(Art.REN,"Ren","Lighthouse keeper","Help finish the restoration at my cottage first. Then I'll open the observation room for you both.")
		return
	show_page("Lighthouse Room")

func start_scent_trail() -> void:
	if not Game.can_explore():
		show_feedback("A little rest or recovery first. Scent trails need 15 Energy.")
		return
	show_page("Scent Trail")
