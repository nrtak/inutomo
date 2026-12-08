extends Control

var host: Control
var place: String
var june: Sprite2D
var milo: Sprite2D
var player: Sprite2D
var blanket: Sprite2D
var snacks: Array[Sprite2D] = []
var card: PanelContainer
var words: CommandHint
var share: Button
var leave: Button

func _ready() -> void:
	name = "JunePicnic"
	set_meta("screen_layout_manual",true)
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	host.habitat.puppy.hide()
	blanket = art(preload("res://assets/manga/goods/festival_blanket.svg"))
	june = art(Art.june_with_basket())
	june.add_to_group("resident_art")
	milo = art(Art.dog_pose(IslandAdventure.BUDDIES.Milo.breed))
	var dog = host.habitat.puppy
	player = art(Art.dog_pose(Game.breed,false,dog.outfit_equipped()))
	if dog.outfit_equipped(): player.material = dog.style_material
	for i in range(2):
		var snack = art(Goods.picture("Treat"))
		snack.hide()
		snacks.append(snack)
	card = UI.card()
	add_child(card)
	var content = UI.column(6)
	card.add_child(content)
	content.add_child(UI.label("June",25,UI.TEAL))
	words = UI.hint_label("You found our blanket! Shall we share a snack with the dogs?",22)
	content.add_child(words)
	var row = HBoxContainer.new()
	content.add_child(row)
	share = UI.button("Share a snack",serve,Color("c8eddd"))
	leave = UI.button("Explore "+place,explore,Color("fff0ce"))
	for button in [share,leave]:
		button.custom_minimum_size.y = 58
		button.add_theme_font_size_override("font_size",20)
		row.add_child(button)
	resized.connect(arrange)
	Game.changed.connect(refresh_share)
	refresh_share()
	arrange.call_deferred()

func art(texture: Texture2D) -> Sprite2D:
	var sprite = Sprite2D.new()
	sprite.texture = texture
	sprite.material = UI.art_cutout()
	sprite.add_to_group("island_lighting")
	add_child(sprite)
	return sprite

func place_actor(sprite: Sprite2D, feet: Vector2, width: float, height: float) -> void:
	var extent = sprite.texture.get_size()
	sprite.scale = Vector2.ONE * minf(width/extent.x,height/extent.y)
	sprite.offset = Vector2(0,-extent.y*.5)
	sprite.position = feet

func arrange() -> void:
	if not is_instance_valid(card): return
	var safe = UI.safe_insets(20)
	var width = size.x-safe.left-safe.right
	var left: float = safe.left
	var floor_y = size.y-safe.bottom-size.y*.07
	var card_width = minf(width,480)
	var top = safe.top+92
	card.position = Vector2(left,top)
	card.custom_minimum_size.x = card_width
	card.size = Vector2(card_width,card.get_combined_minimum_size().y)
	var art_height = maxf(1,floor_y-card.position.y-card.size.y-16)
	blanket.scale = Vector2(width*.85/blanket.texture.get_width(),minf(art_height*.28,width*.26)/blanket.texture.get_height())
	blanket.position = Vector2(left+width*.54,floor_y-blanket.scale.y*blanket.texture.get_height()*.33)
	place_actor(june,Vector2(left+width*.25,floor_y-art_height*.13),width*.42,art_height*.93)
	if size.y > size.x:
		var head = june.position.y-june.texture.get_height()*june.scale.y
		card.position.y = maxf(top,head-card.size.y-16)
	place_actor(milo,Vector2(left+width*.53,floor_y),width*.28,art_height*.39)
	var growth = lerpf(.85,1.0,Game.growth_fraction())
	place_actor(player,Vector2(left+width*.82,floor_y),width*.31*growth,art_height*.41*growth)
	for i in range(2):
		place_actor(snacks[i],Vector2(left+width*(.57+i*.20),floor_y+6),width*.075,art_height*.10)

func refresh_share() -> void:
	if not share.visible: return
	var blocked = not Game.can_explore()
	if share.disabled == blocked: return
	share.disabled = blocked
	words.set_hint("We'll keep your spot while "+Game.puppy_name+" rests." if blocked else "Ready for a snack with Milo?")

func serve() -> void:
	if not IslandSurprises.share_picnic(Game,place): return
	share.hide()
	words.set_hint("One for Milo and one for "+Game.puppy_name+". I'm glad you picked this spot!")
	milo.texture = MomentArt.dog(IslandAdventure.BUDDIES.Milo.breed,"Sniff")
	player.texture = MomentArt.dog(Game.breed,"Sniff",host.habitat.puppy.outfit_equipped())
	for snack in snacks: snack.show()
	arrange.call_deferred()

func explore() -> void:
	if not is_inside_tree(): return
	host.habitat.puppy.show()
	get_parent().remove_child(self)
	host.show_location_hub(place)
	queue_free()

func set_photo_mode(active: bool) -> void:
	card.visible = not active
