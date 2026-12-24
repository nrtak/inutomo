class_name PuppyActor
extends Node2D

const PLAY_ZOOM := 1.25
const SCENE_ZOOM := 1.15
const SITTING_HEIGHT_RATIO := .87

var sprite: Sprite2D
var walk_area = PackedVector2Array()
var barriers: Array[Rect2] = []
var bed_barrier = Rect2()
var route_points: Array[Vector2] = []
var route_goal = Vector2(INF,INF)
var route_barriers: Array[Rect2] = []
var motion_velocity = Vector2.ZERO
var target = Vector2(640, 550):
	set(value):
		# A location portrait stands in screen coordinates, outside the walkable world.
		target = value if location_portrait else WalkArea.destination(walk_area, barriers, value)
var bounds = Rect2(390, 510, 460, 40)
var mood = "Sniffing the sea breeze"
var clock = 0.0
var decision = randf_range(24, 48)
var controlled = false
var base_scale = 1.0
var location_portrait = false
var presentation_style = ""
var portrait_width: float = 320.0
var portrait_height: float = 325.0
var reaction_time = 0.0
var reaction_kind = ""
var nap_remaining = 65.0
var awake_remaining = 0.0
var napping = true
# Only the interactive Home screen runs the idle cycle. Several games reuse its art.
var home_idle = false
var idle_paused = false
const SETTLE_SECONDS := 5.0
var current_breed = ""
var puppy_size = true
var visible_size: Vector2 = Vector2.ONE
var pose_bounds: Dictionary = {}
var walk_texture: Texture2D
var walk_frames: Array[Rect2] = []
var stride_distance = 0.0
var move_speed = 0.0
var settle_time = 0.0
var footfall_distance = 0.0
var reaction_duration = 2.4
var reaction_icon: Sprite2D
var sleepy_reaction = false
var sleep_material: ShaderMaterial
var style_material: ShaderMaterial
var pet_material: ShaderMaterial
var preview_accessory = ""
var trick_command = ""
var trick_elapsed = 0.0
signal toy_delivered(point: Vector2)
var toy_spot = Vector2(INF, INF)
var carrying_toy = false
var contact_frame = 0
var pickup_frame = 6
var turning_with_ball = false
var turn_progress = 0.0
const TURN_TIME = .34
# Lower lip centers in the original interaction sheet.
const GRIPS = [Vector2(327,191),Vector2(667,129),Vector2(1025,110),Vector2(1396,179),
	Vector2(288,566),Vector2(634,598),Vector2(981,646),Vector2(1387,556),
	Vector2(327,862),Vector2(689,862),Vector2(1055,862),Vector2(1417,862)]
var upper_lip: Polygon2D
var lip_frame=-1
var shop_grip = false
var arrival_frame = -1
var offers_fetch = false
const CONTACT_BARE = preload("res://assets/manga/puppies/shiba_interaction_bare.png")
const CONTACT_DRESSED = preload("res://assets/manga/puppies/shiba_interaction_dressed.png")
# Each cell shares a baseline for the paws. Bounds include the antialiased outline.
const CONTACT_BOUNDS = [
 Rect2(46,70,302,279), Rect2(410,15,283,334), Rect2(778,0,273,297), Rect2(1129,58,295,294),
 Rect2(28,403,302,288), Rect2(390,402,310,290), Rect2(755,402,301,292), Rect2(1116,402,309,292),
 Rect2(15,752,341,293), Rect2(380,752,339,293), Rect2(733,751,352,294), Rect2(1106,751,340,294)
]
var discovery_time = 0.0
var command_delay = 0.0
var home_interactions = false
var home_headroom = 300.0
var pending_decor_action = ""
var arriving_at_decor = false
var settling_for_rest = false
var curl_elapsed := 0.0
const CURL_DURATION := 1.05
const FIRST_BITE := 0.65
var reaction_above_head = false
var illustrated_pose = ""
var illustrated_face_left = false
var illustrated_width = 0.0
var illustrated_height = 0.0
var dressed_walk = false
var expression_time = 0.0
var expression_kind = ""
var expression_clock = 0.0
var next_idle_delay = randf_range(12, 26)
var quiet_pose = ""
var quiet_remaining = 0.0
var last_quiet_pose = ""
var wag_material: ShaderMaterial
var scratch_sheet: Texture2D
var meal_steps: Texture2D
var meal_stride=1.0
const SCRATCH_FRAMES = [0,2,1,2,1,2,0]
const SCRATCH_BEAT = .22
const WAG_SECONDS = 2.0
var yawn_while_settled = false
var offer_other_paw = false
const QUIET_ART = preload("res://assets/manga/puppies/shiba_quiet_poses.png")
# Same ground line for the two reclining drawings, including the yawn.
const QUIET_FRAMES = [Rect2(46,136,423,315), Rect2(563,136,419,315), Rect2(1106,25,328,435)]
var screen_width_limit = INF
var include_actor_scale_in_width_limit = false
var feeding_spot = Vector2(INF,INF)
var feeding_barrier = Rect2()
var welcome_duration = 0.0
var welcome_hops = 0
var welcome_ball = false
var fetch_running = false
var fetch_mouth_down = false
var returning_ball = false
var run_view = "side"
var activity_speed = 0.0
var welcome_listen=0.0
var lick: Node2D
var lick_progress=0.0
var lapping=false
var attention_time = 0.0
var attention_left = false
var celebration_time = 0.0
var widest_travel_ratio = 1.0
var action_item: Sprite2D
var action_item_time=0.0
var action_item_duration=0.0
var action_item_kind=""

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.add_to_group("island_lighting")
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sleep_material = ShaderMaterial.new()
	sleep_material.shader = preload("res://scripts/sleep_cutout.gdshader")
	sleep_material.set_shader_parameter("painted_coat",true)
	style_material = ShaderMaterial.new()
	style_material.shader = preload("res://scripts/dog_style.gdshader")
	pet_material = style_material.duplicate()
	add_child(sprite)
	upper_lip=Polygon2D.new()
	upper_lip.antialiased=true
	upper_lip.z_index=2
	upper_lip.hide()
	sprite.add_child(upper_lip)
	lick=Node2D.new()
	lick.hide()
	lick.draw.connect(draw_nose_lick)
	sprite.add_child(lick)
	reaction_icon = Sprite2D.new()
	reaction_icon.position = Vector2(125, -180)
	reaction_icon.visible = false
	add_child(reaction_icon)
	action_item=Sprite2D.new()
	action_item.material=UI.art_cutout()
	action_item.visible=false
	add_child(action_item)
	if home_interactions:
		decision=randf_range(95,155)
		next_idle_delay=randf_range(7,11) if home_idle else randf_range(8,16)
	Game.care_performed.connect(react_to_care)
	set_breed()
	position = Vector2(640, 550)

func set_breed() -> void:
	reset_idle()
	current_breed = Game.breed
	for ink in [sleep_material,style_material,pet_material,wag_material]:
		if ink: ink.set_shader_parameter("shiba_frames",current_breed=="Shiba Inu")
	puppy_size = Game.is_puppy()
	prepare_walk_frames()
	var baby = Game.is_puppy()
	if not baby: wake_briefly()
	reaction_icon.position = Vector2(75, -100) if baby else Vector2(125, -180)
	set_pose(false)

func set_pose(asleep: bool, settled: bool = false) -> void:
	var sitting = settled and not asleep and Game.breed == "Shiba Inu"
	var texture = Art.sitting_pose(outfit_equipped()) if sitting else Art.dog_pose(Game.breed,asleep,outfit_equipped())
	sprite.material = sleep_material
	var accessory: String = preview_accessory if not preview_accessory.is_empty() else Game.life.accessory
	if Goods.ITEMS.has(accessory) and Goods.ITEMS[accessory].has("color") and (not preview_accessory.is_empty() or Game.items.get(accessory, 0) > 0):
		style_material.set_shader_parameter("bandana", Goods.ITEMS[accessory].color)
		style_material.set_shader_parameter("recolor", true)
		style_material.set_shader_parameter("sleeping_cutout", asleep and Game.breed != "Puppy")
		sprite.material = style_material
	if sprite.texture != texture:
		sprite.texture = texture
		if not pose_bounds.has(texture):
			pose_bounds[texture] = Rect2i(Vector2i.ZERO,texture.get_size())
		var visible_rect: Rect2i = pose_bounds[texture]
		sprite.region_enabled = true
		sprite.region_rect = visible_rect
		sprite.offset.x = 0
		sprite.offset.y = -visible_rect.size.y * 0.5
		visible_size = visible_rect.size
	base_scale = sleeping_pose_width()/visible_size.x if asleep else pose_height()/visible_size.y
	if sitting:
		# Sitting crops are narrower than the full stride used to size the terrace.
		var terrace=home_interactions and is_finite(screen_width_limit)
		base_scale *= 1.02 if terrace else SITTING_HEIGHT_RATIO
	sprite.scale = Vector2.ONE * base_scale
	fit_screen_width()

func fit_screen_width() -> void:
	if is_inf(screen_width_limit) or not is_instance_valid(sprite) or sprite.texture==null: return
	base_scale=minf(base_scale,available_sprite_width()/maxf(1,sprite.get_rect().size.x))
	sprite.scale=Vector2.ONE*base_scale

func request_move(point: Vector2) -> void:
	if controlled or Game.resting:
		return
	reset_idle()
	# A direct destination supersedes an automatic trick or care pose.
	trick_command = ""
	command_delay = 0
	expression_time = 0
	welcome_duration = 0
	reaction_time = 0
	action_item_time = 0
	sleepy_reaction = false
	if home_idle or Game.is_puppy(): wake_briefly()
	if Game.is_puppy():
		target = position + (point - position).limit_length(45)
	else:
		target = point
	pending_decor_action = ""
	put_toy_down()
	decision = randf_range(24,48)

func wake_briefly() -> void:
	nap_remaining = 0
	awake_remaining = home_awake_seconds() if home_idle else lerpf(10, 30, Game.growth_fraction())
	napping = false

func home_awake_seconds() -> float:
	return lerpf(21,48,Game.growth_fraction())

func home_press() -> bool:
	if not home_idle or controlled or Game.resting: return false
	var toy_nap = expression_time>0 and expression_kind=="ToyNap"
	var waking = napping or toy_nap or (awake_remaining<=SETTLE_SECONDS and quiet_pose=="Lie down")
	if waking:
		expression_time = 0
		sleepy_reaction = false
		reaction_time = 0
		reset_idle()
		wake_briefly()
		decision = randf_range(24,48)
		set_pose(false,true)
		reaction_icon.hide()
		welcome_listen = 1.35
		mood = "Ready to play again"
	else:
		awake_remaining = maxf(awake_remaining,home_awake_seconds())
	return waking

