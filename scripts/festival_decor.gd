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

func completed(id: String) -> bool:
	return Game.life.festivals[id].claimed==IslandLife.today()

func stamp(art: Texture2D, point: Vector2, width: float) -> void:
	var dimensions=art.get_size()*(width/art.get_width())
	draw_texture_rect(art,Rect2(point-dimensions*.5,dimensions),false)

func _draw() -> void:
	if size.x>=size.y: return
	if place=="Harbor" and completed("Lanterns"):
		for i in 3:
			var p=size*Vector2(.52+.17*i,.65)
			for ring in range(10,0,-1):
				draw_circle(p,size.x*.012*ring,Color(1,.76,.32,.05))
			stamp(preload("res://assets/manga/ui/lantern.svg"),p,size.x*.105)
	elif place=="Beach" and completed("Shells"):
		for i in 3:
			var shell=[preload("res://assets/manga/ui/festival_shell_pink.svg"),preload("res://assets/manga/ui/beach_shell.svg"),preload("res://assets/manga/ui/festival_shell_spiral.svg")][i]
			stamp(shell,size*Vector2(.11+.09*i,.92),size.x*.07)
	elif place=="Park" and (completed("Run") or completed("Tricks")):
		var start=size*Vector2(0,.13)
		var length=size.x
		draw_line(start,start+Vector2(length,0),UI.INK,2,true)
		for i in 8:
			var x=start+Vector2(i*length/8,0)
			var color=[Color("f2cd78"),Color("e99e90") if completed("Run") else UI.TEAL][i%2]
			draw_colored_polygon(PackedVector2Array([x,x+Vector2(length*.055,length*.06),x+Vector2(length*.11,0)]),color)
	elif place=="Puppy Club":
		if completed("Picnic") and not completed("Tidy"):
			stamp(preload("res://assets/manga/goods/woven_picnic_basket.webp"),size*Vector2(.14,.935),size.x*.16)
		if completed("Tidy"):
			var basket=size*Vector2(.77,.91)
			stamp(preload("res://assets/manga/goods/woven_picnic_basket.webp"),basket,size.x*.24)
			for i in 3:
				stamp(Goods.picture(["Toy","TugRope","PlushToy"][i]),basket+size.x*Vector2((i-1)*.065,-.025),size.x*.085)
			if completed("Picnic"):
				stamp(preload("res://assets/manga/ui/water_bowl.svg"),size*Vector2(.55,.93),size.x*.14)
