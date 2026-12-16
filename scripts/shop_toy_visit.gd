extends Sprite2D
## The purchased toy is staged on the same floor as June and the player's dog.
signal finished
var host: Control
var resident: ResidentPortrait
var toy: String
var recall := false
var elapsed := 0.0
var dog: PuppyActor

func _ready() -> void:
	name = "ShopToyVisit"
	dog = host.habitat.puppy
	texture = Goods.picture(toy)
	material = UI.art_cutout()
	z_index = 1
	if not recall:
		var sheet=preload("res://assets/manga/characters/june_floor.webp")
		var season_index=["spring","summer","fall","winter"].find(Art.season())
		var cell=sheet.get_size()/Vector2(3,4)
		var poses:Array[Texture2D]=[]
		for column in 3:
			var pose=AtlasTexture.new()
			pose.atlas=sheet
			pose.region=Rect2(Vector2(column,season_index)*cell,cell)
			var side_padding=roundf((cell.y*.50-cell.x)*.5)
			pose.margin=Rect2(side_padding,0,2*side_padding,0)
			pose.filter_clip=true
			poses.append(pose)
		resident.frames=poses
		resident.set_process(false)
		resident.show_frame(2 if Game.reduce_motion else 0)
	process_priority = 2
	hide()

func _process(delta: float) -> void:
	if Game.paused_at > 0 or host.has_open_overlay(): return
	if not is_instance_valid(resident) or not is_instance_valid(dog):
		finish()
		return
	elapsed += delta
	if elapsed >= 3.8:
		finish()
		return
	if resident.size.x < 1: return
	show()
	var height = dog.pose_height() * dog.scale.y
	var diameter = height * (.17 if toy=="Toy" else .26)
	scale = Vector2.ONE * diameter / maxf(texture.get_width(),texture.get_height())
	if not recall:
		var pose=2 if elapsed>=.56 or Game.reduce_motion else (1 if elapsed>=.28 else 0)
		if elapsed>=1.65 and not Game.reduce_motion: pose=0
		if resident.frame_index!=pose: resident.show_frame(pose)
	var hand = resident.get_global_transform()*(resident.size * Vector2(.59,.41))
	var start: Vector2 = get_parent().to_local(hand)
	var floor_point = dog.position + Vector2(-height*.33,-diameter*.48)
	var awake = not Game.resting and not PuppyHealth.unwell(Game) and Game.breed=="Shiba Inu"
	offset=Vector2.ZERO
	if not awake or Game.reduce_motion:
		dog.shop_grip=false
		dog.arrival_frame=-1
		position=floor_point
		return
	dog.shop_grip=true
	# Lower the muzzle, pause to sniff, close the mouth, then lift the actual item.
	var frame=4 if elapsed<.9 else (5 if elapsed<1.13 else (6 if elapsed<2.15 else 7))
	dog.arrival_frame=frame
	dog.show_contact_frame(frame,dog.pose_height())
	dog.sprite.flip_h=true
	var ground_offset=PuppyActor.contact_offset(6,PuppyActor.GRIPS[6])
	ground_offset.x *= -1
	floor_point=dog.transform*(dog.sprite.transform*ground_offset)
	var delivery=smoothstep(.56,1.05,elapsed)
	position=floor_point if recall else start.lerp(floor_point,delivery)
	if toy=="Toy" and not recall:
		rotation=(floor_point.x-start.x)*delivery/diameter
	if elapsed>=1.8:
		position=dog.fetch_muzzle()
		# Hold a rope by its knot and a plush at its ear so the rest hangs below the muzzle.
		var hang={"TugRope":Vector2(-.35,.35),"PlushToy":Vector2(-.16,.33),"Toy":Vector2.ZERO}
		offset=texture.get_size()*Vector2(hang[toy])*smoothstep(1.8,2.15,elapsed)
	dog.update_upper_lip()

func finish() -> void:
	if is_queued_for_deletion(): return
	queue_free()
	finished.emit()

func _exit_tree() -> void:
	if is_instance_valid(dog):
		dog.arrival_frame=-1
		dog.shop_grip=false
		dog.upper_lip.hide()