func advance_home_nap(delta: float) -> void:
	if idle_paused: return
	if napping:
		nap_remaining = maxf(0,nap_remaining-delta)
		if nap_remaining<=0:
			wake_briefly()
			decision = maxf(decision,12)
			mood = "Feeling refreshed"
		return
	if carrying_toy or returning_ball or not pending_decor_action.is_empty() or PuppyHealth.unwell(Game):
		awake_remaining = maxf(awake_remaining,home_awake_seconds())
		return
	# A short step clear of the bowl does not restart the inactivity timer.
	if move_speed>0 or position.distance_to(target)>1 or settle_time>0: return
	awake_remaining = maxf(0,awake_remaining-delta)
	if awake_remaining>SETTLE_SECONDS: return
	if Game.life.bowl and sleep_overlaps_bowl():
		var spot = WalkArea.destination(walk_area,active_barriers(),beside_bowl())
		if sleep_overlaps_bowl(spot):
			spot = WalkArea.destination(walk_area,active_barriers(),Vector2(position.x,bowl_bounds().position.y-6))
		if not sleep_overlaps_bowl(spot):
			target = spot
			return
	if awake_remaining<=0:
		nap_remaining = lerpf(65,30,Game.growth_fraction())
		napping = true
		return
	# Rest with eyes open first, then yawn and curl up in the same spot.
	quiet_pose = "Lie down"
	quiet_remaining = awake_remaining
	yawn_while_settled = true

var activity_height=0.0
const TROT_HEIGHT = 294.0

func natural_height() -> float:
	if activity_height>0: return activity_height
	return lerpf(180,280,Game.growth_fraction()) if Game.is_puppy() else Art.adult_height(Game.breed)

func sleeping_pose_width() -> float:
	var width = lerpf(200,290,Game.growth_fraction()) if Game.is_puppy() else Art.sleeping_width(Game.breed)
	var reference = lerpf(180,280,Game.growth_fraction()) if Game.is_puppy() else Art.adult_height(Game.breed)
	return minf(available_sprite_width(),width*pose_height()/reference)

func awake_height() -> float:
	var height = natural_height()
	# Reserve headroom at the back of the floor for the whole walk.
	return minf(height,maxf(120,bounds.position.y-home_headroom)) if home_interactions else height

static func home_stride_width(screen_width: float) -> float:
	return screen_width*lerpf(.53,.62,Game.growth_fraction())

func travel_height() -> float:
	return minf(awake_height(),available_sprite_width()/widest_travel_ratio)

func available_sprite_width() -> float:
	return screen_width_limit/maxf(.01,scale.x) if include_actor_scale_in_width_limit else screen_width_limit

func place_at_clinic(station: Rect2, asleep: bool, paw_anchor: Vector2) -> void:
	location_portrait = true
	presentation_style = "Beach"
	portrait_height = station.size.y * (.32 if puppy_size else .355)
	if paw_anchor==Art.CLINIC_FLOOR:
		portrait_height *= 1.25 if get_viewport_rect().size.y>get_viewport_rect().size.x else 1.2
	# Fit the seated patient to the pad independently of its widest running frame.
	portrait_width = portrait_height * widest_travel_ratio
	screen_width_limit = station.size.x * .61
	scale = Vector2.ONE
	position = station.position + station.size * paw_anchor
	target = position
	set_pose(asleep)

func pose_height() -> float:
	return minf(portrait_height,portrait_width/widest_travel_ratio) if presentation_style=="Beach" else travel_height()

func begin_expression(kind: String, duration: float = 2.0) -> bool:
	if Game.resting or PuppyHealth.unwell(Game) or napping or not pending_decor_action.is_empty(): return false
	expression_kind = kind
	expression_time = duration
	reset_idle()
	welcome_duration = 0.0
	return true

func welcome_player(away_seconds: float = 0.0) -> void:
	if Game.resting or PuppyHealth.unwell(Game): return
	if Game.is_puppy() and napping and away_seconds<1800:
		react_to_care("Pet")
	else:
		wake_briefly()
		target = position
		motion_velocity = Vector2.ZERO
		reaction_time = 0
		pending_decor_action = ""
		trick_command = ""
		put_toy_down()
		welcome_hops = 3 if away_seconds>=7200 else (2 if away_seconds>=1800 else 1)
		welcome_ball = home_interactions and away_seconds>=1800 and Game.fetches>0 and Game.breed=="Shiba Inu" and not Game.reduce_motion
		var duration = (2.3 if welcome_ball else 1.2)+welcome_hops*0.6
		begin_expression("Greet",duration)
		welcome_duration = duration
		decision = duration+randf_range(24,48)
		mood = "So happy you're back!" if away_seconds>=1800 else "Happy to see you"

const CLUB_HOP_SECONDS=.75
func show_expression() -> void:
	if expression_kind=="Club hop":
		var phase=clampf(1.0-expression_time/CLUB_HOP_SECONDS,0,1)
		if Game.reduce_motion or not Game.can_explore():
			set_pose(Game.resting,true)
			sprite.position=Vector2.ZERO
			return
		var frame=mini(int(phase*4),3)
		if Game.breed=="Shiba Inu": show_contact_frame(frame,pose_height())
		else: show_run_frame("toward",frame,pose_height())
		var flight=clampf((phase-.25)/.50,0,1)
		sprite.position.y=-pose_height()*.14*sin(PI*flight)
		reaction_icon.hide()
		return
	if expression_kind=="Watch Ben":
		show_reaction_pose("Tilt")
		sprite.flip_h=true
		return
	if expression_kind=="Offer ball":
		show_contact_frame(7,pose_height())
		reaction_icon.hide()
		return
	if expression_kind=="Ball memory":
		if Game.breed=="Shiba Inu": show_quiet_frame(0)
		else: set_pose(true)
		return
	if expression_kind=="Found parcel":
		if Game.breed=="Shiba Inu":
			set_pose(false,true)
			if not Game.reduce_motion:
				var beat=clampf((2.3-expression_time)/.78,0,1)
				apply_tail_wag(pow(sin(beat*PI*2),2),true)
		else: draw_trick_frame("Sit",2)
		return
	if expression_kind=="Yawn":
		var left=sprite.flip_h
		if home_idle and expression_time<.73 and not Game.reduce_motion:
			if expression_time>.24: show_reaction_pose("Stretch")
			else: set_pose(false)
		else:
			show_quiet_frame(1 if expression_time>.99 and not Game.reduce_motion else 0)
		sprite.flip_h=left
		return
	if expression_kind=="ToyNap":
		set_pose(true)
		sprite.position=Vector2.ZERO
		sprite.rotation=0
		reaction_icon.hide()
		return
	if welcome_duration>0 and not Game.reduce_motion:
		var elapsed = welcome_duration-expression_time-0.2
		if welcome_ball and elapsed>=welcome_hops*.6:
			sprite.position=Vector2.ZERO
			sprite.rotation=0
			show_contact_frame(7,pose_height())
			reaction_icon.visible=false
			return
		if elapsed >= 0 and elapsed < welcome_hops*0.6:
			var phase = fmod(elapsed,0.6)/0.6
			var height = pose_height()
			var lift = minf(18.0,height*0.075)
			if home_interactions:
				height = minf(height,maxf(1.0,position.y-home_headroom-lift))
			sprite.flip_h = false
			sprite.rotation = 0
			# Gather, push off, reach forward, then plant the paws before the next bound.
			if Game.breed=="Shiba Inu":
				show_contact_frame(int(phase*4),height)
			else:
				show_run_frame("toward",int(phase*4),height)
			var flight = clampf((phase-0.25)/0.55,0,1)
			sprite.position = Vector2(0,-lift*4*flight*(1-flight))
			reaction_icon.visible = false
			return
	show_reaction_pose(expression_kind)

func sniff_height_ratio() -> float:
	return .95 if Game.breed=="Shiba Inu" else .68

func sniff_offset() -> Vector2:
	var frame=MomentArt.dog(Game.breed,"Sniff",outfit_equipped()).get_size()
	var factor=minf(available_sprite_width()/frame.x,pose_height()*sniff_height_ratio()/frame.y)
	return (SNIFF_MUZZLES[Game.breed]-Vector2(.5,1))*frame*factor

func show_reaction_pose(pose: String) -> void:
	var dressed = outfit_equipped()
	sprite.texture = MomentArt.dog(Game.breed,pose,dressed)
	sprite.region_enabled = false
	visible_size = sprite.texture.get_size()
	sprite.offset = Vector2(0,-sprite.texture.get_height()*0.5)
	sprite.material = style_material if dressed else sleep_material
	if dressed:
		var accessory = preview_accessory if not preview_accessory.is_empty() else Game.life.accessory
		style_material.set_shader_parameter("recolor",true)
		style_material.set_shader_parameter("bandana",Goods.ITEMS[accessory].color)
		style_material.set_shader_parameter("sleeping_cutout",false)
	var height = pose_height()
	# The Shiba's curled tail stays at the same height as its head lowers.
	# Other breeds use their original, differently cropped meal poses.
	if pose in ["Sniff","Bow"]:
		var ratio=sniff_height_ratio() if pose=="Sniff" else (.95 if Game.breed=="Shiba Inu" or illustrated_pose=="Bow" else .82)
		base_scale = height*ratio/visible_size.y
	else:
		base_scale = height/Art.expression_texture(Game.breed,"Tilt",dressed).get_height()
	sprite.scale = Vector2.ONE*base_scale
	fit_screen_width()
	sprite.position = Vector2.ZERO
	sprite.rotation = 0
	sprite.flip_h = false
	reaction_icon.visible = false

