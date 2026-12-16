extends PanelContainer

var host: Control
var words: Label
var face
var join_button: Button
var shown = ""
var home_clock = 0.0
var last_invitation = ""
var surprise_shown = false
var door_guest: Button
var rain_ball: TextureButton
var remembered_ball: TextureButton
var ball_rest_point: Vector2
var ball_seconds: float
var rainy_idle_seconds := 0.0

func _ready() -> void:
	name = "DogInvitation"
	add_theme_stylebox_override("panel",UI.style(Color("fff6e5"),24))
	var column = UI.column(6)
	add_child(column)
	var message = HBoxContainer.new()
	message.add_theme_constant_override("separation",16)
	column.add_child(message)
	face = preload("res://scripts/speaker_face.gd").new()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(108,112)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.hide()
	message.add_child(face)
	words = UI.label("",24)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message.add_child(words)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	column.add_child(row)
	join_button = UI.button("Join",respond.bind(true),Color("c8eddd"))
	join_button.custom_minimum_size = Vector2(190,48)
	join_button.add_theme_font_size_override("font_size",20)
	row.add_child(join_button)
	var later = UI.button("Maybe later",respond.bind(false),Color("fff0dc"))
	later.custom_minimum_size = Vector2(78,48)
	later.add_theme_font_size_override("font_size",20)
	row.add_child(later)
	host.resized.connect(arrange)
	arrange()
	visible = false

func unobstructed_home() -> bool:
	return host.page=="Home" and Game.paused_at<=0 and Game.is_processing() and not host.has_open_overlay() and not is_instance_valid(host.notice_overlay)

func _process(delta: float) -> void:
	var home = unobstructed_home()
	var awake = home and is_instance_valid(host.habitat) and not host.habitat.puppy.napping and IslandConnections.available(Game)
	if awake:
		home_clock += delta
		if home_clock>=6 and Game.life.surprises.day<IslandLife.today() and IslandSurprises.eligible(Game) and host.habitat.puppy.ready_for_growth_moment():
			IslandSurprises.offer(Game)
		if host.return_memory_pending and home_clock>=6 and host.habitat.puppy.ready_for_growth_moment():
			host.return_memory_pending=false
			if Game.life.surprises.kind.is_empty() and not show_story_cue():
				IslandConnections.offer(Game,true)
		if home_clock>=75:
			home_clock = 0
			if not IslandSurprises.offer(Game) and IslandSurprises.info(Game).is_empty(): IslandConnections.offer(Game)
	var surprise=IslandSurprises.info(Game)
	if Game.life.surprises.get("deferred_day","")==IslandLife.today(): surprise={}
	surprise_shown=not surprise.is_empty()
	var info=surprise if surprise_shown else IslandConnections.invitation_info(Game)
	var recalls_fetch=not surprise_shown and Game.life.connections.invitation=="Park catch"
	if is_instance_valid(remembered_ball):
		remembered_ball.visible=awake and recalls_fetch and host.habitat==remembered_ball.get_parent()
	if awake and recalls_fetch:
		visible=false
		if is_instance_valid(rain_ball): rain_ball.queue_free()
		if is_instance_valid(door_guest): door_guest.hide()
		if not is_instance_valid(remembered_ball):
			var dog=host.habitat.puppy
			if dog.ready_for_growth_moment() and dog.expression_time<=0 and dog.position.distance_to(dog.target)<2 and not dog.carrying_toy:
				place_remembered_ball()
		else:
			ball_seconds+=delta
			if ball_seconds>=16:
				respond(false)
			else:
				position_remembered_ball()
		return
	var rainy_idle = awake and info.is_empty() and not host.return_memory_pending and IslandWeather.current()=="Light rain"
	if is_instance_valid(rain_ball):
		if not rainy_idle: rain_ball.queue_free()
	elif rainy_idle and Game.life.moments.get("rain_ball_day","")<IslandLife.today():
		var dog = host.habitat.puppy
		rainy_idle_seconds += delta
		if dog.ready_for_growth_moment() and dog.expression_time<=0 and not dog.carrying_toy and Game.cooldowns.get("Play",0)<=0:
			if rainy_idle_seconds>=12:
				rainy_idle_seconds = 0
				rain_ball = preload("res://scripts/rain_ball.gd").new()
				rain_ball.host = host
				host.habitat.add_child(rain_ball)
	else:
		rainy_idle_seconds = 0
	var at_door=awake and Game.life.surprises.kind=="Visit" and Game.life.surprises.day==IslandLife.today() and not Game.life.surprises.accepted and IslandSurprises.eligible(Game) and host.habitat.puppy.ready_for_growth_moment()
	if at_door and (not is_instance_valid(door_guest) or door_guest.get_parent()!=host.habitat or door_guest.get_meta("buddy")!=Game.life.surprises.buddy):
		if is_instance_valid(door_guest): door_guest.queue_free()
		show_door_guest()
	if is_instance_valid(door_guest):
		door_guest.visible=at_door
		if at_door: position_door_guest()
		if host.page=="Home" and is_instance_valid(host.habitat.playmate):
			var show_playmate=not at_door or host.habitat.visiting_buddy!=Game.life.surprises.buddy
			if host.habitat.playmate.visible!=show_playmate:
				for part in [host.habitat.playmate,host.habitat.playmate_name]:
					part.visible=show_playmate
	if at_door:
		visible=false
		return
	visible = home and not info.is_empty() and IslandConnections.available(Game) and is_instance_valid(host.habitat) and not host.habitat.puppy.napping
	if surprise_shown and Game.life.surprises.kind=="Visit" and not Game.life.surprises.accepted: visible=false
	if not visible: return
	var current: String = "Surprise:"+Game.life.surprises.kind+Game.life.surprises.buddy if surprise_shown else Game.life.connections.invitation
	var puppy=host.habitat.puppy
	if current!=last_invitation and puppy.ready_for_growth_moment() and puppy.expression_time<=0 and not puppy.carrying_toy:
		last_invitation = current
		puppy.reaction_above_head = true
		if current=="Toy" and Game.items.get(Game.life.toy,0)>0: puppy.begin_toy_visit()
		elif current=="Pearl shell": puppy.show_action_item(MomentArt.prop("Shell"),"Memory",3.5)
		elif surprise_shown: puppy.react_to_care(info.reaction,IslandSurprises.request_picture(Game.life.surprises.kind))
		else: puppy.react_to_care(info.reaction)
	words.text = info.text
	var person: String = info.get("person","")
	face.visible = not person.is_empty()
	if face.visible and face.speaker != person:
		face.speak(person)
	join_button.text = info.join
	join_button.disabled = not IslandSurprises.eligible(Game) if surprise_shown else IslandConnections.invitation_wait(Game)>0
	arrange()

