class_name UI
extends RefCounted

const INK = Color("603e29")
const TEAL_INK = Color("24645f")
const TEAL = Color("429f98")
const PINK = Color("ef8b9b")
const CONTROL_INK = Color("203638")
const PRIMARY = Color("155c59")
const ON_PRIMARY = Color("fffaf0")
const CONTROL_STATES = ["normal","hover","pressed","disabled"]
static var control_type: FontVariation

static func control_font() -> FontVariation:
	if control_type==null:
		control_type=FontVariation.new()
		control_type.base_font=ThemeDB.fallback_font
		control_type.variation_embolden=.65
	return control_type

static func control_box(color: Color, state: String, compact: bool=false) -> StyleBoxFlat:
	var fill=color
	match state:
		"hover": fill=color.lightened(.08)
		"pressed": fill=color.darkened(.13)
		"disabled": fill=Color("516965") if color==PRIMARY else Color("e2e6df")
	var box=style(fill,12 if compact else 16)
	box.border_color=fill.lerp(CONTROL_INK,.43 if state!="disabled" else .18)
	box.border_width_bottom=2 if state=="pressed" else 4
	box.content_margin_left=9 if compact else 16
	box.content_margin_right=box.content_margin_left
	box.content_margin_top=7 if compact else 10
	box.content_margin_bottom=box.content_margin_top
	return box

static func style_control(button: Button, color: Color, compact: bool=false) -> void:
	for state in CONTROL_STATES:
		button.add_theme_stylebox_override(state,control_box(color,state,compact))
	var focus=style(Color.TRANSPARENT,12 if compact else 16)
	focus.draw_center=false
	focus.border_color=Color("e7aa39") if color==PRIMARY else PRIMARY
	focus.set_border_width_all(4)
	button.add_theme_stylebox_override("focus",focus)
	button.add_theme_font_override("font",control_font())
	if button is CheckButton:
		for key in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
			button.add_theme_color_override(key,CONTROL_INK)
		button.add_theme_color_override("font_disabled_color",Color("596560"))
		button.add_theme_color_override("button_checked_color",PRIMARY)
		button.add_theme_color_override("button_unchecked_color",Color("667772"))

static func control_caption(text: String, font_size: int, fill: Color) -> Label:
	var caption=label(text,font_size,ON_PRIMARY if fill==PRIMARY else CONTROL_INK)
	caption.add_theme_font_override("font",control_font())
	return caption
# Trim transparent spacing individually so wide icons retain their full outline.
const ICON_REGIONS = {
	"Feed":Rect2(28,75,270,220),"Play":Rect2(360,65,222,223),"Care":Rect2(655,42,248,260),"Rest":Rect2(977,55,236,240),
	"My Puppy":Rect2(24,342,281,277),"Island Map":Rect2(326,346,291,260),"Bag":Rect2(650,338,265,275),"Memories":Rect2(942,345,300,258),
	"Events":Rect2(16,640,287,285),"Settings":Rect2(330,651,280,270),"Playdate":Rect2(640,670,271,242),"Meet dogs":Rect2(912,681,342,219),
	"Stories":Rect2(34,956,260,283),"Island":Rect2(320,972,304,274),"Daily picks":Rect2(635,960,282,271),"Style":Rect2(938,983,304,233)
}
static var island_icons={}
static func island_icon(key: String) -> Texture2D:
	if not island_icons.has(key):
		var tile=AtlasTexture.new()
		tile.atlas=preload("res://assets/manga/ui/island_icons.png")
		tile.region=ICON_REGIONS[key]
		tile.filter_clip=true
		island_icons[key]=tile
	return island_icons[key]

static func pill(button: Button, fill: Color) -> void:
	style_control(button,fill,true)
	for state in CONTROL_STATES:
		var paper=button.get_theme_stylebox(state)
		paper.set_border_width_all(0)
		paper.set_corner_radius_all(42)

static func event_dot(button: Button) -> void:
	var dot=Panel.new()
	dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var badge=style(Color("f46456"),11)
	badge.border_color=BeachStyle.PAPER
	badge.set_border_width_all(2)
	dot.add_theme_stylebox_override("panel",badge)
	button.add_child(dot)
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	dot.offset_left=34
	dot.offset_right=54
	dot.offset_top=6
	dot.offset_bottom=26

