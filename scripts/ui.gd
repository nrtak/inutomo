class_name UI
extends RefCounted

const INK = Color("603e29")
const TEAL = Color("429f98")
const PINK = Color("ef8b9b")
const CARE_ICONS = {"Hunger":"feed","Happiness":"heart","Energy":"rest","Cleanliness":"care"}
const PLACE_COLORS = {"Harbor": Color("c2ecf4"), "Keeper’s Cottage": Color("ffdfb5"),"Home": Color("ffdfb5"), "Puppy Club": Color("f9d8e2"), "Park": Color("c8eddd"), "Shop": Color("ffdfb5"), "Vet Clinic": Color("c2ecf4"), "Beach": Color("c2ecf4"), "Lighthouse": Color("e1d9f6")}

static func place_icon(place: String) -> Texture2D:
	var file: String = {"Harbor": "harbor", "Keeper’s Cottage": "cottage","Home": "home", "Puppy Club": "club", "Park": "leaf", "Shop": "menu_bag", "Vet Clinic": "clinic", "Beach": "shell", "Lighthouse": "lighthouse"}.get(place, "island")
	return load("res://assets/manga/ui/" + file + ".svg")

static func care_icon(need: String) -> Texture2D:
	return load("res://assets/manga/ui/"+CARE_ICONS[need]+".svg")

static var cutout_material: ShaderMaterial
static func art_cutout() -> ShaderMaterial:
	if cutout_material == null:
		cutout_material = ShaderMaterial.new()
		cutout_material.shader = preload("res://scripts/sleep_cutout.gdshader")
	return cutout_material

static func resident_icon(texture: Texture2D) -> Texture2D:
	var frame = Art.resident_frames(texture)[0] as AtlasTexture
	var icon = AtlasTexture.new()
	icon.atlas = frame.atlas
	var region = frame.region
	region.size.y *= 0.52
	icon.region = region
	icon.filter_clip = true
	return icon

static func event_portrait(texture: Texture2D) -> Texture2D:
	var icon = resident_icon(texture) as AtlasTexture
	var region = icon.region
	var width = region.size.x * .72
	region.position.x += (region.size.x-width)*.5
	region.size = Vector2(width,region.size.y*.82)
	icon.region = region
	return icon

static func style(color: Color, radius: int = 24) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = INK
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 14
	s.content_margin_bottom = 14
	return s

static func label(text: String, font_size: int = 24, color: Color = INK) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func button(text: String, action: Callable, color: Color = TEAL) -> Button:
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 84)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", style(color, 20))
	b.add_theme_stylebox_override("hover", style(color.lightened(0.12), 20))
	b.add_theme_stylebox_override("pressed", style(color.darkened(0.12), 20))
	b.add_theme_stylebox_override("disabled", style(Color("b6c9cb"), 20))
	var focus_style = style(Color.TRANSPARENT,20)
	focus_style.border_color = TEAL
	focus_style.set_border_width_all(4)
	b.add_theme_stylebox_override("focus",focus_style)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_disabled_color", Color("746455"))
	b.pressed.connect(action)
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.button_down.connect(func(): press_feedback(b,0.97))
	b.button_up.connect(func(): press_feedback(b,1.0))
	b.mouse_exited.connect(func(): press_feedback(b,1.0))
	b.visibility_changed.connect(func():
		if not b.is_visible_in_tree(): reset_press(b)
	)
	return b

static func hint_label(text: String, font_size: int = 24, color: Color = INK) -> CommandHint:
	var hint = CommandHint.new()
	hint.bbcode_enabled = true
	hint.fit_content = true
	hint.scroll_active = false
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("normal_font_size", font_size)
	hint.add_theme_font_size_override("bold_font_size", font_size)
	hint.add_theme_color_override("default_color", color)
	hint.set_hint(text)
	return hint

static func card() -> PanelContainer:
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(Color("fff6e5")))
	return p

static func speech_style(color: Color, radius: int) -> StyleBoxFlat:
	var paper=style(color,radius)
	paper.set_border_width_all(3)
	paper.content_margin_left=32
	paper.content_margin_right=32
	paper.content_margin_top=22
	paper.content_margin_bottom=22
	return paper

static func column(gap: int = 12) -> VBoxContainer:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v