# A familiar object hints at the next outing without adding a second prompt.
func show_story_cue() -> bool:
	var state: Dictionary=Game.life.connections
	if state.invitation!="" or state.recall_day>=IslandLife.today() or not Game.active_outing.is_empty(): return false
	var task=IslandJourney.next(Game)
	if not task.has("thread"): return false
	var dog=host.habitat.puppy
	if Game.reduce_motion or dog.carrying_toy or dog.expression_time>0 or dog.action_item_time>0 or task.thread=="Care": return true
	match task.place:
		"Moment:Home","Fetch","Festival:Run":
			if Game.breed!="Shiba Inu" or not dog.begin_expression("Offer ball",2.6): return false
			dog.target=dog.position
			dog.motion_velocity=Vector2.ZERO
		"Moment:Beach","Festival:Shells":
			if not Game.life.moments.shell: return true
			dog.show_action_item(MomentArt.prop("Shell"),"Memory",2.8)
		"Festival:Lanterns","Moment:Lighthouse":
			dog.show_action_item(preload("res://assets/manga/ui/lantern.svg"),"Memory",2.8)
		_:
			return false
	state.recall_day=IslandLife.today()
	Game.save_game()
	return true

func place_remembered_ball() -> void:
	var room: Habitat=host.habitat
	var dog=room.puppy
	if not dog.begin_expression("Ball memory",12): return
	dog.decision=maxf(dog.decision,16)
	dog.show_expression()
	ball_seconds=0
	ball_rest_point=dog.position
	remembered_ball=TextureButton.new()
	remembered_ball.name="RememberedFetchBall"
	remembered_ball.texture_normal=room.ball.texture
	remembered_ball.ignore_texture_size=true
	remembered_ball.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	remembered_ball.material=UI.art_cutout()
	remembered_ball.accessibility_name="Play fetch with "+Game.puppy_name
	remembered_ball.tooltip_text=remembered_ball.accessibility_name
	room.add_child(remembered_ball)
	remembered_ball.pressed.connect(func():
		if unobstructed_home() and not surprise_shown and Game.life.connections.invitation=="Park catch" and IslandConnections.available(Game):
			respond(true)
	)
	position_remembered_ball()

func position_remembered_ball() -> void:
	var room: Habitat=host.habitat
	var dog=room.puppy
	var paws=room.world.position+ball_rest_point*room.world.scale
	var diameter=clampf(dog.pose_height()*room.world.scale.x*.30,76,96)
	var gap=dog.visible_size.x*dog.base_scale*room.world.scale.x*.48
	var x=paws.x+gap
	var safe=UI.safe_insets(16)
	if x+diameter>room.size.x-safe.right: x=paws.x-gap-diameter
	remembered_ball.size=Vector2.ONE*diameter
	remembered_ball.position=Vector2(clampf(x,safe.left,maxf(safe.left,room.size.x-safe.right-diameter)),paws.y-diameter*.86)