func show_meal_reaction() -> void:
	var elapsed = reaction_duration-reaction_time
	var eating = elapsed>=FIRST_BITE and reaction_time>=0.45
	var at_bowl=home_interactions and Game.life.bowl
	if Game.breed=="Shiba Inu":
		if at_bowl:
			sprite.flip_h=bowl_bounds().get_center().x<position.x
		var frame=3
		# Frames 0–2 are footsteps. Once at the bowl, keep all four paws planted.
		if not at_bowl and elapsed<FIRST_BITE and not Game.reduce_motion:
			frame=clampi(floori(4.0*elapsed/FIRST_BITE),0,3)
		show_meal_step(frame)
		lick.hide()
		lapping=reaction_time>=.88
		var cycle=fposmod(elapsed-FIRST_BITE,.56)/.34 if lapping else (.88-reaction_time)/.43
		var dip=0.0
		if eating and lapping and not Game.reduce_motion:
			var beat=clampf((elapsed-FIRST_BITE)/.56,0,3)
			dip=.5-.5*cos(TAU*beat)
			apply_tail_wag(.32*sin(PI*beat/3.0),false)
			wag_material.set_shader_parameter("meal_dip",dip)
		if eating and cycle>0 and cycle<1 and not Game.reduce_motion:
			lick_progress=sin(PI*cycle)
			var lip=Vector2(307,244)-MEAL_REGION.position
			# The head turns about the neck, 60% across and 49% down the frame.
			var neck=visible_size*Vector2(.60,.49)
			lip=neck+(lip-neck).rotated(.075*dip)+Vector2(10*dip,0)
			if sprite.flip_h: lip.x=visible_size.x-lip.x
			lick.position=sprite.get_rect().position+lip
			lick.scale.x=-1.0 if sprite.flip_h else 1.0
			lick.show()
			lick.queue_redraw()
	else:
		show_reaction_pose("Sniff" if eating else ("Greet" if elapsed<FIRST_BITE else "Tilt"))
		if at_bowl and reaction_time>=.45:
			sprite.flip_h=bowl_bounds().get_center().x<position.x
		if eating and not Game.reduce_motion:
			var bite=sin((elapsed-FIRST_BITE)/(reaction_duration-1.1)*TAU)
			sprite.scale.y*=1.0-.055*bite*bite
	reaction_icon.visible = elapsed>=FIRST_BITE
	reaction_icon.position = Vector2(0,-visible_size.y*base_scale-22)
	reaction_icon.modulate.a = smoothstep(FIRST_BITE,FIRST_BITE+.26,elapsed)*smoothstep(0,.5,reaction_time)

func draw_nose_lick() -> void:
	# Follow the lip around the near side of the inked nose, then retract.
	var tip=(Vector2(7,14) if lapping else Vector2(19,-17))*lick_progress
	var points=PackedVector2Array()
	for i in 9:
		var t=i/8.0
		points.append(Vector2.ZERO.bezier_interpolate(Vector2(9,3)*lick_progress,tip+Vector2(5,8)*lick_progress,tip,t))
	for stroke in [[Color("804e42"),7.0],[Color("e7938b"),4.8]]:
		lick.draw_polyline(points,stroke[0],stroke[1],true)
		lick.draw_circle(tip,stroke[1]*.5,stroke[0],true,-1,true)

func bowl_bounds() -> Rect2:
	return feeding_barrier if feeding_barrier.has_area() else IslandLife.bowl_barrier(Game)

func waiting_for_bite() -> bool:
	return pending_decor_action=="Feed" or (reaction_kind=="Feed" and reaction_time>0 and reaction_duration-reaction_time<FIRST_BITE)

func meal_approach() -> Vector2:
	var bowl = bowl_bounds()
	var waiting = beside_bowl()
	var reach: float
	var mouth_height: float
	if Game.breed=="Shiba Inu":
		var factor=meal_scale()
		# Lip and front-paw baseline in the registered final feeding frame.
		reach=(313.0-192.0)*factor
		mouth_height=(317.0-246.0)*factor
	else:
		var nose=sniff_offset()
		reach=nose.x
		mouth_height=-nose.y
	var distance=maxf(bowl.size.x*.5+2,bowl.size.x*.22+reach)
	return bowl.get_center()+Vector2(signf(waiting.x-bowl.get_center().x)*distance,mouth_height-bowl.size.y*0.57)

func beside_bowl() -> Vector2:
	return IslandLife.feeding_point(Game) if is_inf(feeding_spot.x) else feeding_spot

func sleep_overlaps_bowl(at: Vector2 = position) -> bool:
	var size_px: Vector2 = Art.dog_pose(Game.breed,true).get_size()
	var footprint = size_px*(sleeping_pose_width()/size_px.x)
	return bowl_bounds().intersects(Rect2(at-Vector2(footprint.x*0.5,footprint.y),footprint))

func ready_for_growth_moment() -> bool:
	return (welcome_duration<=0 or expression_time<=0) and reaction_time<=0 and pending_decor_action.is_empty()

# Eye centers on each tilted-head portrait, measured in the cropped frame.
const PET_EYES = {
	"Puppy":Vector4(.50,.31,.73,.23), "Shiba Inu":Vector4(.612,.269,.784,.197),
	"Golden Retriever":Vector4(.65,.21,.78,.14), "Dachshund":Vector4(.42,.23,.55,.13),
	"Miniature Collie":Vector4(.47,.26,.59,.20), "Beagle":Vector4(.50,.21,.68,.13),
	"Corgi":Vector4(.46,.30,.57,.25), "Toy Poodle":Vector4(.40,.24,.54,.18)
}

func show_pet_blink(elapsed: float) -> void:
	var closed = smoothstep(0.55,0.83,elapsed)*(1.0-smoothstep(0.95,1.24,elapsed))
	if closed<=0:
		pet_material.set_shader_parameter("blink",0.0)
		return
	var frame: AtlasTexture = sprite.texture
	var eyes: Vector4 = PET_EYES[Game.breed]
	if outfit_equipped() and Game.breed=="Beagle": eyes=Vector4(.36,.20,.51,.13)
	var atlas_size = frame.atlas.get_size()
	var left = (frame.region.position+Vector2(eyes.x,eyes.y)*frame.region.size)/atlas_size
	var right = (frame.region.position+Vector2(eyes.z,eyes.w)*frame.region.size)/atlas_size
	var radius = (Vector2(.061,.044) if Game.breed=="Shiba Inu" else Vector2(.072,.065))*frame.region.size/atlas_size
	pet_material.set_shader_parameter("eye_centers",Vector4(left.x,left.y,right.x,right.y))
	pet_material.set_shader_parameter("shiba_lids",Game.breed=="Shiba Inu")
	pet_material.set_shader_parameter("eye_radius",radius)
	pet_material.set_shader_parameter("blink",closed)
	pet_material.set_shader_parameter("recolor",outfit_equipped())
	if outfit_equipped(): pet_material.set_shader_parameter("bandana",style_material.get_shader_parameter("bandana"))
	sprite.material=pet_material

func show_social_reaction() -> void:
	var elapsed = reaction_duration-reaction_time
	if reaction_kind=="Play":
		if Game.breed=="Shiba Inu" and action_item.texture==Goods.picture("Toy"):
			show_contact_frame(retrieve_frame(elapsed,.48,.74,1.05,1.17),pose_height())
		elif Game.breed=="Shiba Inu" and elapsed>=0.85 and elapsed<1.4 and not Game.reduce_motion:
			show_quiet_frame(2)
		else:
			show_reaction_pose("Stretch" if elapsed<0.85 else "Greet")
		return
	show_reaction_pose("Tilt")
	sprite.flip_h = attention_left
	if not Game.reduce_motion:
		var lean = sin(PI*elapsed/reaction_duration)
		sprite.rotation = (-1.0 if attention_left else 1.0)*0.045*lean
	show_pet_blink(elapsed)
	reaction_icon.visible = true
	reaction_icon.position = Vector2(0,-visible_size.y*base_scale-18)
	reaction_icon.modulate.a = minf(1,reaction_time*2)

func cuddly_settle() -> bool:
	return home_interactions and not controlled and reaction_kind=="Care" and reaction_time>0 and reaction_duration-reaction_time>=2.4 and IslandLife.personality(Game)=="Cuddly" and (not Game.life.bowl or not sleep_overlaps_bowl())

func reset_idle() -> void:
	expression_clock = 0
	quiet_remaining = 0
	quiet_pose = ""

func show_quiet_frame(index: int) -> void:
	set_pose(false) # Applies the equipped accessory color and the current size limits.
	sprite.texture = QUIET_ART
	sprite.region_enabled = true
	var frame: Rect2 = QUIET_FRAMES[index]
	if outfit_equipped(): frame.position.y += 512
	sprite.region_rect = frame
	visible_size = frame.size
	sprite.offset = Vector2(0,-frame.size.y*.5)
	# Scale by the standing dog, so lying down actually lowers its head.
	base_scale = pose_height()/410.0
	if home_interactions:
		base_scale = minf(base_scale,maxf(1,position.y-home_headroom)/visible_size.y)
	sprite.scale = Vector2.ONE*base_scale
	fit_screen_width()
	sprite.position = Vector2.ZERO
	sprite.rotation = 0
	reaction_icon.hide()

func show_tail_wag() -> void:
	# Keep the sitting pose and its paw baseline throughout the idle wag.
	set_pose(false,true)
	var progress=clampf(1.0-quiet_remaining/WAG_SECONDS,0,1)
	apply_tail_wag(sin(progress*PI)*(.5-.5*cos(progress*TAU*2.0)),true)

func apply_tail_wag(amount: float, seated: bool) -> void:
	var standing = sprite.texture as AtlasTexture
	if not standing and not sprite.region_enabled: return
	if wag_material==null: wag_material=style_material.duplicate()
	var atlas_size=standing.atlas.get_size() if standing else sprite.texture.get_size()
	var region=standing.region if standing else sprite.region_rect
	wag_material.set_shader_parameter("wag_rect",Vector4(region.position.x/atlas_size.x,region.position.y/atlas_size.y,region.size.x/atlas_size.x,region.size.y/atlas_size.y))
	wag_material.set_shader_parameter("recolor",outfit_equipped())
	wag_material.set_shader_parameter("bandana",style_material.get_shader_parameter("bandana"))
	wag_material.set_shader_parameter("clinic_motion",Vector2.ZERO)
	wag_material.set_shader_parameter("meal_dip",0.0)
	wag_material.set_shader_parameter("seated_wag",seated)
	wag_material.set_shader_parameter("wag_amount",amount)
	sprite.material=wag_material

func show_ear_scratch() -> void:
	if scratch_sheet==null: scratch_sheet=load("res://assets/manga/puppies/shiba_ear_scratch.webp")
	var cell=scratch_sheet.get_size()/Vector2(3,2)
	var beat=clampi(int(SCRATCH_FRAMES.size()-quiet_remaining/SCRATCH_BEAT+.001),0,SCRATCH_FRAMES.size()-1)
	sprite.texture=scratch_sheet
	sprite.region_enabled=true
	sprite.region_rect=Rect2(Vector2(SCRATCH_FRAMES[beat],1 if outfit_equipped() else 0)*cell,cell)
	visible_size=cell
	sprite.offset=Vector2(0,-cell.y*.5)
	base_scale=pose_height()*.87/cell.y
	sprite.scale=Vector2.ONE*base_scale
	fit_screen_width()