# Torso portraits at the screen edge, with a speech bubble above and beside them.
static func conversation_body(parent: Control, texture: Texture2D, character_name: String, close_button: Button = null, room: String = "", illustration: Texture2D = null, at_work: bool = false) -> VBoxContainer:
	var safe = safe_insets(24)
	var interior: TextureRect
	if room in Art.ROOM_PORTRAITS and illustration == null and (not at_work or character_name=="June"):
		interior = TextureRect.new()
		interior.name = "ConversationInterior"
		interior.mouse_filter = Control.MOUSE_FILTER_IGNORE
		interior.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		interior.texture = Art.background(room,true)
		parent.add_child(interior)
		preload("res://scripts/room_keepsake.gd").mount(interior,room,false)
		parent.get_node("/root/Daylight").apply_to(interior, room+" Portrait")
	var stage = Control.new()
	stage.name = "ConversationCharacter"
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.offset_left = safe.left
	stage.offset_right = -safe.right
	stage.offset_top = safe.top
	stage.offset_bottom = 0
	stage.clip_contents = true
	parent.add_child(stage)
	var portrait = ResidentPortrait.new()
	var illustration_path = illustration.resource_path if illustration else ""
	var grooming = illustration_path == Art.CLINIC_GROOM_PATH
	var clinic_visit = grooming or illustration_path == Art.CLINIC_CHECK_PATH
	if at_work:
		portrait.configure_work(character_name,false)
	elif illustration:
		portrait.texture = Art.clinic_texture(grooming) if clinic_visit else illustration
	else:
		portrait.configure(texture)
	var cutout = portrait.texture
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_SCALE
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(portrait)
	var patient
	if clinic_visit:
		patient=load("res://scripts/puppy.gd").new()
		patient.name="ClinicPatient"
		stage.add_child(patient)
		patient.set_process(false)
		patient.set_pose(false)
		patient.sprite.flip_h=true
		layer_clinic_tool(portrait,grooming and not parent.get_node("/root/Game").reduce_motion)
	var panel = card()
	panel.name = "ConversationText"
	var bubble_style = speech_style(Color("fffdf6"), 38)
	panel.add_theme_stylebox_override("panel", bubble_style)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var tail = Polygon2D.new()
	tail.name = "SpeechTail"
	tail.polygon = PackedVector2Array([Vector2(0, -3), Vector2(-24, 26), Vector2(44, -3)])
	tail.color = bubble_style.bg_color
	var outline = Line2D.new()
	outline.points = tail.polygon
	outline.width = bubble_style.border_width_bottom
	outline.default_color = bubble_style.border_color
	outline.antialiased = true
	tail.add_child(outline)
	panel.add_child(tail)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_right = -safe.right - 56
	panel.offset_top = safe.top + 20
	parent.add_child(panel)
	var content = column(8)
	panel.add_child(content)
	var speaker = label(character_name, 29, Color("306863"))
	if close_button:
		var heading = HBoxContainer.new()
		speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading.add_child(speaker)
		heading.add_child(close_button)
		content.add_child(heading)
	else:
		content.add_child(speaker)
	var arrange = func():
		var edges=safe_insets(24)
		for key in safe: safe[key]=edges[key]
		stage.offset_left=safe.left
		stage.offset_right=-safe.right
		stage.offset_top=safe.top
		var image_size = Vector2(cutout.get_size())
		var baseline = stage.size.y - (safe.bottom + 16 if illustration else 0)
		if interior:
			interior.visible = stage.size.y>stage.size.x
			if interior.visible:
				var source = interior.texture.get_size()
				var zoom = maxf(parent.size.x/source.x,parent.size.y/source.y)
				interior.size = source*zoom
				interior.position = (parent.size-interior.size)*.5
		if stage.size.y>stage.size.x:
			var width=minf(stage.size.x,690)
			panel.offset_right=-safe.right-(stage.size.x-width)*.5
			panel.offset_left=panel.offset_right-width
			var height=panel.get_combined_minimum_size().y
			var factor=minf(stage.size.x/image_size.x,maxf(1,baseline-height-24)/image_size.y)
			if patient:
				var available = maxf(1,baseline-height-52)
				portrait.size=image_size*minf(stage.size.x/image_size.x,available/image_size.y)
				portrait.position=Vector2((stage.size.x-portrait.size.x)*.5,baseline-portrait.size.y)
				patient.place_on_exam_table(portrait.get_rect(),false)
				panel.offset_bottom=stage.position.y+portrait.position.y-16
				panel.offset_top=panel.offset_bottom-height
				tail.position=Vector2(width*.34,panel.size.y)
				return
			portrait.size=image_size*factor
			portrait.position=Vector2((stage.size.x-portrait.size.x)*0.5,baseline-portrait.size.y)
			panel.offset_bottom=stage.position.y+portrait.position.y-12
			panel.offset_top=panel.offset_bottom-height
			tail.position=Vector2(width*.52,panel.size.y)
			return
		var factor = minf(stage.size.x * 0.50 / image_size.x, maxf(1,stage.size.y - 84) / image_size.y)
		portrait.size = image_size * factor
		portrait.position = Vector2((stage.size.x * 0.50 - portrait.size.x) * 0.5, baseline - portrait.size.y)
		if patient:
			patient.place_on_exam_table(portrait.get_rect(),false)
		var bubble_width = minf(500, stage.size.x * 0.47)
		panel.offset_top = safe.top + 20
		panel.offset_right = -safe.right - 56
		panel.offset_left = -safe.right - bubble_width - 56
		panel.offset_bottom = safe.top + 20 + panel.get_combined_minimum_size().y
		tail.position = Vector2(40, panel.size.y)
	stage.resized.connect(arrange)
	panel.minimum_size_changed.connect(arrange)
	panel.resized.connect(arrange)
	content.resized.connect(arrange)
	return content