func show_door_guest() -> void:
	var habitat: Habitat=host.habitat
	var buddy: String=Game.life.surprises.buddy
	var fill=Color("ffda81")
	door_guest=UI.button("Play with "+buddy,func():
		if not unobstructed_home() or not IslandSurprises.eligible(Game) or Game.life.surprises.buddy!=buddy or Game.life.surprises.accepted: return
		if IslandSurprises.respond(Game,true).ok and IslandSurprises.choose_visit(Game,"Fetch"):
			host.start_activity("Fetch")
	,fill)
	door_guest.name="DoorVisitor"
	door_guest.set_meta("buddy",buddy)
	UI.pill(door_guest,fill)
	# Reserve the portrait and arrow even when the label or button state changes.
	for state in UI.CONTROL_STATES:
		var box=door_guest.get_theme_stylebox(state)
		box.content_margin_left=108
		box.content_margin_right=56
		box.set_corner_radius_all(52)
		box.shadow_color=Color("533d2638")
		box.shadow_size=5
		box.shadow_offset=Vector2(0,4)
	door_guest.add_theme_font_size_override("font_size",30)
	door_guest.custom_minimum_size=Vector2(400,104)
	door_guest.size=door_guest.get_combined_minimum_size()
	var badge=Panel.new()
	badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var paper=UI.style(UI.ON_PRIMARY,44)
	paper.set_border_width_all(0)
	badge.add_theme_stylebox_override("panel",paper)
	badge.position=Vector2(8,8)
	badge.size=Vector2(88,88)
	door_guest.add_child(badge)
	var icon=TextureRect.new()
	icon.name="VisitorPortrait"
	icon.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.texture=Art.dog_pose(IslandAdventure.BUDDIES[buddy].breed)
	icon.material=UI.buddy_ink(buddy)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	icon.position=Vector2(6,6)
	icon.size=Vector2(76,76)
	badge.add_child(icon)
	var arrow=UI.control_caption("›",40,fill)
	arrow.autowrap_mode=TextServer.AUTOWRAP_OFF
	arrow.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	arrow.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	door_guest.add_child(arrow)
	arrow.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	arrow.offset_left=-56
	arrow.offset_right=-8
	door_guest.accessibility_name=door_guest.text
	habitat.add_child(door_guest)
	position_door_guest()
	Sound.play_effect("visitor",-23)

func position_door_guest() -> void:
	var room: Habitat=host.habitat
	var nav=host.travel.get_global_rect() if room.size.y>room.size.x else host.header.get_global_rect()
	var safe=UI.safe_insets(20)
	if door_guest.button_pressed: return
	var sprite=room.puppy.sprite
	var dog: Rect2=sprite.get_global_transform()*sprite.get_rect()
	var left=room.global_position.x+safe.left
	var right=maxf(left,room.get_global_rect().end.x-safe.right-door_guest.size.x)
	var x=clampf(dog.get_center().x-door_guest.size.x*.5,left,right)
	var y=dog.position.y-door_guest.size.y-12
	if y<nav.end.y+8:
		y=nav.end.y+8
		if dog.position.x-left>=door_guest.size.x+8: x=dog.position.x-door_guest.size.x-8
		elif right>=dog.end.x+8: x=dog.end.x+8
		elif dog.end.y+8+door_guest.size.y<=room.get_global_rect().end.y-safe.bottom: y=dog.end.y+8
	door_guest.global_position=Vector2(x,y)

func respond(join: bool) -> void:
	if not join and surprise_shown and Game.life.surprises.kind in IslandSurprises.REQUESTS:
		last_invitation=""
		face.speaker=""
		Game.life.surprises.deferred_day=IslandLife.today()
		Game.changed.emit()
		Game.save_game()
		hide()
		return
	var result = IslandSurprises.respond(Game,join) if surprise_shown else IslandConnections.respond(Game,join)
	if not result.ok:
		host.show_feedback(result.text)
		return
	if is_instance_valid(remembered_ball):
		remembered_ball.queue_free()
		remembered_ball=null
	home_clock = 0
	last_invitation = ""
	visible = false
	if not result.page.is_empty():
		if result.page=="Fetch": host.start_activity("Fetch","Home")
		elif result.page=="Scent Trail": host.start_scent_trail()
		else: host.request_page(result.page)
	elif join:
		host.show_feedback(result.text)

func arrange() -> void:
	var safe = UI.safe_insets(20)
	var width = minf(600 if face.visible else 400,host.size.x-safe.left-safe.right)
	custom_minimum_size.x = width
	size = Vector2(width,get_combined_minimum_size().y)
	if face.visible or host.size.y>host.size.x:
		var header_bottom = host.travel.get_global_rect().end.y if host.size.y>host.size.x else host.header.get_global_rect().end.y
		position = Vector2((host.size.x-size.x)*.5,clampf(host.size.y*.24,header_bottom+12,maxf(header_bottom+12,host.size.y-safe.bottom-size.y)))
	else:
		position = Vector2(safe.left,host.size.y-safe.bottom-size.y-8)
