class_name BeachStyle
extends RefCounted

static var BACKGROUND: Texture2D:
	get: return load("res://assets/manga/backgrounds/beach_arrival.png")
static var PORTRAIT_BACKGROUND: Texture2D:
	get: return load("res://assets/manga/backgrounds/beach_portrait.png")
static var KAI: Texture2D:
	get: return load("res://assets/manga/characters/kai_idle_sheet.png")
const INK = Color("603e29")
const PAPER = Color("fff6e5")
static var ACTIVITIES: Texture2D:
	get: return load("res://assets/manga/ui/beach_activities.png")
static var activity_cache: Dictionary = {}

static func activity_picture(index: int) -> Texture2D:
	index = clampi(index,0,2)
	if not activity_cache.has(index):
		var frame = AtlasTexture.new()
		frame.atlas = ACTIVITIES
		var cell = ACTIVITIES.get_width()/3.0
		# The cleanup glove crosses the cell boundary into the sand ball.
		var edges = [0.0, cell, cell*2.04, cell*3.0]
		frame.region = Rect2(edges[index],0,edges[index+1]-edges[index],ACTIVITIES.get_height())
		frame.filter_clip = true
		activity_cache[index] = frame
	return activity_cache[index]

# Beach layout and the other locations share the same actor artwork.
static func resident_frames() -> Array[Texture2D]:
	return Art.resident_frames(Art.KAI)

static func dog_texture(breed: String, asleep: bool) -> Texture2D:
	return Art.sitting_pose(false) if breed=="Shiba Inu" and not asleep else Art.dog_pose(breed,asleep)

static func column_width(view: Vector2, safe: Dictionary) -> float:
	if view.y>view.x: return 0.0
	return floorf(clampf((view.x-safe.left-safe.right)*0.34,300,440))

static func clinic_station_rect(view: Vector2, safe: Dictionary) -> Rect2:
	var left = safe.left
	var width = maxf(1,view.x-left-safe.right-column_width(view,safe)-16)
	var floor_y = view.y-safe.bottom-view.y*.05
	if view.y>view.x:
		floor_y=resident_floor("Vet Clinic",view)
	var source = Art.CLINIC_FRAME_SIZE
	var height = maxf(1,floor_y-safe.top-208)
	if view.y>view.x:
		# Keep the station fixed when switching from services to a checkup or supplies.
		height=maxf(1,minf(standing_height(view,safe)*1.06,floor_y-safe.top-100))
	var drawn = source*minf(width/source.x,height/source.y)
	return Rect2(Vector2(left+(width-drawn.x)*.5,floor_y-drawn.y),drawn)

static func resident_floor(place: String, view: Vector2) -> float:
	if view.y>view.x:
		var safe=UI.safe_insets(24)
		# Leave the front edge of the floor clear for the fixed, thumb-height dock.
		var front=view.y-safe.bottom-196
		if place=="Puppy Club": return front-view.y*CLUB_FRONT_ROW
		var depth=0.0 if place=="Vet Clinic" else view.y*.025
		return minf(front-depth,view.y-safe.bottom-view.y*(.15 if place=="Keeper’s Cottage" else .17))
	return view.y*(.74 if place=="Puppy Club" else .79)

const DOCK_CONTENT_HEIGHT = 166

# Portrait reserves floor height for the dock. Landscape reserves a side lane.
static func stage_width(view: Vector2, safe: Dictionary) -> float:
	return maxf(1,view.x-safe.left-safe.right-column_width(view,safe)-16)

const RESIDENT_WIDTH_SHARE = .73

# Fit the full standing figure between the top controls and the illustrated floor.
static func standing_height(view: Vector2, safe: Dictionary) -> float:
	return minf(view.y*.64,stage_width(view,safe)*RESIDENT_WIDTH_SHARE*792.0/360.0)

static func dog_height_beside_adult(adult_height: float, growth: float) -> float:
	return adult_height*lerpf(.35,.405,growth)

# Story scenes share a 960-unit wide floor on portrait phones.
static func story_adult_height(view: Vector2, world_scale: float, two_residents: bool=false) -> float:
	var limit=880.0 if two_residents else 948.0
	return minf(limit,view.y*(.48 if view.y<810 else .54)/maxf(world_scale,.01))

static func story_dog_height(adult_height: float, growth: float) -> float:
	return adult_height*lerpf(.36,.418,growth)

const STORY_FRIEND_RATIO = .36
const CLUB_FRONT_ROW = .216

static func portrait_rect(view: Vector2, image: Vector2, safe: Dictionary) -> Rect2:
	var left = safe.left+8.0
	var factor = minf(floorf(view.x*0.46-left)/image.x,(view.y-safe.top-96)/image.y)
	var fitted = image*factor
	return Rect2(Vector2(left,view.y+2-fitted.y),fitted)

static func style_button(button: Button, color: Color) -> void:
	if not button.has_meta("beach_original_styles"):
		var original = {}
		for state in ["normal","hover","pressed","disabled","focus"]:
			original[state] = button.get_theme_stylebox(state)
		button.set_meta("beach_original_styles",original)
	UI.style_control(button,color)
	if button.has_meta("picture") and is_zero_approx(button.get_meta("picture").anchor_right):
		button.get_meta("picture").offset_right = 100
		button.get_meta("caption").offset_left = 112
		button.get_meta("caption").add_theme_font_size_override("font_size",25)
		button.get_meta("picture").offset_top = 12
		button.get_meta("picture").offset_bottom = -12
		if button.get_child_count() >= 3 and button.get_child(2) is Label:
			button.get_child(2).add_theme_color_override("font_color",INK)

static func restore_button(button: Button) -> void:
	if button.has_meta("beach_original_styles"):
		for state in button.get_meta("beach_original_styles"):
			button.add_theme_stylebox_override(state,button.get_meta("beach_original_styles")[state])