static func layer_clinic_tool(station: TextureRect, animate_brush: bool) -> void:
	var sleeve=ShaderMaterial.new()
	sleeve.shader=preload("res://scripts/clinic_sleeve.gdshader")
	sleeve.set_shader_parameter("reach",0.0)
	station.material=sleeve
	# The tool crosses the fur while the tabletop stays behind the paws.
	var hand=TextureRect.new()
	hand.texture=station.texture
	hand.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	hand.stretch_mode=TextureRect.STRETCH_SCALE
	hand.mouse_filter=Control.MOUSE_FILTER_IGNORE
	station.add_child(hand)
	hand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.z_index=1
	hand.add_to_group("island_lighting")
	var front=sleeve.duplicate()
	front.set_shader_parameter("hand_only",true)
	hand.material=front
	if animate_brush:
		var stroke=station.create_tween().set_loops(3)
		stroke.set_trans(Tween.TRANS_SINE)
		for amount in [.009,0.0]:
			stroke.tween_property(sleeve,"shader_parameter/reach",amount,.52)
			stroke.parallel().tween_property(front,"shader_parameter/reach",amount,.52)

static func icon_button(text: String, texture: Texture2D, action: Callable, color: Color = TEAL) -> Button:
	var tile = button(text, action, color)
	tile.clip_text = true
	tile.custom_minimum_size = Vector2(100, 110)
	tile.tooltip_text = text
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		tile.add_theme_color_override(state, Color.TRANSPARENT)
	var picture = TextureRect.new()
	picture.texture = texture
	if picture.texture is AtlasTexture:
		picture.material = art_cutout()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.offset_left = 16
	picture.offset_right = -16
	picture.offset_top = 9
	picture.offset_bottom = -36
	tile.add_child(picture)
	var caption = label(text, 22)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -36
	caption.offset_bottom = -7
	tile.add_child(caption)
	tile.set_meta("caption", caption)
	tile.set_meta("picture", picture)
	var wait_bar = ProgressBar.new()
	wait_bar.show_percentage = false
	wait_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wait_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	wait_bar.offset_left = 18
	wait_bar.offset_right = -18
	wait_bar.offset_top = -7
	wait_bar.offset_bottom = -2
	var track = style(Color("dfcfb8"), 3)
	var fill = style(TEAL, 3)
	for box in [track, fill]:
		box.set_border_width_all(0)
		box.content_margin_left = 0
		box.content_margin_right = 0
		box.content_margin_top = 0
		box.content_margin_bottom = 0
	wait_bar.add_theme_stylebox_override("background", track)
	wait_bar.add_theme_stylebox_override("fill", fill)
	wait_bar.visible = false
	tile.add_child(wait_bar)
	tile.set_meta("wait_bar", wait_bar)
	return tile

static func button_wait(tile: Button, remaining: float, duration: float) -> void:
	if tile.has_meta("wait_bar"):
		var bar: ProgressBar = tile.get_meta("wait_bar")
		bar.visible = remaining > 0
		bar.value = (1.0 - remaining / duration) * 100.0
		bar.tooltip_text = "Ready when the bar fills"

static func button_caption(tile: Button, text: String) -> void:
	tile.text = text
	if tile.has_meta("caption"):
		tile.get_meta("caption").text = text
		tile.get_meta("picture").modulate.a = 0.45 if tile.disabled else 1.0

static var safe_override: Dictionary = {}
static func safe_insets(minimum: int = 20) -> Dictionary:
	var edges = {"left": minimum, "right": minimum, "top": minimum, "bottom": minimum}
	if not safe_override.is_empty():
		for edge in edges:
			edges[edge] = maxi(minimum, int(safe_override.get(edge, minimum)))
	elif OS.has_feature("ios"):
		var safe = DisplayServer.get_display_safe_area()
		var window = DisplayServer.window_get_size()
		var tree = Engine.get_main_loop() as SceneTree
		if tree != null and window.x > 0 and window.y > 0:
			var ratio = tree.root.get_visible_rect().size / Vector2(window)
			edges.left = maxi(minimum, int(safe.position.x * ratio.x) + 12)
			edges.right = maxi(minimum, int((window.x - safe.end.x) * ratio.x) + 12)
			edges.top = maxi(minimum, int(safe.position.y * ratio.y) + 8)
			edges.bottom = maxi(minimum, int((window.y - safe.end.y) * ratio.y) + 8)
	return edges