func idle_expression(delta: float) -> void:
	if home_idle and awake_remaining<=SETTLE_SECONDS and quiet_pose=="Lie down" and Game.reduce_motion:
		show_quiet_frame(0)
		return
	if Game.reduce_motion or Game.resting or napping or PuppyHealth.unwell(Game) or reaction_time>0 or not pending_decor_action.is_empty() or position.distance_to(target)>1:
		reset_idle()
		return
	if quiet_remaining<=0:
		expression_clock += delta
		if expression_clock<next_idle_delay or (home_idle and awake_remaining<SETTLE_SECONDS+3.2):
			sprite.scale.y *= 1.0+sin(clock*1.45)*.0035
			return
		next_idle_delay = randf_range(9,14) if home_idle else randf_range(20,42)
		expression_clock = 0
		var choices = ["Tilt","Sniff"]
		if home_idle and Game.breed=="Shiba Inu":
			choices = ["Tilt","Ear scratch","Listen"] if last_quiet_pose=="Tail wag" else ["Tail wag"]
			if last_quiet_pose=="Tail wag" and Game.life.bowl and Game.needs.Hunger<45:
				choices=["Dinner"]
			elif last_quiet_pose=="Tail wag" and Game.fetches>0 and Game.needs.Happiness<60:
				choices=["Toy"]
		elif Game.breed=="Shiba Inu":
			choices.append("Lie down")
			if home_interactions: choices.append_array(["Tail wag","Ear scratch"])
		choices.erase(last_quiet_pose)
		quiet_pose = choices.pick_random()
		last_quiet_pose = quiet_pose
		quiet_remaining = randf_range(12,26) if quiet_pose=="Lie down" else randf_range(1.8,3.2)
		if quiet_pose=="Tail wag": quiet_remaining=WAG_SECONDS
		if quiet_pose=="Listen": quiet_remaining=1.35
		if quiet_pose in ["Dinner","Toy"]:
			quiet_remaining=1.65
			var spot=bowl_bounds().get_center() if quiet_pose=="Dinner" else toy_spot
			attention_left=spot.x<position.x if spot.is_finite() else sprite.flip_h
			attention_time=quiet_remaining
			mood="Watching the food bowl" if quiet_pose=="Dinner" else "Hoping for another throw"
		if quiet_pose=="Ear scratch": quiet_remaining=SCRATCH_BEAT*SCRATCH_FRAMES.size()
		yawn_while_settled = quiet_pose=="Lie down" and randf()<.45
	var facing_left = sprite.flip_h
	if quiet_pose=="Lie down":
		if home_idle and quiet_remaining>SETTLE_SECONDS-.38 and quiet_remaining<=SETTLE_SECONDS:
			show_reaction_pose("Bow")
		else:
			show_quiet_frame(1 if yawn_while_settled and quiet_remaining<=3.8 and quiet_remaining>2.5 else 0)
		sprite.scale.y *= 1.0+sin(clock*1.45)*.0035
	elif quiet_pose=="Tail wag":
		show_tail_wag()
	elif quiet_pose=="Listen":
		welcome_listen=quiet_remaining
	elif quiet_pose in ["Dinner","Toy"]:
		set_pose(false,true)
		var t=1.0-quiet_remaining/1.65
		apply_tail_wag(sin(PI*t)*(.5-.5*cos(TAU*2*t)),true)
		wag_material.set_shader_parameter("clinic_motion",Vector2(.022*sin(t*PI),0))
	elif quiet_pose=="Ear scratch":
		show_ear_scratch()
	else:
		show_reaction_pose(quiet_pose)
	sprite.flip_h = facing_left
	quiet_remaining = maxf(0,quiet_remaining-delta)

func _process(delta: float) -> void:
	if Game.paused_at>0: return
	lick.hide()
	_animate(delta)
	if welcome_listen>0:
		welcome_listen=maxf(0,welcome_listen-delta)
		if not Game.reduce_motion and not Game.resting and not PuppyHealth.unwell(Game) and Game.breed=="Shiba Inu" and sprite.texture==Art.sitting_pose(outfit_equipped()):
			var perk=sin(PI*clampf((1.35-welcome_listen)/.95,0,1))
			apply_tail_wag(0,true)
			var glance=sin(PI*welcome_listen/1.35) if attention_time>0 else 0.0
			wag_material.set_shader_parameter("clinic_motion",Vector2(.035*perk,.016*glance))
	update_action_item(delta)
	update_upper_lip()
	attention_time=maxf(0,attention_time-delta)
	if attention_time>0 and not is_contact_pose() and not Game.resting and not napping and move_speed<1 and (reaction_time<=0 or reaction_kind not in ["Feed","Pet","Play"]) and trick_command.is_empty():
		sprite.flip_h=attention_left
		if not Game.reduce_motion: sprite.rotation+=sin(minf(1,attention_time)*PI)*(-0.025 if attention_left else 0.025)
	celebration_time=maxf(0,celebration_time-delta)
	queue_redraw()

func show_action_item(texture: Texture2D, kind: String = "Find", seconds: float = 3.0) -> void:
	if texture==null: return
	action_item.texture=texture
	action_item_kind=kind
	action_item_duration=seconds
	action_item_time=seconds
	if kind in ["Find","Memory"]:
		target=position
		motion_velocity=Vector2.ZERO
		begin_expression("Sniff",0.9)
	update_action_item(0)

func place_brush(elapsed: float) -> void:
	# Trace the crown, then the shoulder and upper back. The bristles are at
	# the lower-left of the brush illustration, away from the raised handle.
	var t=0.0 if Game.reduce_motion else fposmod(elapsed,1.65)/1.65
	var crown=Vector2(.78,.10)
	var back=Vector2(.38,.45)
	var contact: Vector2
	if t<.80:
		# Use a shared tangent behind the ear so the bristles clear the eyes
		# without stopping between the crown and the shoulder.
		var stroke=smoothstep(0,.80,t)*2.0
		var ear=Vector2(.475,.15)
		var tangent=Vector2(-.075,.05)
		if stroke<1.0:
			contact=crown.bezier_interpolate(Vector2(.66,.055),ear-tangent,ear,stroke)
		else:
			contact=ear.bezier_interpolate(ear+tangent,Vector2(.43,.38),back,stroke-1.0)
	else:
		contact=back.bezier_interpolate(Vector2(.29,.02),Vector2(.58,-.13),crown,smoothstep(.80,1,t))
	action_item.flip_h=not sprite.flip_h # Keep the handle on the shoulder side of the face.
	if sprite.flip_h: contact.x=1.0-contact.x
	var rect=sprite.get_rect()
	var fur=to_local(sprite.to_global(rect.position+rect.size*contact))
	var brush_size=action_item.texture.get_size()
	var brush_width=clampf(rect.size.y*sprite.scale.y*.50,48,142)
	action_item.scale=Vector2.ONE*(brush_width/brush_size.x)
	var bristles=Vector2(.73 if action_item.flip_h else .27,.93)
	# Turn at the bristle tips, keeping contact fixed as the wrist lifts.
	action_item.rotation=(1 if sprite.flip_h else -1)*.16*sin(TAU*t)
	action_item.position=fur-((bristles-Vector2(.5,.5))*brush_size*action_item.scale).rotated(action_item.rotation)

func update_action_item(delta: float) -> void:
	if not is_instance_valid(action_item): return
	var invitation=offers_fetch and arrival_frame==7 and location_portrait
	var bringing_ball=expression_kind=="Offer ball" or (welcome_ball and welcome_duration>0 and expression_kind=="Greet")
	var greeting=bringing_ball and expression_time>0 and not Game.reduce_motion and is_contact_pose() and contact_frame==7
	if (invitation or greeting) and not Game.resting:
		action_item_kind="Play"
		action_item.texture=Goods.picture("Toy")
		action_item.visible=true
		action_item.modulate.a=1.0 if invitation else minf(1,expression_time*5)
		action_item.rotation=0
		action_item.position=transform.affine_inverse()*fetch_muzzle()
		action_item.scale=Vector2.ONE*(pose_height()*.21/action_item.texture.get_width())
		return
	var previous=action_item_time
	action_item_time=maxf(0,action_item_time-delta)
	if Game.resting and action_item_kind!="Treat": action_item_time=0
	var elapsed=action_item_duration-action_item_time
	action_item.visible=action_item_time>0 and (action_item_kind!="Find" or elapsed>=.55)
	if not action_item.visible: return
	if action_item_kind in ["Care","Treat","Play"]: reaction_icon.visible=false
	var height=visible_size.y*base_scale
	var width=visible_size.x*base_scale
	var object_size=minf(76,maxf(32,height*.29))
	action_item.scale=Vector2.ONE*(object_size/maxf(1,action_item.texture.get_size().length()))
	action_item.modulate.a=minf(1,action_item_time*3)
	action_item.rotation=0
	action_item.flip_h=false
	match action_item_kind:
		"Care":
			if cuddly_settle():
				action_item.visible=false
				return
			place_brush(elapsed)
		"Treat":
			action_item.position=Vector2(width*.22,-height*.55)
			action_item.scale*=lerpf(.3,1.0,action_item_time/action_item_duration)
		"Play":
			if action_item.texture==Goods.picture("Toy") and is_contact_pose():
				action_item.scale=Vector2.ONE*(pose_height()*.21/action_item.texture.get_width())
				var paw=contact_point(4,PAW_TIP)
				var roll=smoothstep(0,.48,elapsed)
				var start=paw+Vector2((1 if sprite.flip_h else -1)*CONTACT_BOUNDS[4].size.y*base_scale*scale.x*.14,0)
				var ground=start.lerp(paw,roll)
				var bite=contact_point(6,GRIPS[6])
				var rolled=ground.lerp(bite,smoothstep(.48,.74,elapsed))
				var point=rolled if elapsed<.74 else fetch_muzzle()
				action_item.position=transform.affine_inverse()*point
				if not Game.reduce_motion:
					# The paw pushes toward the muzzle, then the seam holds its angle.
					var radius=action_item.texture.get_width()*action_item.scale.x*.5
					action_item.rotation=(rolled.x-start.x)/(scale.x*radius)
			else:
				action_item.position=Vector2(width*.36,-object_size*.4)
		_:
			action_item.position=Vector2(width*.40,-object_size*.35)
			if action_item_kind=="Find" and previous>action_item_duration-1 and action_item_time<=action_item_duration-1: celebrate_success()

