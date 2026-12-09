extends Control

var player: PuppyActor
var dogs: Array[Sprite2D] = []
var clock = 0.0
var friendly_pose = false
var found_toy: Sprite2D

func _ready() -> void:
	name="ClubNeighbors"
	z_index=-1
	set_meta("screen_layout_manual",true)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var ink: ShaderMaterial=UI.art_cutout().duplicate()
	ink.set_shader_parameter("small_sprite",true)
	var friend=IslandAdventure.familiar_friend(Game)
	for buddy in ["Milo","Pippin"]:
		var dog=Sprite2D.new()
		dog.name=buddy
		var breed: String=IslandAdventure.BUDDIES[buddy].breed
		dog.set_meta("breed",breed)
		dog.texture=Art.dog_pose(breed)
		if friend==buddy or (buddy=="Milo" and Game.life.moments.shell):
			dog.texture=MomentArt.dog(breed,"Bow")
		dog.add_to_group("island_lighting")
		dog.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		dog.material=ink
		add_child(dog)
		dogs.append(dog)
	if Game.life.surprises.found_toy:
		found_toy=Sprite2D.new()
		found_toy.texture=Goods.picture("Toy")
		found_toy.material=UI.art_cutout()
		found_toy.scale=Vector2.ONE*(35.0/found_toy.texture.get_width())
		add_child(found_toy)
	resized.connect(arrange.call_deferred)
	arrange.call_deferred()

func arrange() -> void:
	if not is_instance_valid(player) or size.x<=0: return
	var safe=UI.safe_insets(24)
	var right=size.x-safe.right-BeachStyle.column_width(size,safe)-12
	var lane=(right-safe.left)*.5
	var standing_height=player.pose_height()*player.get_global_transform().get_scale().y/get_global_transform().get_scale().y
	var floor_y=size.y*(.765 if size.y>size.x else .75)
	if is_instance_valid(found_toy): found_toy.position=Vector2(safe.left+lane,floor_y+12)
	for i in dogs.size():
		var dog=dogs[i]
		var natural=Art.dog_pose(dog.get_meta("breed")).get_size()
		var height=standing_height*(.89 if i==0 else .98)
		if size.y>size.x:
			height=minf(height,floor_y-BeachStyle.resident_floor("Puppy Club",size)-16)
		# A play bow widens the silhouette and lowers the head. Keep its paws planted.
		var current=dog.texture.get_size()
		var factor=minf(height/current.y,minf(height*natural.aspect()*1.14,lane-12)/current.x)
		dog.scale=Vector2.ONE*factor
		dog.offset=Vector2(0,-current.y*.5)
		dog.position=Vector2(safe.left+lane*(i+.5),floor_y)

func _process(delta: float) -> void:
	if Game.paused_at>0 or Game.reduce_motion or not Game.is_processing(): return
	clock+=delta
	if clock>=12:
		clock=0
		friendly_pose=not friendly_pose
		for dog in dogs:
			var breed=dog.get_meta("breed")
			dog.texture=Art.expression_texture(breed,"Tilt") if friendly_pose else Art.dog_pose(breed)
		arrange()
