extends Control

var place=""
var last_day=""
var timer=0.0

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(queue_redraw)

func _process(delta: float) -> void:
	timer-=delta
	if timer>0: return
	timer=2.0
	if last_day!=IslandLife.today():
		last_day=IslandLife.today()
		queue_redraw()

func celebrated(id: String) -> bool:
	return Game.life.festivals[id].visits>0

func stamp(art: Texture2D, point: Vector2, width: float) -> void:
	var dimensions=art.get_size()*(width/art.get_width())
	draw_texture_rect(art,Rect2(point-dimensions*.5,dimensions),false)

# Work in the same centered crop as the painted landscape. All keepsakes
# sit behind the characters, including during conversations and photos.
func wall_picture(center: Vector2, width: float, subject: Texture2D) -> void:
	var frame=Rect2(center-Vector2.ONE*width*.5,Vector2.ONE*width)
	draw_rect(frame,Color("774b34"))
	draw_rect(frame.grow(-width*.045),Color("dca568"))
	draw_rect(frame.grow(-width*.10),Color("fff1ce"))
	draw_rect(frame.grow(-width*.16),Color("b0dee0"))
	var factor=width*.62/maxf(subject.get_width(),subject.get_height())
	var extent=subject.get_size()*factor
	draw_texture_rect(subject,Rect2(center-extent*.5,extent),false)

func _draw() -> void:
	if size.x>=size.y: return
	var backdrop=get_parent() as TextureRect
	if not backdrop or not backdrop.texture: return
	var source=backdrop.texture.get_size()
	var covered=source*maxf(size.x/source.x,size.y/source.y)
	# Locations were staged at a 360 by 780 phone preview.
	var reference=source*maxf(360/source.x,780/source.y)
	var unit=covered.x/reference.x
	draw_set_transform(size*.5-Vector2(180,390)*unit,0,Vector2.ONE*unit)
	if place=="Shop" and celebrated("Shells"):
		wall_picture(Vector2(70,161),56,preload("res://assets/manga/ui/festival_shell_pink.svg"))
	elif place=="Puppy Club" and (Game.life.welcome_day.celebrated or celebrated("Picnic")):
		wall_picture(Vector2(67,343),54,Art.sitting_pose(false))
	elif place=="Harbor" and (celebrated("Lanterns") or IslandJourney.hosting_finale(Game)=="Lanterns"):
		for x in [113,151,194]:
			var lamp=Vector2(x,302)
			draw_line(lamp+Vector2(0,8),lamp+Vector2(0,22),Color("784729"),2,true)
			for ring in range(6,0,-1):
				draw_circle(lamp,ring*2,Color(1,.78,.33,.08))
			stamp(preload("res://assets/manga/ui/lantern.svg"),lamp,16)
	elif place=="Beach" and (celebrated("Shells") or IslandJourney.hosting_finale(Game)=="Shells"):
		for i in 3:
			var shell=[preload("res://assets/manga/ui/festival_shell_pink.svg"),preload("res://assets/manga/ui/beach_shell.svg"),preload("res://assets/manga/ui/festival_shell_spiral.svg")][i]
			stamp(shell,Vector2(295+18*i,441+sin(i*3.8)*7),15)
	elif place=="Park" and (celebrated("Run") or celebrated("Tricks") or IslandJourney.hosting_finale(Game) in ["Run","Tricks"]):
		for i in 12:
			var a=Vector2(30*i,114+sin(i*PI/12)*28)
			var b=Vector2(30*(i+1),114+sin((i+1)*PI/12)*28)
			draw_line(a,b,Color("865d42"),1,true)
			draw_colored_polygon(PackedVector2Array([a.lerp(b,.13),a.lerp(b,.5)+Vector2(0,17),a.lerp(b,.87)]),[Color("f4bb68"),Color("e5897c"),Color("5da499")][i%3])
	elif place=="Fairground":
		var x=230
		for season in IslandJourney.SEASONS:
			if Game.life.picture_pages.has(season) or Game.life.adventure.hosting==season:
				var icon=IslandFestivals.EVENTS[IslandJourney.SEASONS[season][2]].icon
				draw_line(Vector2(x,176),Vector2(x,207),Color("8c543e"),1.5,true)
				draw_circle(Vector2(x,212),13,Color("976749"),true,-1,true)
				draw_circle(Vector2(x,212),11,Color("fff0c8"),true,-1,true)
				stamp(load("res://assets/manga/ui/"+icon+".svg"),Vector2(x,212),17)
				x+=30
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	# Keep the earned toys and water bowl on the rug, clear of the activity dock.
	var rug_y=BeachStyle.resident_floor("Puppy Club",size)+size.y*.216
	if place=="Puppy Club" and celebrated("Tidy"):
		var basket=Vector2(size.x*.86,rug_y-size.x*.065)
		stamp(preload("res://assets/manga/goods/woven_picnic_basket.webp"),basket,size.x*.14)
		for i in 3:
			stamp(Goods.picture(["Toy","TugRope","PlushToy"][i]),basket+size.x*Vector2((i-1)*.04,-.015),size.x*.05)
	if place=="Puppy Club" and Game.life.memories.has("water_stop"):
		stamp(preload("res://assets/manga/ui/water_bowl.svg"),Vector2(size.x*.13,rug_y-size.x*.04),size.x*.12)
