class_name UI
extends RefCounted

const INK = Color("603e29")
const TEAL_INK = Color("24645f")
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

static var portrait_material: ShaderMaterial
static func resident_cutout() -> ShaderMaterial:
	if portrait_material == null:
		portrait_material = art_cutout().duplicate()
		portrait_material.set_shader_parameter("resident_ink",true)
	return portrait_material

static func resident_icon(texture: Texture2D) -> Texture2D:
	var frame = Art.resident_frames(texture)[0] as AtlasTexture
	var icon = AtlasTexture.new()
	icon.atlas = frame.atlas
	var region = frame.region
	region.size.y *= 0.52
	icon.region = region
	icon.filter_clip = true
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
	l.add_theme_color_override("font_color", TEAL_INK if color==TEAL else color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func button(text: String, action: Callable, color: Color = Color("c8eddd")) -> Button:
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
	hint.add_theme_color_override("default_color", TEAL_INK if color==TEAL else color)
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

class ConversationPanel extends PanelContainer:
	var actor: Control
	var tail: Polygon2D
	var scroll: ScrollContainer
	var content: VBoxContainer

	func arrange() -> void:
		var parent := get_parent() as Control
		if not is_inside_tree() or not parent or parent.is_queued_for_deletion(): return
		var safe = UI.safe_insets(24)
		var width = minf(570,parent.size.x-safe.left-safe.right)
		var top = safe.top+78
		var x = safe.left
		var head = Vector2(x+width*.5,parent.size.y*.53)
		if is_instance_valid(actor):
			var bounds = actor.get_global_rect()
			head = parent.get_global_transform().affine_inverse()*(bounds.position+Vector2(bounds.size.x*.5,0))
			x = clampf(head.x-width*.35,safe.left,maxf(safe.left,parent.size.x-safe.right-width))
		var max_body = maxf(82,minf(parent.size.y*.38,head.y-top-110))
		scroll.custom_minimum_size.y = minf(content.get_combined_minimum_size().y,max_body)
		size = Vector2(width,get_combined_minimum_size().y)
		position = Vector2(x,maxf(top,head.y-size.y-12) if is_instance_valid(actor) else top)
		tail.position = Vector2(clampf(head.x-x,20,width-20),size.y)

# Keep dialogue on the current floor. An off-screen speaker is identified in the header.
static func conversation_body(parent: Control, character_name: String, close_button: Button = null, actor: Control = null) -> VBoxContainer:
	var panel = ConversationPanel.new()
	panel.name = "ConversationText"
	var paper = speech_style(Color("fffdf6"), 32)
	panel.add_theme_stylebox_override("panel",paper)
	parent.add_child(panel)
	var tail = Polygon2D.new()
	tail.name = "SpeechTail"
	tail.polygon = PackedVector2Array([Vector2(-13,-2),Vector2(-8,14),Vector2(18,-2)])
	tail.color = paper.bg_color
	tail.visible = is_instance_valid(actor)
	panel.add_child(tail)
	var col = column(6)
	panel.add_child(col)
	var heading = HBoxContainer.new()
	col.add_child(heading)
	if not is_instance_valid(actor):
		var face = TextureRect.new()
		face.texture = Art.speaker_face(character_name)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.custom_minimum_size = Vector2(54,54)
		heading.add_child(face)
	var speaker = label(character_name,26,Color("306863"))
	speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(speaker)
	if close_button: heading.add_child(close_button)
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var content = column(6)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	panel.actor = actor
	panel.tail = tail
	panel.scroll = scroll
	panel.content = content
	parent.resized.connect(panel.arrange,CONNECT_DEFERRED)
	if is_instance_valid(actor): actor.item_rect_changed.connect(panel.arrange,CONNECT_DEFERRED)
	content.minimum_size_changed.connect(panel.arrange,CONNECT_DEFERRED)
	panel.resized.connect(panel.arrange,CONNECT_DEFERRED)
	panel.arrange.call_deferred()
	return content

static func layer_clinic_tool(station: TextureRect) -> void:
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
	hand.add_to_group("resident_art")
	var front=sleeve.duplicate()
	front.set_shader_parameter("hand_only",true)
	hand.material=front

static func icon_button(text: String, texture: Texture2D, action: Callable, color: Color = Color("c8eddd"), speaker: String = "") -> Button:
	var tile = button(text, action, color)
	tile.clip_text = true
	tile.custom_minimum_size = Vector2(100, 110)
	tile.tooltip_text = text
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		tile.add_theme_color_override(state, Color.TRANSPARENT)
	var picture = TextureRect.new() if speaker.is_empty() else preload("res://scripts/speaker_face.gd").new()
	picture.texture = texture
	if not speaker.is_empty(): picture.speak(speaker)
	if picture.texture is AtlasTexture:
		picture.material = resident_cutout() if not speaker.is_empty() else art_cutout()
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
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