func notice_point(point: Vector2) -> void:
	if Game.resting or napping or PuppyHealth.unwell(Game): return
	attention_left=point.x<position.x
	attention_time=1.4
	if not location_portrait and reaction_time<=0 and position.distance_to(target)<1: begin_expression("Tilt",1.4)

func finish_moment() -> void:
	# Finish at the current paw position without replacing an activity's final pose.
	if Game.resting or napping or PuppyHealth.unwell(Game): return
	celebration_time=.9
	welcome_listen=1.35
	queue_redraw()

func celebrate_success() -> void:
	if Game.resting or PuppyHealth.unwell(Game): return
	celebration_time=0.9
	begin_expression("Greet",0.9)
	Sound.play_effect("happy",-27)

func _animate(delta: float) -> void:
	if Game.paused_at > 0:
		return
	sprite.position.x = 0
	if current_breed!=Game.breed or puppy_size!=Game.is_puppy():
		expression_time = 0
		set_breed()
	if dressed_walk != outfit_equipped():
		prepare_walk_frames()
	if location_portrait and arrival_frame>=0 and not Game.resting and (offers_fetch or not Game.reduce_motion) and Game.breed=="Shiba Inu":
		sprite.flip_h=shop_grip or offers_fetch
		show_contact_frame(arrival_frame,pose_height())
		return
	if expression_time>0:
		if Game.resting or PuppyHealth.unwell(Game) or position.distance_to(target)>1:
			expression_time = 0
		else:
			expression_time = maxf(0,expression_time-delta)
			show_expression()
			return
	if fetch_mouth_down:
		var facing_left = sprite.flip_h
		if Game.breed=="Shiba Inu":
			if turning_with_ball: show_turn_pose()
			else: show_contact_frame(pickup_frame,travel_height())
		else:
			show_reaction_pose("Sniff")
		sprite.flip_h = facing_left
		return
	if not illustrated_pose.is_empty() and not Game.resting and not PuppyHealth.unwell(Game):
		show_reaction_pose(illustrated_pose)
		sprite.flip_h=illustrated_face_left
		if illustrated_width > 0:
			base_scale = minf(base_scale,illustrated_width/visible_size.x)
		if illustrated_height > 0:
			base_scale = minf(base_scale,illustrated_height/visible_size.y)
		sprite.scale = Vector2.ONE*base_scale
		return
	if not trick_command.is_empty():
		if current_breed != Game.breed:
			set_breed()
		trick_elapsed += delta
		if trick_elapsed < 3.2 and not Game.resting and not PuppyHealth.unwell(Game):
			show_trick_pose()
			return
		trick_command = ""
		reaction_time = 0
		set_pose(Game.resting)
	if location_portrait:
		if current_breed != Game.breed:
			set_breed()
		clock += delta
		napping = Game.resting
		set_pose(Game.resting,reaction_time<=0)
		reaction_time = maxf(0,reaction_time-delta)
		if reaction_time>0 and reaction_kind=="Feed" and not Game.resting:
			show_meal_reaction()
			return
		if reaction_time>0 and reaction_kind in ["Pet","Play"] and not sleepy_reaction and not Game.resting:
			show_social_reaction()
			return
		reaction_icon.visible = reaction_time > 0
		sprite.position.y = 0
		if reaction_icon.visible:
			reaction_icon.position = Vector2(0,-visible_size.y*base_scale-18) if presentation_style == "Beach" else Vector2(35,-125)
			reaction_icon.modulate.a = minf(1,reaction_time*2)
			sprite.rotation = 0 if Game.reduce_motion else sin(reaction_time*4)*0.015
		else:
			sprite.rotation = 0
		idle_expression(delta)
		return
	if Game.paused_at > 0:
		return
	if Game.resting or PuppyHealth.unwell(Game):
		command_delay = 0
		if pending_decor_action in ["ToyVisit", "ToyReturn", "ToyNap"]:
			target = position
			pending_decor_action = ""
			put_toy_down()
	discovery_time = maxf(0, discovery_time - delta)
	if command_delay > 0:
		command_delay = maxf(0, command_delay-delta)
		return
	if settling_for_rest:
		if not Game.resting:
			settling_for_rest = false
		elif position.distance_to(target)<1:
			move_speed = 0
			motion_velocity = Vector2.ZERO
			curl_elapsed += delta
			if not Game.reduce_motion and curl_elapsed<CURL_DURATION:
				if curl_elapsed<0.72:
					draw_trick_frame("Spin",mini(2,int(curl_elapsed/0.24)))
				else:
					show_reaction_pose("Bow")
				return
			settling_for_rest = false
	if not pending_decor_action.is_empty() and position.distance_to(target) < 2:
		var action = pending_decor_action
		pending_decor_action = ""
		if action == "ToyNap":
			begin_expression("ToyNap",4.0)
			mood="Curled up beside a favorite toy"
			show_expression()
			return
		elif action == "ToyVisit":
			carrying_toy = true
			reaction_icon.texture = Goods.picture(Game.life.toy)
			reaction_icon.scale = Vector2.ONE * (45.0 / reaction_icon.texture.get_width())
			reaction_icon.modulate.a = 1
			target = WalkArea.nearest(walk_area, IslandLife.home_point(Game,"Rest") + Vector2(-45,30))
			pending_decor_action = "ToyReturn"
			decision = 30
		else:
			put_toy_down()
			if action == "ToyReturn":
				mood = "Brought a favorite toy over to share"
				begin_expression("Greet",1.2)
				Sound.play_effect("happy",-25)
			else:
				arriving_at_decor = true
				react_to_care(action)
				arriving_at_decor = false
	clock += delta
	if quiet_remaining<=0 and position.distance_to(target)<=1 and not napping:
		decision -= delta
	if current_breed != Game.breed:
		set_breed()
	var baby = Game.is_puppy()
	var was_napping = napping
	if sleepy_reaction and reaction_time > 0:
		napping = true
	elif home_idle and not controlled and not Game.resting and reaction_time<=0:
		advance_home_nap(delta)
	elif baby and not controlled and not Game.resting and reaction_time <= 0:
		if nap_remaining > 0:
			nap_remaining = maxf(0, nap_remaining - delta)
			napping = nap_remaining > 0
			if not napping:
				awake_remaining = randf_range(8, 12) + Game.growth_fraction() * 30
				decision = randf_range(16,32)
		elif awake_remaining > 0:
			awake_remaining = maxf(0, awake_remaining - delta)
			if awake_remaining == 0:
				nap_remaining = randf_range(55, 85) - Game.growth_fraction() * 35
				napping = true
	else:
		napping = false
	var asleep = not controlled and not settling_for_rest and (Game.resting or napping)
	var settled = (not controlled and not settling_for_rest and reaction_time<=0
		and settle_time<=0 and pending_decor_action.is_empty() and position.distance_to(target)<=1)
	set_pose(asleep,settled)
	if was_napping and not napping and not controlled and reaction_time<=0 and not Game.reduce_motion:
		if begin_expression("Yawn" if Game.breed=="Shiba Inu" and (home_idle or randf()<.5) else "Stretch",1.8):
			show_expression()
			return
	if asleep:
		reset_idle()
		target = position
		move_speed = 0
		motion_velocity = Vector2.ZERO
		mood = "Napping in a cozy little bundle"
		sprite.position.y = 0
		sprite.rotation = 0
		sprite.scale = Vector2.ONE*base_scale if Game.reduce_motion else Vector2(1, 1 + sin(clock * 1.5) * 0.007) * base_scale
		reaction_time = maxf(0, reaction_time - delta)
		reaction_icon.visible = sleepy_reaction and reaction_time > 0
		if reaction_icon.visible:
			reaction_icon.position = Vector2(35, -125 if Game.reduce_motion else -125 - sin(clock * 3) * 5)
			reaction_icon.modulate.a = minf(1, reaction_time * 2)
			sprite.rotation = 0 if Game.reduce_motion else sin(clock * 4) * 0.018
			mood = "A sleepy little nuzzle" if reaction_kind == "Pet" else "A sleepy nibble, then back to dreaming"
		else:
			sleepy_reaction = false
		return
	var finishing_meal = home_interactions and Game.life.bowl and reaction_kind=="Feed" and reaction_time>0 and reaction_time<=delta
	reaction_time = maxf(0, reaction_time - delta)
	if finishing_meal:
		target = beside_bowl()
		awake_remaining = maxf(awake_remaining,8)
		decision = 8
	queue_redraw()
	reaction_icon.visible = reaction_time > 0 or carrying_toy
	if reaction_time > 0 and not controlled and (reaction_kind != "Come" or position.distance_to(target) < 1):
		if reaction_kind!="Care": sprite.flip_h=false
		sprite.rotation = 0
		var bounce = 0.0 if Game.reduce_motion else absf(sin(reaction_time * 7))
		match reaction_kind:
			"Feed":
				var elapsed=reaction_duration-reaction_time
				if elapsed>=FIRST_BITE and elapsed-delta<FIRST_BITE:
					Sound.play_effect("feed",-19)
				show_meal_reaction()
				return
			"Play","Pet":
				show_social_reaction()
				return
			"Care":
				if cuddly_settle():
					set_pose(true)
					sprite.position=Vector2.ZERO
					reaction_icon.visible=false
					mood="Settled close after a gentle brush"
					return
				sprite.position.y = 0
				reaction_icon.position = Vector2(70, -100)
				queue_redraw()
			"Treat":
				sprite.position.y = -bounce * (0.5 if PuppyHealth.unwell(Game) else (4 if IslandLife.personality(Game) == "Playful" else 2))
				sprite.rotation = sin(reaction_time * 5) * 0.025
				reaction_icon.position = Vector2(50, -120 - bounce * 8)
			"Sniff", "Sit", "Stay":
				if reaction_kind=="Sniff" and discovery_time>0 and IslandLife.personality(Game)=="Curious":
					show_reaction_pose("Sniff" if discovery_time>.75 else "Tilt")
					return
				var steadiness = 1.0 - float(Game.life.training.get(reaction_kind,0)) / 5.0
				sprite.position.y = bounce * (2 if reaction_kind == "Sniff" else 2 * steadiness)
				sprite.rotation = sin(reaction_time * 3) * 0.02 * (1.0 if reaction_kind == "Sniff" else steadiness)
				reaction_icon.position = Vector2(65, -90)
			_:
				sprite.position.y = 0
				reaction_icon.position = Vector2(70, -100)
		if reaction_above_head:
			reaction_icon.position = Vector2(0, -visible_size.y * base_scale - 22)
		if Game.reduce_motion:
			sprite.position = Vector2.ZERO
			sprite.rotation = 0
		sprite.scale = Vector2(1 + bounce * 0.025, 1 - bounce * 0.025) * base_scale
		reaction_icon.modulate.a = minf(1, reaction_time * 2)
		return
	sprite.rotation = 0
	if decision <= 0 and not controlled and quiet_remaining<=0 and position.distance_to(target)<=1 and pending_decor_action.is_empty():
		decision = randf_range(95,155) if home_interactions else randf_range(24,55)
		if home_interactions and Game.needs.Hunger>=45 and Game.needs.Energy>=30 and randf() < (0.3 if IslandLife.personality(Game)=="Playful" else 0.12) and begin_toy_visit():
			pass
		elif not baby and Game.needs.Energy < 20:
			target = WalkArea.destination(walk_area,active_barriers(),IslandLife.home_point(Game,"Rest")) if home_interactions else position
			mood = "A little sleepy"
		elif not baby and home_interactions and Game.life.bowl and Game.needs.Hunger < 30:
			target = beside_bowl()
			mood = "Looking for a tasty snack"
		elif not home_interactions and randf()<0.55:
			var reach = 28.0 if baby else 62.0
			target = (position+Vector2(randf_range(-reach,reach),randf_range(-10,10))).clamp(bounds.position,bounds.end)
			mood = "Finding a comfortable spot"
	if advance_walk(delta):
		reset_idle()
		var direction = motion_velocity.normalized()
		if footfall_distance >= stride_length() * 0.5:
			footfall_distance = fmod(footfall_distance, stride_length() * 0.5)
			Sound.play_effect("step", -22)
		settle_time = 0.30 if home_idle and not controlled and not Game.reduce_motion else 0.22
		if absf(direction.x)>0.12 and not (controlled and returning_ball and Game.breed=="Shiba Inu"):
			sprite.flip_h = direction.x < 0
		set_walk_pose()
		if carrying_toy:
			reaction_icon.position=transform.affine_inverse()*fetch_muzzle()
		var phase = stride_distance / stride_length() * TAU
		sprite.position.y = 0 if Game.reduce_motion else -absf(sin(phase)) * 0.7
		sprite.rotation = 0 if Game.reduce_motion else sin(phase) * 0.005
	else:
		move_speed = 0
		motion_velocity = Vector2.ZERO
		sprite.position.y = 0
		sprite.rotation = 0
		settle_time = maxf(0, settle_time - delta)
		if (controlled or settle_time > 0) and not fetch_running:
			if home_idle and not controlled and not Game.reduce_motion and Game.breed=="Shiba Inu":
				var left=sprite.flip_h
				# Turn from profile to three-quarter view before settling.
				draw_trick_frame("Spin",1 if settle_time>.15 else 0)
				base_scale=pose_height()/visible_size.y
				sprite.scale=Vector2.ONE*base_scale
				fit_screen_width()
				sprite.flip_h=left
			else:
				set_walk_pose()
		if not controlled: idle_expression(delta)

