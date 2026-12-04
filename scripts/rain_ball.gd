extends TextureButton

var host: Control
var room: Habitat
var dog: PuppyActor
var delivered := false
var elapsed := 0.0
var delivery_point: Vector2
var drop_point: Vector2

func _ready() -> void:
	name = "RainBall"
	room = get_parent()
	dog = room.puppy
	texture_normal = Goods.picture("Toy")
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	material = UI.art_cutout()
	accessibility_name = "Roll the ball with "+Game.puppy_name
	tooltip_text = accessibility_name
	disabled = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ahead = Vector2(30 if dog.position.x<dog.bounds.get_center().x else -30,18)
	delivery_point = WalkArea.destination(dog.walk_area,dog.active_barriers(),dog.position+ahead)
	dog.target = delivery_point
	dog.returning_ball = true
	dog.expression_time = 0
	dog.awake_remaining = maxf(dog.awake_remaining,18.0)
	dog.decision = 18
	Game.care_performed.connect(cancel_for_care)
	pressed.connect(join)
	update_ball(dog.fetch_muzzle())

func update_ball(point: Vector2) -> void:
	var diameter = clampf(dog.pose_height()*room.world.scale.x*.28,50,78)
	size = Vector2.ONE*diameter
	position = room.world.position+point*room.world.scale-size*.5
	position.x = clampf(position.x,0,maxf(0,room.size.x-size.x))

func can_play() -> bool:
	return host.page=="Home" and host.habitat==room and IslandWeather.current()=="Light rain" and IslandMoments.block_reason(Game,"Home").is_empty() and not host.has_open_overlay() and not is_instance_valid(host.notice_overlay) and Game.paused_at<=0 and not dog.napping

func _process(delta: float) -> void:
	if is_queued_for_deletion(): return
	if not can_play():
		queue_free()
		return
	elapsed += delta
	if delivered:
		update_ball(drop_point)
		if not Game.reduce_motion:
			modulate.a = clampf(10.0-elapsed,0.0,1.0)
		if elapsed>=10:
			dog.decision = 3
			queue_free()
		return
	update_ball(dog.fetch_muzzle())
	if dog.position.distance_to(delivery_point)>2:
		if elapsed>=5: queue_free()
		return
	dog.returning_ball = false
	var side = -1 if dog.sprite.flip_h else 1
	drop_point = dog.position+Vector2(side*dog.pose_height()*.43,-size.y/(2*room.world.scale.y))
	update_ball(drop_point)
	dog.begin_expression("Tilt",2.2)
	dog.decision = 10
	delivered = true
	Game.life.moments.rain_ball_day = IslandLife.today()
	Game.save_game()
	elapsed = 0
	disabled = false
	mouse_filter = Control.MOUSE_FILTER_STOP

func join() -> void:
	if not delivered or is_queued_for_deletion() or not can_play(): return
	disabled = true
	host.request_page("Moment:Home")
	if host.page=="Moment:Home":
		host.world_host.get_node("IslandMomentView").begin()

func cancel_for_care(_kind: String) -> void:
	queue_free()

func _exit_tree() -> void:
	if is_instance_valid(dog):
		dog.returning_ball = false
		if not delivered and dog.target==delivery_point and dog.ready_for_growth_moment():
			dog.decision = 0