static func picture_button(text: String, texture: Texture2D, action: Callable, cover: bool = false) -> Button:
	var tile = button(text, action, Color("fff0d2"))
	tile.custom_minimum_size = Vector2(280, 200)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		tile.add_theme_color_override(state, Color.TRANSPARENT)
	var picture = TextureRect.new()
	picture.texture = texture
	if picture.texture is AtlasTexture:
		picture.material = art_cutout()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.offset_left = 10
	picture.offset_right = -10
	picture.offset_top = 10
	picture.offset_bottom = -52
	tile.add_child(picture)
	var caption = label(text, 26)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.anchor_top = 1
	caption.anchor_right = 1
	caption.anchor_bottom = 1
	caption.offset_top = -48
	caption.offset_bottom = -7
	tile.add_child(caption)
	tile.set_meta("picture",picture)
	tile.set_meta("caption",caption)
	return tile

static func location_button(text: String, texture: Texture2D, action: Callable, color: Color) -> Button:
	var tile = button(text, action, color)
	tile.clip_text = true
	tile.custom_minimum_size = Vector2(380, 112)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		tile.add_theme_color_override(state,Color.TRANSPARENT)
	var picture = TextureRect.new()
	picture.texture = texture
	if picture.texture is AtlasTexture:
		picture.material = art_cutout()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	picture.offset_left = 14
	picture.offset_right = 118
	picture.offset_top = 8
	picture.offset_bottom = -8
	tile.add_child(picture)
	var caption = label(text,25)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.offset_left = 138
	caption.offset_right = -32
	tile.add_child(caption)
	var arrow = label("›",34,TEAL)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	arrow.offset_left = -25
	arrow.offset_right = -8
	tile.add_child(arrow)
	tile.set_meta("caption",caption)
	tile.set_meta("picture",picture)
	return tile

static func press_feedback(button: Button, amount: float) -> void:
	var previous = button.get_meta("press_tween") as Tween if button.has_meta("press_tween") else null
	if previous != null and previous.is_valid():
		previous.kill()
	var game=Engine.get_main_loop().root.get_node_or_null("Game")
	if button.disabled or (game!=null and game.reduce_motion):
		button.scale=Vector2.ONE
		return
	var tween = button.create_tween()
	button.set_meta("press_tween",tween)
	tween.tween_property(button,"scale",Vector2.ONE*amount,0.09).set_trans(Tween.TRANS_SINE)

static func reset_press(button: Button) -> void:
	var previous=button.get_meta("press_tween") as Tween if button.has_meta("press_tween") else null
	if previous!=null and previous.is_valid(): previous.kill()
	button.scale=Vector2.ONE

static func location_portrait_rect(view: Vector2, image: Vector2, safe: Dictionary) -> Rect2:
	return BeachStyle.portrait_rect(view,image,safe)

static func motion_toggle() -> CheckButton:
	var game = Engine.get_main_loop().root.get_node("Game")
	var toggle = CheckButton.new()
	toggle.text = "Reduce Motion"
	toggle.tooltip_text = "Still scenery and residents. Your dog can still walk and play."
	toggle.custom_minimum_size.y = 48
	toggle.add_theme_font_size_override("font_size",24)
	toggle.add_theme_color_override("font_color",INK)
	toggle.button_pressed = game.reduce_motion
	toggle.toggled.connect(game.set_reduce_motion)
	return toggle

static func reminder_control() -> Control:
	var reminders = Engine.get_main_loop().root.get_node("Reminders")
	var game = Engine.get_main_loop().root.get_node("Game")
	var content = column(4)
	content.name = "VisitReminder"
	content.visible = reminders.available()
	var toggle = CheckButton.new()
	toggle.name = "VisitReminderToggle"
	toggle.text = "Visit reminder"
	toggle.custom_minimum_size.y = 48
	toggle.add_theme_font_size_override("font_size",24)
	toggle.add_theme_color_override("font_color",INK)
	content.add_child(toggle)
	var detail = label("One friendly reminder after 24 hours away.",20)
	content.add_child(detail)
	var refresh = func():
		if not is_instance_valid(content):
			return
		toggle.set_pressed_no_signal(game.visit_reminder_enabled)
		toggle.disabled = reminders.pending
		detail.text = "Allow the reminder on your iPhone…" if reminders.pending else (reminders.status if not reminders.status.is_empty() else "One friendly reminder after 24 hours away.")
	toggle.toggled.connect(reminders.set_enabled)
	reminders.updated.connect(refresh)
	content.tree_exiting.connect(func():
		if is_instance_valid(reminders) and reminders.updated.is_connected(refresh):
			reminders.updated.disconnect(refresh)
	)
	refresh.call()
	return content