func active_barriers() -> Array[Rect2]:
	var result: Array[Rect2] = barriers.duplicate()
	if home_interactions and Game.life.bowl:
		result.append(bowl_bounds())
	if bed_barrier.has_area() and not Game.resting and not settling_for_rest and not napping:
		result.append(bed_barrier)
	return result

func advance_walk(delta: float) -> bool:
	var obstacles = active_barriers()
	var goal = WalkArea.destination(walk_area,obstacles,target)
	if goal!=target: target = goal
	if route_goal!=target or route_barriers!=obstacles or (route_points.is_empty() and position.distance_to(target)>1):
		route_points = WalkArea.route(walk_area,obstacles,position,target)
		route_goal = target
		route_barriers = obstacles.duplicate()
	while not route_points.is_empty() and position.distance_to(route_points[0])<=0.35:
		position = route_points.pop_front()
	if position.distance_to(target)<=1 or route_points.is_empty(): return false
	var waypoint = route_points[0]
	var distance = position.distance_to(waypoint)
	var direction = (waypoint-position).normalized()
	var desired_speed = lerpf(45,100,Game.growth_fraction()) if Game.is_puppy() and not controlled else 150.0
	if fetch_running: desired_speed = 210.0
	if controlled and activity_speed>0: desired_speed=activity_speed
	if not controlled and PuppyHealth.unwell(Game):
		desired_speed *= 0.55
		mood = "Taking it gently while recovering"
	# Velocity eases through starts and reversals; each corner brakes before turning.
	var braking_speed = sqrt(2.0*300.0*distance)
	motion_velocity = motion_velocity.move_toward(direction*minf(desired_speed,braking_speed),delta*420.0)
	var movement = motion_velocity*delta
	if movement.length()>distance and movement.dot(direction)>0: movement = direction*distance
	var next = WalkArea.nearest(walk_area,position+movement)
	if not WalkArea.clear_segment(position,next,obstacles,true):
		next = position+direction*minf(distance,movement.length())
		if not WalkArea.clear_segment(position,next,obstacles,true): return false
	var travelled = position.distance_to(next)
	position = next
	move_speed = motion_velocity.length()
	stride_distance += travelled
	footfall_distance += travelled
	return travelled>0.0001

func prepare_walk_frames() -> void:
	dressed_walk = outfit_equipped()
	walk_texture = Art.walk_sheet(Game.breed,dressed_walk)
	walk_frames.clear()
	var standing: Texture2D=Art.dog_pose(Game.breed,false,dressed_walk)
	widest_travel_ratio=standing.get_size().aspect()
	var walk: Dictionary=(Art.DRESSED_WALK_DATA if dressed_walk else Art.WALK_DATA)[Game.breed]
	for bounds in walk.regions:
		walk_frames.append(Rect2(bounds[0],bounds[1],bounds[2],bounds[3]))
		widest_travel_ratio=maxf(widest_travel_ratio,bounds[2]/float(walk.height))
	for angle in Art.RUN_DATA[Game.breed]["dressed" if dressed_walk else "bare"].values():
		for box in angle.regions:
			widest_travel_ratio=maxf(widest_travel_ratio,box[2]/float(angle.height))
	if Game.breed=="Shiba Inu":
		widest_travel_ratio=maxf(widest_travel_ratio,350.0/TROT_HEIGHT)
		for frame in range(4,CONTACT_BOUNDS.size()):
			widest_travel_ratio=maxf(widest_travel_ratio,CONTACT_BOUNDS[frame].size.x/CONTACT_GROUND_HEIGHT)

func outfit_equipped() -> bool:
	var accessory: String = preview_accessory if not preview_accessory.is_empty() else Game.life.accessory
	return Goods.ITEMS.has(accessory) and Goods.ITEMS[accessory].has("color") and (not preview_accessory.is_empty() or Game.items.get(accessory,0)>0)

func stride_length() -> float:
	return 64.0 if Game.is_puppy() else (84.0 if Game.breed=="Dachshund" else 104.0)

const CONTACT_GROUND_HEIGHT = 294.0

static func retrieve_frame(clock: float, lower: float, bite: float, lift: float, carry: float) -> int:
	if clock<lower: return 4
	if clock<bite: return 5
	if clock<lift: return 6
	if clock<carry: return 5
	return 7

# Both fetch games share the same planted pickup, lift and turn into the return.
func pick_up_ball(ball: Sprite2D, floor_point: Vector2, clock: float, destination: Vector2) -> bool:
	motion_velocity=Vector2.ZERO
	move_speed=0
	if Game.breed!="Shiba Inu":
		Habitat.roll_to(ball,floor_point.lerp(fetch_muzzle(),smoothstep(.25,.60,clock)))
		return clock>=.88
	if clock>=.88 and absf(destination.x-position.x)>1:
		return turn_with_ball(ball,destination.x<position.x,clock-.88)
	pickup_frame=retrieve_frame(clock,.23,.39,.61,.74)
	show_contact_frame(pickup_frame,travel_height())
	if clock<.39:
		var bite=contact_point(6,GRIPS[6])
		var t=clampf(clock/.32,0,1)
		Habitat.roll_to(ball,floor_point.lerp(bite,t*(2.0-t)))
	else:
		ball.position=fetch_muzzle()
	update_upper_lip()
	return clock>=.88

func turn_with_ball(ball: Sprite2D, face_left: bool, clock: float) -> bool:
	# Pass through the front-facing drawing so a mirrored side pose can't
	# teleport a held toy across the dog's whole body.
	pickup_frame=7
	turn_progress=clampf(clock/TURN_TIME,0,1)
	turning_with_ball = (turning_with_ball or sprite.flip_h!=face_left) and turn_progress<1 and not Game.reduce_motion
	if turning_with_ball:
		sprite.flip_h=face_left if turn_progress>=.5 else not face_left
		show_turn_pose()
	else:
		sprite.flip_h=face_left
		show_contact_frame(7,travel_height())
	ball.position=fetch_muzzle()
	update_upper_lip()
	# Hold the lifted drawing briefly before starting a new stride.
	return not turning_with_ball and (Game.reduce_motion or clock>=TURN_TIME+.08)

func show_turn_pose() -> void:
	show_run_frame("toward",0,travel_height())
	sprite.position=Vector2.ZERO
	sprite.rotation=0
	# As the forepaws cross, move the grip toward the centerline and back out.
	var step=sin(PI*turn_progress)
	sprite.offset.x+=(1 if sprite.flip_h else -1)*visible_size.x*.225*step

const TURN_GRIP = Vector2(174,96)

func turn_lip_position() -> Vector2:
	var grip=TURN_GRIP
	if sprite.flip_h: grip.x=visible_size.x-grip.x
	return sprite.get_rect().position+grip

func lower_ball(clock: float) -> void:
	if Game.breed!="Shiba Inu": return
	pickup_frame=5 if clock<.10 and not Game.reduce_motion else 6
	show_contact_frame(pickup_frame,travel_height())
	update_upper_lip()