static func dock_icon(button: Button, icon_key: String, height: int=154) -> void:
	toolbar_action(button)
	var image=button.get_meta("picture")
	if ICON_REGIONS.has(icon_key):
		image.material=null
		image.texture=island_icon(icon_key)
	image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size_dock_icon(button,height)
	var caption=button.get_meta("caption")
	caption.add_theme_color_override("font_color",CONTROL_INK)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top=-48
	caption.offset_bottom=-4
	caption.add_theme_font_size_override("font_size",24)

static func size_dock_icon(button: Button, height: int) -> void:
	var image=button.get_meta("picture")
	button.custom_minimum_size.y=height
	image.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	var diameter=height-58
	image.offset_left=-diameter*.57
	image.offset_right=diameter*.57
	image.offset_top=8
	image.offset_bottom=diameter+8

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

# Guests keep their own palette on every pose, including small menu portraits.
# Never tint the shared player material or the underlying atlas.
static var buddy_materials: Dictionary = {}
static func buddy_ink(name: String) -> ShaderMaterial:
	if not buddy_materials.has(name):
		var buddy: Dictionary=IslandAdventure.BUDDIES[name]
		var style=ShaderMaterial.new()
		style.shader=preload("res://scripts/dog_style.gdshader")
		style.set_shader_parameter("black_coat",buddy.get("black_coat",false))
		# The Beagle and Retriever sheets lack the Shiba's prefiltered sizes.
		style.set_shader_parameter("small_sprite",buddy.breed!="Shiba Inu")
		style.set_shader_parameter("recolor",true)
		style.set_shader_parameter("bandana",buddy.color)
		buddy_materials[name]=style
	return buddy_materials[name]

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
	style_control(b,color)
	b.add_theme_font_size_override("font_size", 26)
	var ink=ON_PRIMARY if color==PRIMARY else CONTROL_INK
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state,ink)
	b.add_theme_color_override("font_disabled_color",ON_PRIMARY if color==PRIMARY else Color("596560"))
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

