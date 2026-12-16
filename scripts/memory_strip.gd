extends HBoxContainer

var last_scene: TextureRect

# Each panel is composed from island scenery and the dog recorded at the milestone.
func illustrate(kind: String, page: Dictionary) -> void:
	add_theme_constant_override("separation",8)
	var accessory: String=page.get("accessory","")
	var date: String = page.get("day","")
	var picture=Art.dog_pose(page.breed) if accessory.is_empty() else Art.dog_pose(page.breed,false,true)
	match kind:
		"growth":
			panel(Art.HOME,Art.dog_pose(GrowthRoutes.PLAYER_BREED) if page.breed==GrowthRoutes.PLAYER_BREED else Art.dog_pose("Puppy"),"First day home",true)
			panel(Art.HOME,picture,page.breed,false,MomentArt.resident("Nora",date),accessory)
		"buddy":
			panel(Art.background("Puppy Club"),Art.dog_pose(IslandAdventure.BUDDIES[page.buddy].breed),"Hello, "+page.buddy,true)
			last_scene.get_child(0).material=UI.buddy_ink(page.buddy)
			panel(Art.PARK,picture,"Best friends",false,Art.dog_pose(IslandAdventure.BUDDIES[page.buddy].breed),accessory)
			last_scene.get_child(0).material=UI.buddy_ink(page.buddy)
		"spring","summer","fall","winter":
			var host_name: String={"spring":"Ben","summer":"Kai","fall":"Leah","winter":"Ren"}[kind]
			var first: String={"spring":"Park","summer":"Beach","fall":"Vet Clinic","winter":"Keeper’s Cottage"}[kind]
			var party: String={"spring":"Fairground","summer":"Beach","fall":"Park","winter":"Harbor"}[kind]
			var prop: String={"spring":"play","summer":"festival_shell_pink","fall":"training_treat","winter":"lantern"}[kind]
			var wardrobe_date: String={"spring":"2000-04-01","summer":"2000-07-01","fall":"2000-10-01","winter":"2000-12-01"}[kind]
			var portrait=Art.clinic_standing(wardrobe_date) if host_name=="Leah" else Art.floor_work_frames(host_name,wardrobe_date)[0]
			panel(Art.background(first),portrait,"Plans with "+host_name,false)
			var pose: String={"spring":"Greet","summer":"Sniff","fall":"Bow","winter":"Tilt"}[kind]
			var caption: String={"spring":"Leading the pack","summer":"A trail of shells","fall":"Our final bow","winter":"The ferry whistle"}[kind]
			panel(Art.background(party),MomentArt.dog(page.breed,pose,not accessory.is_empty()),caption,false,null,accessory)
			var at_nose=kind=="summer"
			figure(last_scene,load("res://assets/manga/ui/"+prop+".svg"),.70 if at_nose else .06,.87 if at_nose else .25,.76 if at_nose else .66)
		"beacon":
			panel(Art.background("Keeper’s Cottage"),MomentArt.resident("Ren",date),"Ren checks the lens",false)
			panel(MomentArt.background("Lighthouse"),picture,"A light for the harbor",true,null,accessory)

func panel(scenery: Texture2D, dog: Texture2D, caption: String, small: bool, friend: Texture2D=null, accessory: String="") -> void:
	var column=UI.column(3)
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	add_child(column)
	var frame=PanelContainer.new()
	var ink=UI.style(UI.INK,3)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: ink.set_content_margin(side,2)
	frame.add_theme_stylebox_override("panel",ink)
	column.add_child(frame)
	var scene=TextureRect.new()
	scene.texture=scenery
	scene.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	scene.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scene.custom_minimum_size.y=150
	scene.clip_contents=true
	scene.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.add_child(scene)
	last_scene=scene
	if friend: figure(scene,friend,.04,.51,.19)
	figure(scene,dog,.49 if friend else .12,.95 if friend else .88,.42 if small else .13,accessory)
	var line=UI.label(caption,19)
	line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(line)

func figure(scene: Control, texture: Texture2D, left: float, right: float, top: float, accessory: String="") -> void:
	var image=TextureRect.new()
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	image.texture=texture
	image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.material=UI.art_cutout()
	if not accessory.is_empty():
		var ink=ShaderMaterial.new()
		ink.shader=preload("res://scripts/dog_style.gdshader")
		ink.set_shader_parameter("recolor",true)
		ink.set_shader_parameter("bandana",Goods.ITEMS[accessory].color)
		image.material=ink
	scene.add_child(image)
	image.anchor_left=left
	image.anchor_right=right
	image.anchor_top=top
	image.anchor_bottom=.96