func show_contact_frame(frame: int, height: float) -> void:
	contact_frame=frame
	var dressed=outfit_equipped()
	sprite.texture=CONTACT_DRESSED if dressed else CONTACT_BARE
	sprite.region_enabled=true
	sprite.region_rect=CONTACT_BOUNDS[frame]
	visible_size=sprite.region_rect.size
	sprite.offset=Vector2(0,-visible_size.y*.5)
	sprite.material=style_material if dressed else sleep_material
	if dressed:
		var accessory=preview_accessory if not preview_accessory.is_empty() else Game.life.accessory
		style_material.set_shader_parameter("bandana",Goods.ITEMS[accessory].color)
		style_material.set_shader_parameter("recolor",true)
		style_material.set_shader_parameter("sleeping_cutout",false)
	base_scale=height/(334.0 if frame<4 else CONTACT_GROUND_HEIGHT)
	sprite.position=Vector2.ZERO
	sprite.rotation=0
	sprite.scale=Vector2.ONE*base_scale
	fit_screen_width()

# All four drawings use the same camera and paw baseline, including the bite.
const MEAL_REGION=Rect2(16,8,352,310)
func meal_scale() -> float:
	return minf(pose_height()/304.0,available_sprite_width()/MEAL_REGION.size.x)

func show_meal_step(frame: int) -> void:
	if meal_steps==null: meal_steps=load("res://assets/manga/puppies/shiba_meal_steps.webp")
	var cell=meal_steps.get_size()/Vector2(4,2)
	sprite.texture=meal_steps
	sprite.region_enabled=true
	sprite.region_rect=Rect2(Vector2(frame,1 if outfit_equipped() else 0)*cell+MEAL_REGION.position,MEAL_REGION.size)
	visible_size=MEAL_REGION.size
	sprite.offset=Vector2(0,-visible_size.y*.5+1)
	sprite.position=Vector2.ZERO
	sprite.rotation=0
	sprite.material=style_material if outfit_equipped() else sleep_material
	if outfit_equipped():
		var accessory=preview_accessory if not preview_accessory.is_empty() else Game.life.accessory
		style_material.set_shader_parameter("bandana",Goods.ITEMS[accessory].color)
		style_material.set_shader_parameter("recolor",true)
	base_scale=meal_scale()
	sprite.scale=Vector2.ONE*base_scale


func set_walk_pose() -> void:
	if pending_decor_action=="Feed" and Game.breed=="Shiba Inu" and not Game.reduce_motion and route_points.size()<=1:
		var remaining=position.distance_to(target)
		if remaining<=meal_stride:
			show_meal_step(clampi(int((1.0-remaining/meal_stride)*4.0),0,3))
			return
	if Game.breed=="Shiba Inu" and (returning_ball or carrying_toy):
		show_contact_frame(8+int(fposmod(stride_distance/stride_length(),1.0)*4),travel_height())
		return
	if fetch_running:
		var direction = motion_velocity.normalized()
		run_view = "toward" if direction.y>0.18 else ("away" if direction.y < -0.18 else "side")
		if returning_ball and run_view=="away": run_view="side"
		if run_view!="side":
			set_run_pose(run_view)
			return
	if Game.breed=="Shiba Inu" and not Game.reduce_motion and (fetch_running or pending_decor_action in ["Feed","Play"]):
		show_trot()
		return
	var frame_index = int(fmod(stride_distance / stride_length(), 1.0) * walk_frames.size())
	sprite.texture = walk_texture
	sprite.region_enabled = true
	sprite.region_rect = walk_frames[frame_index]
	visible_size = sprite.region_rect.size
	sprite.offset.y = -sprite.region_rect.size.y * 0.5
	var data: Dictionary = (Art.DRESSED_WALK_DATA if dressed_walk else Art.WALK_DATA)[Game.breed]
	var anchor: float = data.anchors[frame_index]
	sprite.offset.x = (sprite.region_rect.size.x * 0.5 - anchor) * (-1 if sprite.flip_h else 1)
	base_scale = travel_height() / float(data.height)
	sprite.scale = Vector2.ONE * base_scale
	fit_screen_width()

# Muzzle positions within the side and three-quarter gait frames.
func show_trot() -> void:
	var dressed = outfit_equipped()
	if trot_sheet==null: trot_sheet=load("res://assets/manga/puppies/shiba_trot.webp")
	var phase = int(fposmod(stride_distance/stride_length(),1.0)*8)
	var cell = trot_sheet.get_size()/Vector2(4,4)
	sprite.texture = trot_sheet
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2(phase%4,floori(phase/4.0)+(2 if dressed else 0))*cell,cell)
	visible_size = cell
	sprite.offset = Vector2(0,-cell.y*.5+3)
	base_scale = travel_height()/TROT_HEIGHT
	sprite.material = style_material if dressed else sleep_material
	if dressed:
		var accessory = preview_accessory if not preview_accessory.is_empty() else Game.life.accessory
		style_material.set_shader_parameter("bandana",Goods.ITEMS[accessory].color)
		style_material.set_shader_parameter("recolor",true)
	sprite.scale = Vector2.ONE*base_scale
	fit_screen_width()

var trot_sheet: Texture2D

const FETCH_MUZZLES = {
	"Puppy":Vector4(.89,.47,.76,.56), "Shiba Inu":Vector4(.91,.34,.79,.46),
	"Golden Retriever":Vector4(.92,.35,.81,.47), "Dachshund":Vector4(.90,.37,.89,.52),
	"Miniature Collie":Vector4(.92,.34,.83,.45), "Beagle":Vector4(.87,.35,.85,.43),
	"Corgi":Vector4(.92,.46,.85,.53), "Toy Poodle":Vector4(.92,.40,.84,.48)
}
const SNIFF_MUZZLES = {
	"Puppy":Vector2(.81,.92), "Shiba Inu":Vector2(.86,.88), "Golden Retriever":Vector2(.85,.88),
	"Dachshund":Vector2(.77,.94), "Miniature Collie":Vector2(.74,.95), "Beagle":Vector2(.69,.94),
	"Corgi":Vector2(.67,.95), "Toy Poodle":Vector2(.65,.94)
}

func is_contact_pose() -> bool:
	return sprite.texture==CONTACT_BARE or sprite.texture==CONTACT_DRESSED

const PAW_TIP=Vector2(300,657)

static func contact_offset(frame: int, sheet_point: Vector2) -> Vector2:
	var box: Rect2=CONTACT_BOUNDS[frame]
	return sheet_point-box.position-Vector2(box.size.x*.5,box.size.y)

func contact_point(frame: int, sheet_point: Vector2) -> Vector2:
	var p=contact_offset(frame,sheet_point)
	if sprite.flip_h: p.x=-p.x
	return transform*(sprite.transform*p)

func update_upper_lip() -> void:
	if illustrated_pose=="Tug" and Game.breed=="Shiba Inu" and sprite.texture==Art.expression_texture(Game.breed,"Tug",outfit_equipped()):
		var pose=sprite.texture as AtlasTexture
		var grip=Art.tug_mouth(Game.breed,outfit_equipped())
		upper_lip.visible=true
		upper_lip.scale=Vector2.ONE
		upper_lip.position=sprite.get_rect().position+grip
		upper_lip.texture=pose.atlas
		upper_lip.material=sprite.material
		upper_lip.polygon=PackedVector2Array([Vector2(-30,-48),Vector2(24,-48),Vector2(24,-30),Vector2(12,-21),Vector2(-2,-19),Vector2(-15,-23),Vector2(-30,-34)])
		upper_lip.uv=Transform2D(0,pose.region.position+grip)*upper_lip.polygon
		lip_frame=-1
		return
	var playing=action_item.visible and action_item_kind=="Play" and action_item.texture==Goods.picture("Toy")
	upper_lip.visible=turning_with_ball or (is_contact_pose() and contact_frame>=5 and (returning_ball or fetch_mouth_down or carrying_toy or playing or shop_grip))
	if not upper_lip.visible: return
	upper_lip.scale=Vector2(-1 if sprite.flip_h else 1,1)
	if turning_with_ball:
		upper_lip.position=turn_lip_position()
		upper_lip.texture=sprite.texture
		upper_lip.material=sprite.material
		upper_lip.polygon=PackedVector2Array([Vector2(-23,-26),Vector2(23,-26),Vector2(23,-14),Vector2(8,-8),Vector2(-6,-8),Vector2(-23,-14)])
		upper_lip.uv=Transform2D(0,sprite.region_rect.position+TURN_GRIP)*upper_lip.polygon
		lip_frame=-1
		return
	upper_lip.position=contact_offset(contact_frame,GRIPS[contact_frame])*upper_lip.scale
	if lip_frame==contact_frame and upper_lip.texture==sprite.texture: return
	lip_frame=contact_frame
	# Trace the jaw on the original sheet so the ball tucks under the muzzle.
	var bite: Vector2=GRIPS[contact_frame]
	var edge=PackedVector2Array([Vector2(-30,-35),Vector2(30,-35),Vector2(30,-21),Vector2(7,-11),Vector2(-4,-9),Vector2(-19,-11),Vector2(-30,-16)])
	if contact_frame==6:
		edge=PackedVector2Array([Vector2(-42,-50),Vector2(42,-50),Vector2(42,-20),Vector2(13,-5),Vector2(2,-6),Vector2(-9,-12),Vector2(-18,-22)])
	elif contact_frame==7:
		edge=PackedVector2Array([Vector2(-48,-50),Vector2(38,-50),Vector2(38,-36),Vector2(18,-17),Vector2(5,-10),Vector2(-7,-11),Vector2(-22,-15),Vector2(-48,-28)])
	upper_lip.texture=sprite.texture
	upper_lip.material=sprite.material
	upper_lip.polygon=edge
	upper_lip.uv=Transform2D(0,bite)*edge

func fetch_muzzle() -> Vector2:
	if turning_with_ball:
		return transform*(sprite.transform*turn_lip_position())
	if is_contact_pose(): return contact_point(contact_frame,GRIPS[contact_frame])
	var points: Vector4 = FETCH_MUZZLES[Game.breed]
	var uv = Vector2(points.x,points.y) if run_view=="side" else Vector2(points.z,points.w)
	if fetch_mouth_down: uv = SNIFF_MUZZLES[Game.breed]
	if sprite.flip_h: uv.x = 1.0-uv.x
	var rect = sprite.get_rect()
	return transform*(sprite.transform*(rect.position+rect.size*uv))

func set_run_pose(angle: String) -> void:
	var frame = int(fmod(stride_distance/stride_length(),1.0)*4)
	show_run_frame(angle,frame,travel_height())