# The exam illustration includes the table, so Leah's face is left of its centre.
static func reveal(control: Control) -> void:
	if not control.is_inside_tree() or control.get_node("/root/Game").reduce_motion: return
	control.modulate.a=.2
	control.create_tween().tween_property(control,"modulate:a",1.0,.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

static func speaker_face(actor: Control, bounds: Rect2) -> Rect2:
	var clinic=actor.name=="ExamStation"
	var standing=clinic and actor.texture is AtlasTexture
	var left=(.08 if standing else .14) if clinic else .27
	var right=(.40 if standing else .55) if clinic else .74
	return Rect2(bounds.position+bounds.size*Vector2(left,0),bounds.size*Vector2(right-left,.24))

class ConversationPanel extends PanelContainer:
	var actor: Control
	var tail: Polygon2D
	var content: VBoxContainer

	func aim_tail(base: Vector2, normal: Vector2, mouth: Vector2, reach: float = 20.0) -> void:
		var towards=mouth-(position+base)
		var tip=towards.normalized()*clampf(towards.length()-9,6,reach)
		var along=Vector2(-normal.y,normal.x)
		tail.position=base
		tail.polygon=PackedVector2Array([-along*14-normal*2,tip,along*10-normal*2])
		tail.get_child(0).points=tail.polygon

	func arrange() -> void:
		var parent := get_parent() as Control
		if not is_inside_tree() or not parent or parent.is_queued_for_deletion(): return
		var safe=UI.safe_insets(24)
		var room=Rect2(Vector2(safe.left,safe.top),parent.size-Vector2(safe.left+safe.right,safe.top+safe.bottom))
		var width=minf(570,room.size.x)
		var header_bottom=room.position.y+78
		if not is_instance_valid(actor):
			size=Vector2(width,get_combined_minimum_size().y)
			position=Vector2(room.position.x,clampf(header_bottom,room.position.y,maxf(room.position.y,room.end.y-size.y)))
			if parent.name=="PuppyWelcome":
				position.y=room.position.y
				if parent.size.y>parent.size.x:
					position.x=room.get_center().x-size.x*.5
					position.y+=maxf(0,(room.size.y*.52-size.y)*.55)
			return
		var bounds: Rect2=parent.get_global_transform().affine_inverse()*actor.get_global_rect()
		var face=UI.speaker_face(actor,bounds)
		var mouth=face.position+face.size*Vector2(.55,.62)
		var right_space=room.end.x-face.end.x-8
		var left_space=face.position.x-room.position.x-8
		# A wider line can remove the pager. Never let the pager decide the width,
		# or the same message can alternate between one and two pages forever.
		var min_side=350 if parent.size.y>parent.size.x else 245
		if actor.has_meta("club_host") and parent.size.y>parent.size.x:
			min_side=236
		var beside=maxf(left_space,right_space)>=min_side
		# Reserve space for the pointer so its tip cannot land on a face.
		var gap=8+clampf(maxf(left_space,right_space)-min_side,0,22)
		if beside: width=minf(width,maxf(left_space,right_space)+8-gap)
		size=Vector2(width,get_combined_minimum_size().y)
		if beside and size.x<=maxf(left_space,right_space)+1:
			var right=right_space>=left_space
			position.x=face.end.x+gap if right else face.position.x-size.x-gap
			position.y=clampf(mouth.y-size.y+24,minf(header_bottom,maxf(room.position.y,room.end.y-size.y)),maxf(room.position.y,room.end.y-size.y))
			if actor.name=="ExamStation" and parent.size.y>parent.size.x:
				# Leave room below the speech tail for both ears of the patient.
				position.y=maxf(header_bottom,position.y-66)
			var edge=Vector2(0 if right else size.x,clampf(mouth.y-position.y,24,size.y-24))
			aim_tail(edge,Vector2.LEFT if right else Vector2.RIGHT,mouth,gap-2)
			return
		position.x=clampf(mouth.x-size.x*.4,room.position.x,maxf(room.position.x,room.end.x-size.x))
		var compact=parent.size.x<540 and parent.size.y>parent.size.x
		var above=face.position.y-size.y>=header_bottom
		var below=bounds.position.y+bounds.size.y*.22+1 if compact else face.end.y+8
		position.y=maxf(header_bottom,face.position.y-size.y-8) if above else clampf(below,room.position.y,maxf(room.position.y,room.end.y-size.y))
		var edge=Vector2(clampf(mouth.x-position.x+18,24,size.x-24),size.y if above else 0)
		aim_tail(edge,Vector2.DOWN if above else Vector2.UP,mouth)

# Keep dialogue on the current floor. An off-screen speaker is identified in the header.
static func conversation_body(parent: Control, character_name: String, close_button: Button = null, actor: Control = null) -> VBoxContainer:
	var panel = ConversationPanel.new()
	panel.name = "ConversationText"
	panel.mouse_filter=Control.MOUSE_FILTER_STOP
	panel.z_index=12
	var compact=is_instance_valid(actor) and parent.size.x<540 and parent.size.y>parent.size.x
	var paper = speech_style(Color("fffdf6"), 20 if compact else 32)
	paper.content_margin_left=18
	paper.content_margin_right=18
	paper.content_margin_top=2 if compact else 12
	paper.content_margin_bottom=6 if compact else 12
	panel.add_theme_stylebox_override("panel",paper)
	parent.add_child(panel)
	var tail = Polygon2D.new()
	tail.name = "SpeechTail"
	tail.polygon = PackedVector2Array([Vector2(-13,-2),Vector2(-8,14),Vector2(18,-2)])
	tail.color = paper.bg_color
	tail.visible = is_instance_valid(actor)
	panel.add_child(tail)
	var rim=Line2D.new()
	rim.width=paper.border_width_left
	rim.default_color=paper.border_color
	rim.antialiased=true
	tail.add_child(rim)
	var col = column(1 if compact else 6)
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
	speaker.autowrap_mode=TextServer.AUTOWRAP_OFF
	speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(speaker)
	if close_button: heading.add_child(close_button)
	var content = column(6)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(content)
	panel.actor = actor
	panel.tail = tail
	panel.set_meta("screen_layout_manual",true)
	panel.content = content
	parent.resized.connect(panel.arrange,CONNECT_DEFERRED)
	if is_instance_valid(actor): actor.item_rect_changed.connect(panel.arrange,CONNECT_DEFERRED)
	content.minimum_size_changed.connect(panel.arrange,CONNECT_DEFERRED)
	panel.resized.connect(panel.arrange,CONNECT_DEFERRED)
	panel.arrange.call_deferred()
	return content

class CheckupCard extends PanelContainer:
	var station: Control
	var readings: GridContainer

	func arrange() -> void:
		if not is_inside_tree() or not is_instance_valid(station): return
		var dialogue=get_parent() as Control
		var safe=UI.safe_insets(24)
		var width=minf(460,dialogue.size.x-safe.left-safe.right)
		readings.columns=1 if width<390 else 2
		# The dialogue already identifies Leah. Give the readings priority on narrow screens.
		var compact=width<390 and dialogue.size.y<750
		readings.get_parent().get_child(0).visible=not compact
		var gap=3 if compact else 8
		if readings.get_theme_constant("v_separation")!=gap:
			readings.add_theme_constant_override("v_separation",gap)
		size=Vector2(width,get_combined_minimum_size().y)
		var table: Rect2=dialogue.get_global_transform().affine_inverse()*station.get_global_rect()
		position.x=clampf(table.get_center().x-size.x*.5,safe.left,maxf(safe.left,dialogue.size.x-safe.right-size.x))
		position.y=clampf(table.end.y+12,safe.top,maxf(safe.top,dialogue.size.y-safe.bottom-size.y))
		var speech=dialogue.get_node_or_null("ConversationText")
		if is_instance_valid(speech) and get_rect().intersects(speech.get_rect()) and speech.position.y>=safe.top+size.y+8:
			position.y=speech.position.y-size.y-8

static func checkup_card(dialogue: Control, station: Control, puppy_name: String, needs: Dictionary) -> PanelContainer:
	var chart=CheckupCard.new()
	chart.name="CheckupCard"
	chart.z_index=10
	chart.station=station
	chart.add_theme_stylebox_override("panel",style(Color("fff6e5"),24))
	dialogue.add_child(chart)
	var column_box=column(6)
	chart.add_child(column_box)
	var title=label(puppy_name+"’s checkup",23,TEAL_INK)
	column_box.add_child(title)
	chart.readings=care_readings(needs)
	column_box.add_child(chart.readings)
	dialogue.resized.connect(chart.arrange,CONNECT_DEFERRED)
	if is_instance_valid(station): station.item_rect_changed.connect(chart.arrange,CONNECT_DEFERRED)
	chart.minimum_size_changed.connect(chart.arrange,CONNECT_DEFERRED)
	chart.arrange.call_deferred()
	return chart

static func care_readings(needs: Dictionary) -> GridContainer:
	var grid=GridContainer.new()
	grid.name="CareReadings"
	grid.columns=2
	grid.add_theme_constant_override("h_separation",18)
	grid.add_theme_constant_override("v_separation",8)
	for key in ["Hunger","Happiness","Energy","Cleanliness"]:
		var row=HBoxContainer.new()
		row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		grid.add_child(row)
		var icon=TextureRect.new()
		icon.texture=care_icon(key)
		icon.custom_minimum_size=Vector2(28,28)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var title=label("Fullness" if key=="Hunger" else key,21)
		title.autowrap_mode=TextServer.AUTOWRAP_OFF
		title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(title)
		var number=label(str(int(needs[key])),22,TEAL_INK)
		number.autowrap_mode=TextServer.AUTOWRAP_OFF
		row.add_child(number)
	return grid

static func clear_event_faces(bubble: Control, actors: Array, actions: Control, tail: Polygon2D, header_height: float=0) -> void:
	if actors.is_empty(): return
	var local=bubble.get_parent().get_global_transform().affine_inverse()
	var faces:=Rect2()
	var speaker_x:=0.0
	for actor in actors:
		var face: Rect2=local*actor.get_global_transform()*actor.get_rect() if actor is Sprite2D else local*actor.get_global_rect()
		face.size.y*=.30
		if not faces.has_area(): speaker_x=face.get_center().x
		faces=faces.merge(face) if faces.has_area() else face
	tail.rotation=0
	tail.position.x=clampf(speaker_x-bubble.position.x,28,bubble.size.x-40)
	tail.position.y=bubble.size.y-2
	if not faces.intersects(bubble.get_rect()): return
	var safe=safe_insets(20)
	var bottom=bubble.get_parent().size.y-safe.bottom
	for y in [faces.position.y-bubble.size.y-8,faces.end.y+8,bottom-bubble.size.y]:
		var candidate=Rect2(Vector2(bubble.position.x,y),bubble.size)
		if y<safe.top+header_height or candidate.end.y>bottom or candidate.intersects(faces) or candidate.intersects(actions.get_rect()): continue
		bubble.position=candidate.position
		if y>=faces.end.y:
			tail.rotation=PI
			tail.position.y=2
		return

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

static func action_icon(texture: Texture2D) -> Texture2D:
	if not texture: return null
	match texture.resource_path:
		"res://assets/manga/ui/play.svg": return island_icon("Play")
		"res://assets/manga/ui/care.svg": return island_icon("Care")
		"res://assets/manga/ui/feed.svg": return island_icon("Feed")
		"res://assets/manga/ui/rest.svg": return island_icon("Rest")
	return texture

static func icon_button(text: String, texture: Texture2D, action: Callable, color: Color = Color("c8eddd"), speaker: String = "") -> Button:
	var tile = button(text, action, color)
	tile.clip_text = true
	tile.custom_minimum_size = Vector2(100, 110)
	tile.tooltip_text = text
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		tile.add_theme_color_override(state, Color.TRANSPARENT)
	var picture = TextureRect.new() if speaker.is_empty() else preload("res://scripts/speaker_face.gd").new()
	picture.texture = action_icon(texture) if speaker.is_empty() else texture
	picture.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
	var caption = control_caption(text,22,color)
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
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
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
	var caption = control_caption(text,26,Color("fff0d2"))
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
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		tile.add_theme_color_override(state,Color.TRANSPARENT)
	var picture = TextureRect.new()
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.texture = action_icon(texture)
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
	var caption = control_caption(text,25,color)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.offset_left = 138
	caption.offset_right = -32
	tile.add_child(caption)
	var arrow = control_caption("›",34,color)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	arrow.offset_left = -25
	arrow.offset_right = -8
	tile.add_child(arrow)
	tile.set_meta("caption",caption)
	tile.set_meta("picture",picture)
	return tile

# A shared toolbar supplies the surface. Keep a full hit target and a
# visible press state, with the color concentrated behind the artwork.
static func toolbar_action(button: Button, accent: Color = Color.TRANSPARENT) -> void:
	for state in CONTROL_STATES:
		var fill=Color.TRANSPARENT
		if state=="pressed": fill=Color("bee3da")
		if state=="hover": fill=Color("daeee7")
		if state=="disabled": fill=Color("e6e4db")
		var box=control_box(fill,state,true)
		box.set_border_width_all(0)
		button.add_theme_stylebox_override(state,box)
	if accent.a==0: return
	var picture: Control=button.get_meta("picture")
	var disc=Panel.new()
	disc.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var tint=style(accent,30)
	tint.set_border_width_all(0)
	disc.add_theme_stylebox_override("panel",tint)
	button.add_child(disc)
	button.move_child(disc,picture.get_index())
	disc.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	disc.offset_left=-30
	disc.offset_right=30
	disc.offset_top=2
	disc.offset_bottom=62
	picture.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	picture.offset_left=-24
	picture.offset_right=24
	picture.offset_top=8
	picture.offset_bottom=56

static func style_action_tile(button: Button) -> void:
	var picture: Control=button.get_meta("picture")
	var caption: Label=button.get_meta("caption")
	button.custom_minimum_size=Vector2(0,116)
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	picture.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	picture.offset_left=-31
	picture.offset_right=31
	picture.offset_top=5
	picture.offset_bottom=63
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top=-57
	caption.offset_bottom=-4
	caption.offset_left=4
	caption.offset_right=-4
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size",20)
	caption.add_theme_constant_override("line_spacing",0)
	button.get_child(2).hide()

static func speaker_heading(person: String, portraits: Array) -> HBoxContainer:
	var row=HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	for texture in portraits:
		var face=TextureRect.new()
		face.texture=texture
		face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.custom_minimum_size=Vector2(54,54)
		face.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.add_child(face)
	var name_label=label(person,23,TEAL_INK)
	name_label.autowrap_mode=TextServer.AUTOWRAP_OFF
	name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	return row

static func add_event_action(content: VBoxContainer, button: Button) -> void:
	if content.get_viewport_rect().size.y>content.get_viewport_rect().size.x:
		var last=content.get_child(-1) if content.get_child_count() else null
		var group=last as GridContainer
		if not group:
			group=GridContainer.new()
			group.columns=3 if content.get_viewport_rect().size.x>=600 else 2
			group.add_theme_constant_override("h_separation",8)
			group.add_theme_constant_override("v_separation",8)
			content.add_child(group)
		style_action_tile(button)
		group.add_child(button)
	else:
		content.add_child(button)

static func press_feedback(button: Button, amount: float) -> void:
	var previous = button.get_meta("press_tween") as Tween if button.has_meta("press_tween") else null
	if previous != null and previous.is_valid():
		previous.kill()
	var game=Engine.get_main_loop().root.get_node_or_null("Game")
	if button.disabled or (game!=null and game.reduce_motion):
		button.self_modulate.v=1
		return
	var tween = button.create_tween()
	button.set_meta("press_tween",tween)
	tween.tween_property(button,"self_modulate:v",1.0 if amount>=1.0 else .90,0.09).set_trans(Tween.TRANS_SINE)

static func reset_press(button: Button) -> void:
	var previous=button.get_meta("press_tween") as Tween if button.has_meta("press_tween") else null
	if previous!=null and previous.is_valid(): previous.kill()
	button.self_modulate.v=1

static func location_portrait_rect(view: Vector2, image: Vector2, safe: Dictionary) -> Rect2:
	return BeachStyle.portrait_rect(view,image,safe)

static func add_preferences(content: VBoxContainer) -> void:
	var game=Engine.get_main_loop().root.get_node("Game")
	var sound=Engine.get_main_loop().root.get_node("Sound")
	var toggle = UI.button("Sound: On" if game.sound_enabled else "Sound: Off", func(): pass, Color("ffe0b0"))
	toggle.pressed.connect(func():
		sound.set_enabled(not game.sound_enabled)
		toggle.text = "Sound: On" if game.sound_enabled else "Sound: Off"
	)
	content.add_child(toggle)
	var touch_toggle = UI.button("Gentle vibration: On" if game.haptics_enabled else "Gentle vibration: Off", func(): pass, Color("c8eddd"))
	touch_toggle.custom_minimum_size.y = 56
	touch_toggle.pressed.connect(func():
		game.haptics_enabled = not game.haptics_enabled
		touch_toggle.text = "Gentle vibration: On" if game.haptics_enabled else "Gentle vibration: Off"
		game.save_game()
	)
	content.add_child(touch_toggle)
	var levels: Dictionary = {}
	for kind in ["effects", "waves"]:
		var value = game.effects_volume if kind == "effects" else game.ambience_volume
		var label = UI.label(("Effects and footsteps" if kind == "effects" else "Ocean ambience") + ": %d%%" % int(value * 100), 25)
		content.add_child(label)
		var slider = HSlider.new()
		for part in ["slider","grabber_area","grabber_area_highlight"]:
			var track=StyleBoxFlat.new()
			track.bg_color=Color("b8c7bf") if part=="slider" else UI.PRIMARY
			track.set_corner_radius_all(5)
			track.content_margin_top=5
			track.content_margin_bottom=5
			slider.add_theme_stylebox_override(part,track)
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.value = value * 100
		slider.custom_minimum_size.y = 56
		content.add_child(slider)
		levels[kind] = slider
		slider.value_changed.connect(func(number: float):
			if kind == "effects":
				sound.set_levels(number / 100, game.ambience_volume, false)
			else:
				sound.set_levels(game.effects_volume, number / 100, false)
			label.text = ("Effects and footsteps" if kind == "effects" else "Ocean ambience") + ": %d%%" % int(number)
		)
		slider.drag_ended.connect(func(_changed: bool): game.save_game())
	content.add_child(UI.motion_toggle())
	content.add_child(UI.reminder_control())

static func motion_toggle() -> CheckButton:
	var game = Engine.get_main_loop().root.get_node("Game")
	var toggle = CheckButton.new()
	style_control(toggle,Color("e4efea"),true)
	toggle.text = "Reduce Motion"
	toggle.tooltip_text = "Still scenery and residents. Your dog can still walk and play."
	toggle.custom_minimum_size.y = 48
	toggle.add_theme_font_size_override("font_size",24)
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
	style_control(toggle,Color("e4efea"),true)
	toggle.name = "VisitReminderToggle"
	toggle.text = "Visit reminder"
	toggle.custom_minimum_size.y = 48
	toggle.add_theme_font_size_override("font_size",24)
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
