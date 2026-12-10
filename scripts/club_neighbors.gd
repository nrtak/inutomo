extends Control

const LAP_SECONDS=10.0
const DASH_SECONDS=2.25
const SECOND_DASH=3.85

var player: PuppyActor
var host: Control
var habitat: Habitat
var dogs: Array[Sprite2D]=[]
var resting_poses: Array[Texture2D]=[]
var clock=0.0
var still=false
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
		var aspect=1.0
		for gait in Art.RUN_DATA[breed].bare.values():
			for box in gait.regions: aspect=maxf(aspect,box[2]/float(gait.height))
		dog.set_meta("run_aspect",aspect)
		var pose=Art.dog_pose(breed)
		dog.set_meta("standing_aspect",pose.get_size().aspect())
		if friend==buddy or (buddy=="Milo" and Game.life.moments.shell):
			pose=MomentArt.dog(breed,"Bow")
		resting_poses.append(pose)
		dog.texture=pose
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
	habitat.conversation_framing_changed.connect(arrange)
	arrange.call_deferred()

func arrange() -> void:
	if not is_instance_valid(player) or not is_instance_valid(habitat) or not is_inside_tree() or size.x<=0: return
	var safe=UI.safe_insets(24)
	var stage=BeachStyle.stage_width(size,safe)
	var floor_y=BeachStyle.resident_floor("Puppy Club",size)+habitat.conversation_drop()
	var height=player.pose_height()*player.global_scale.y/get_global_transform().get_scale().y
	for i in dogs.size():
		# Meet at opposite ends of the rug. One passes in front of Nora while the other goes behind.
		var t=clock-(.45 if i==0 else .83)
		var second=t>=SECOND_DASH
		var progress=clampf((t-(SECOND_DASH if second else 0.0))/DASH_SECONDS,0,1)
		var running=not still and progress>0 and progress<1
		var arc=smoothstep(0,1,progress)
		var angle=PI*(float(i)+float(second)+arc)
		var depth=sin(angle)
		var ground=Vector2(safe.left+stage*(.5-.29*cos(angle)),floor_y+size.y*(.026+.058*depth))
		var breed: String=dogs[i].get_meta("breed")
		var dog=dogs[i]
		var natural_height=height*(.90 if i==0 else .98)
		var dog_height=maxf(1,minf(natural_height,stage*.40/float(dog.get_meta("run_aspect"))))
		var lift=0.0
		if running:
			var heading="toward" if cos(angle)>0 else "away"
			var gait: Dictionary=Art.RUN_DATA[breed].bare[heading]
			var beat=fposmod(arc*(3.0 if i==0 else 2.75),1)
			var frame=mini(int(beat*4),3)
			if second==(i==1) and arc>.32 and arc<.68:
				var hop=(arc-.32)/.36
				frame=mini(int(hop*4),3)
				var flight=clampf((hop-.18)/.64,0,1)
				lift=dog_height*.23*sin(PI*flight)
			var box: Array=gait.regions[frame]
			dog.texture=Art.run_sheet(breed)
			dog.region_enabled=true
			dog.region_rect=Rect2(box[0],box[1],box[2],box[3])
			dog.flip_h=depth<0
			dog.offset=Vector2((box[2]*.5-gait.anchors[frame])*(-1 if dog.flip_h else 1),-box[3]*.5)
			dog.scale=Vector2.ONE*(dog_height/gait.height)
		else:
			dog.texture=resting_poses[i]
			dog.region_enabled=false
			var art=dog.texture.get_size()
			dog.flip_h=cos(angle)<0
			dog.offset=Vector2(0,-art.y*.5)
			var rest_width=minf(stage*.39,natural_height*float(dog.get_meta("standing_aspect"))*1.14)
			dog.scale=Vector2.ONE*minf(dog_height/art.y,rest_width/art.x)
		dog.position=ground
		dog.offset.y-=lift/dog.scale.y
		dog.z_index=2 if ground.y>floor_y else -1
	if is_instance_valid(found_toy): found_toy.position=Vector2(safe.left+stage*.66,floor_y+size.y*.11)

func _process(delta: float) -> void:
	if not is_instance_valid(player) or Game.paused_at>0 or not Game.is_processing() or not is_visible_in_tree(): return
	if is_instance_valid(host) and host.has_open_overlay(): return
	if Game.reduce_motion or not Game.can_explore():
		if not still:
			still=true
			clock=0
			arrange()
		return
	still=false
	var previous=clock
	clock=fposmod(clock+delta,LAP_SECONDS)
	# Our Shiba takes a turn while the two club dogs pause at the ends of the rug.
	if previous<3.0 and clock>=3.0 and player.expression_time<=0 and player.reaction_time<=0:
		player.begin_expression("Club hop",PuppyActor.CLUB_HOP_SECONDS)
	arrange()