func show_run_frame(angle: String, frame: int, height: float) -> void:
	var dressed = outfit_equipped()
	var data: Dictionary = Art.RUN_DATA[Game.breed]["dressed" if dressed else "bare"][angle]
	var box: Array = data.regions[frame]
	sprite.texture = Art.run_sheet(Game.breed)
	sprite.region_enabled = true
	sprite.region_rect = Rect2(box[0],box[1],box[2],box[3])
	visible_size = sprite.region_rect.size
	sprite.offset = Vector2((box[2]*0.5-float(data.anchors[frame]))*(-1 if sprite.flip_h else 1),-box[3]*0.5)
	sprite.material = style_material if dressed else sleep_material
	if dressed:
		var accessory = preview_accessory if not preview_accessory.is_empty() else Game.life.accessory
		style_material.set_shader_parameter("recolor",true)
		style_material.set_shader_parameter("bandana",Goods.ITEMS[accessory].color)
	base_scale = height/float(data.height)
	sprite.scale = Vector2.ONE*base_scale
	fit_screen_width()

func react_to_care(kind: String, item_picture: Texture2D = null) -> void:
	if controlled and not location_portrait:
		return
	# The previous trick must not keep control of the pose or end the new action.
	trick_command = ""
	action_item_time=0
	if is_instance_valid(action_item): action_item.visible=false
	expression_time = 0
	reset_idle()
	welcome_duration = 0.0
	command_delay = 0
	if not arriving_at_decor:
		pending_decor_action = ""
		put_toy_down()
	if home_interactions and not arriving_at_decor and ((kind == "Feed" and Game.life.bowl) or (kind == "Play" and Game.items.get(Game.life.toy, 0) > 0)):
		var point = meal_approach() if kind=="Feed" else (toy_spot if toy_spot.is_finite() else IslandLife.home_point(Game,kind))
		var destination = WalkArea.destination(walk_area,active_barriers(),point)
		if position.distance_to(destination) > 2:
			wake_briefly()
			awake_remaining = maxf(awake_remaining, 30)
			target = destination
			if kind=="Feed": meal_stride=minf(stride_length(),position.distance_to(destination))
			pending_decor_action = kind
			reaction_time = 0
			decision = 30
			if kind=="Feed": mood = "Dinner! Hurrying over for a tasty bowl"
			return
	if kind == "Rest":
		settling_for_rest = false
		var has_bed = Game.items.get(Game.life.bed, 0) > 0
		if home_interactions and Game.resting:
			var rest_point = position
			if has_bed:
				rest_point = IslandLife.home_point(Game,"Rest")
			elif Game.life.bowl and sleep_overlaps_bowl():
				rest_point = beside_bowl()
			target = WalkArea.nearest(walk_area,rest_point)
			curl_elapsed = 0
			settling_for_rest = true
			wake_briefly()
			reaction_time = 0
			decision = 20
			return
	sleepy_reaction = kind in ["Pet", "Treat"] and ((Game.is_puppy() and napping) or Game.resting)
	if not sleepy_reaction:
		wake_briefly()
	reaction_kind = kind
	if kind in ["Paw","Spin","Bow","Roll Over"]:
		trick_command = kind
		trick_elapsed = 0
		if kind=="Paw": offer_other_paw = not offer_other_paw
	reaction_duration = 3.2 if kind == "Feed" else (3.0 if kind == "Care" else 2.4)
	if kind=="Care" and home_interactions and IslandLife.personality(Game)=="Cuddly":
		reaction_duration=4.2
	if kind == "Pet" and IslandLife.personality(Game) == "Cuddly":
		reaction_duration = 3.5
	reaction_time = reaction_duration
	decision = randf_range(24,48)
	target = position
	var icon_name: String = {"Feed":"heart", "Pet": "heart", "Treat": "treat", "Sniff": "shell", "Sit": "training_treat", "Stay":"training_treat", "Come": "heart", "Paw":"training_treat", "Spin":"training_treat", "Bow":"training_treat", "Roll Over":"training_treat"}.get(kind, kind.to_lower())
	if kind == "Treat" and Game.last_food == IslandLife.favorite(Game, "Food"):
		icon_name = "heart"
	if kind == "Play" and Game.life.toy == IslandLife.favorite(Game, "Toys") and Game.items.get(Game.life.toy, 0) > 0:
		icon_name = "heart"
	reaction_icon.texture = item_picture if item_picture!=null else load("res://assets/manga/ui/" + icon_name + ".svg")
	if kind == "Play" and icon_name != "heart" and Game.items.get(Game.life.toy, 0) > 0:
		reaction_icon.texture = Goods.picture(Game.life.toy)
	reaction_icon.scale = Vector2.ONE * (58.0 / reaction_icon.texture.get_width())
	if kind=="Care":
		show_action_item(load("res://assets/manga/goods/grooming_brush.webp"),kind,reaction_duration)
	elif kind=="Treat":
		show_action_item(Goods.picture(Game.last_food if Goods.ITEMS.has(Game.last_food) else "Treat"),kind,reaction_duration)
	elif kind=="Play":
		var toy: String=Game.life.toy if Game.items.get(Game.life.toy,0)>0 else "Toy"
		show_action_item(Goods.picture(toy),kind,reaction_duration)
	mood = {"Feed": "Enjoying a tasty snack", "Play": "Wiggling with excitement", "Care": "Feeling fresh and loved", "Rest": "Settling in for a nap", "Pet": "Leaning into a gentle pat", "Treat": "Savoring a little reward", "Sniff": "Sniffing the salty breeze", "Sit": "Trying a patient little sit"}.get(kind, "Enjoying island life")
	if kind in IslandLife.COMMANDS:
		var level = int(Game.life.training.get(kind,0))
		command_delay = float(5-level) * 0.10
		reaction_duration = 2.4 + level * 0.25
		reaction_time = reaction_duration
		mood = ("Confident " if level == 5 else "Practicing ") + kind.to_lower()
	if kind == "Come":
		mood = "Coming when you call"
		target = WalkArea.nearest(walk_area, position + Vector2(55 + int(Game.life.training.Come) * 10, 0))
	if kind == "Rest" and not Game.resting:
		mood = "Ready for a new adventure"

func _draw() -> void:
	if celebration_time>0:
		var rise=0.0 if Game.reduce_motion else (0.9-celebration_time)*12
		var height=visible_size.y*base_scale
		var color=Color(1,1,1,minf(1,celebration_time*3))
		draw_texture_rect(preload("res://assets/manga/ui/heart.svg"),Rect2(Vector2(-12,-height-30-rise),Vector2(24,24)),false,color)
	if discovery_time > 0 and IslandLife.personality(Game) == "Curious":
		for i in 3:
			draw_circle(Vector2(40+i*14,-12-i*9),3,Color(0.4,0.8,0.7,minf(1,discovery_time)))
	if cuddly_settle() and not Game.reduce_motion:
		# A single pair of manga motion marks at the tail, then quiet again.
		if reaction_time>.83 and reaction_time<1.12:
			var tail=Vector2(-visible_size.x*.40,-visible_size.y*.30)*base_scale
			draw_arc(tail,12,PI,PI*1.43,12,UI.INK,2,true)
			draw_arc(tail,18,PI,PI*1.37,12,UI.INK,2,true)
	elif reaction_time > 0 and reaction_kind == "Care" and not controlled and not Game.reduce_motion:
		for i in 5:
			var rise = fmod(reaction_duration - reaction_time + i * 0.35, 1.8)
			var point = Vector2(-55 + i * 27, -25 - rise * 65)
			draw_circle(point, 4 + i % 3, Color(0.7, 0.9, 1, minf(0.8, reaction_time)), false, 2)

func react_to_discovery() -> void:
	discovery_time = 1.8
	mood = {"Curious":"Investigating a new island find", "Cuddly":"Sharing a little discovery with you", "Playful":"Excited about a new treasure"}[IslandLife.personality(Game)]
	if not controlled and not Game.resting:
		react_to_care("Sniff" if IslandLife.personality(Game) == "Curious" else "Pet")
	elif not Game.resting:
		begin_expression("Sniff",1.3)

func put_toy_down() -> void:
	if carrying_toy:
		carrying_toy=false
		toy_delivered.emit(position+Vector2(-1 if sprite.flip_h else 1,0)*visible_size.x*base_scale*.35)

func begin_toy_visit() -> bool:
	if not home_interactions or controlled or not Game.can_explore() or Game.items.get(Game.life.toy,0) <= 0 or not pending_decor_action.is_empty():
		return false
	wake_briefly()
	awake_remaining = maxf(awake_remaining,30)
	reaction_time = 0
	target = WalkArea.nearest(walk_area,toy_spot if toy_spot.is_finite() else IslandLife.home_point(Game,"Play"))
	pending_decor_action = "ToyVisit"
	decision = 30
	mood = "Fetching a toy to share"
	if Game.needs.Energy<45:
		var space=minf(screen_width_limit*.5,100.0)
		var left=WalkArea.destination(walk_area,active_barriers(),target-Vector2(space,0))
		var right=WalkArea.destination(walk_area,active_barriers(),target+Vector2(space,0))
		target=left if left.distance_to(target)>right.distance_to(target) else right
		pending_decor_action="ToyNap"
		mood="Finding a cozy spot beside a favorite toy"
	return true

func show_trick_pose() -> void:
	var phase = trick_elapsed / 3.2
	var raised_paw = 2 if offer_other_paw else 1
	var order = [0,raised_paw,raised_paw,0] if trick_command == "Paw" else ([0,1,2,0] if trick_command == "Spin" else [0,1,2])
	var index: int = order[mini(order.size()-1,int(phase*order.size()))]
	if Game.reduce_motion:
		index = raised_paw if trick_command=="Paw" else 1
	draw_trick_frame(trick_command,index)
	if trick_command=="Paw": sprite.flip_h=illustrated_face_left

func draw_trick_frame(command: String,index: int) -> void:
	var frames = Art.trick_frames(Game.breed,command,outfit_equipped())
	if frames.is_empty():
		set_pose(false)
		return
	set_pose(false)
	if sprite.material == null:
		sprite.material = sleep_material
	sprite.texture = Art.trick_sheet(Game.breed,outfit_equipped())
	sprite.region_enabled = true
	sprite.region_rect = frames[index]
	sprite.offset = Vector2(0,-frames[index].size.y*0.5)
	sprite.flip_h = false
	sprite.position.y = 0
	sprite.rotation = 0
	var height = pose_height()
	visible_size = frames[index].size
	base_scale = height/float((Art.DRESSED_TRICK_DATA if outfit_equipped() else Art.TRICK_DATA)[Game.breed].height)
	sprite.scale = Vector2.ONE*base_scale
	fit_screen_width()
	reaction_icon.visible = false
