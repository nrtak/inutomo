class_name Art
extends RefCounted

static var EXTRA_DOGS: Dictionary = preload("res://assets/manga/puppies/extra_dogs_anime_frames.json").data
static var REACTIONS: Dictionary = preload("res://assets/manga/puppies/reactions_anime_frames.json").data

# Keep destination textures off the launch path until a screen requests them.
static var HOME: Texture2D:
	get: return load("res://assets/manga/backgrounds/home_anime.png")
static var HOME_PORTRAIT: Texture2D:
	get: return load("res://assets/manga/backgrounds/home_portrait.png")

const ROOM_PORTRAITS = {
	"Shop": "res://assets/manga/backgrounds/shop_portrait.png",
	"Vet Clinic": "res://assets/manga/backgrounds/clinic_portrait.webp",
	"Puppy Club": "res://assets/manga/backgrounds/club_portrait.webp",
	"Keeper’s Cottage": "res://assets/manga/backgrounds/cottage_portrait.webp",
	"Lighthouse Room": "res://assets/manga/backgrounds/lookout_portrait.webp"
}

const SPEAKERS = ["Nora","June","Kai","Ben","Leah","Owen","Ren"]
static var speech_frames: Dictionary = {}

static func speaker_face(person: String, pose: int = 0) -> AtlasTexture:
	var key = person+str(pose)
	if not speech_frames.has(key):
		var column = SPEAKERS.find(person)
		if column < 0: return null
		var frame = AtlasTexture.new()
		frame.atlas = load("res://assets/manga/characters/resident_speech.webp")
		var cell = frame.atlas.get_size()/Vector2(7,4)
		frame.region = Rect2(Vector2(column,pose)*cell,cell)
		frame.filter_clip = true
		speech_frames[key] = frame
	return speech_frames[key]
const CLINIC_CHECK_PATH = "res://assets/manga/characters/leah_check.webp"
const CLINIC_GROOM_PATH = "res://assets/manga/characters/leah_groom.webp"
static var CLINIC_CHECK: Texture2D:
	get: return load(CLINIC_CHECK_PATH)
static var CLINIC_GROOM: Texture2D:
	get: return load(CLINIC_GROOM_PATH)
# Both station illustrations share the same tabletop in artwork coordinates.
const CLINIC_PAWS = Vector2(.70,.507)
# Centre of the silver diaphragm in each seasonal checkup illustration.
const STETHOSCOPE_CENTER = Vector2(418.0/627.0,346.0/1009.0)
const CLINIC_FLOOR = Vector2(.70,.98)
const CLINIC_FRAME_SIZE = Vector2(627,1009)

static var PARK: Texture2D:
	get: return load("res://assets/manga/backgrounds/park_anime.png")

static var ISLAND: Texture2D:
	get: return load("res://assets/manga/backgrounds/island_anime_connected.png")
const BREED_FILES = {
	"Puppy":"puppy", "Shiba Inu":"shiba", "Golden Retriever":"golden",
	"Dachshund":"dachshund", "Miniature Collie":"mini_collie", "Beagle":"beagle",
	"Corgi":"corgi", "Toy Poodle":"toy_poodle"
}
const NORA = preload("res://assets/manga/characters/nora_anime_0.tres")

static var dog_textures: Dictionary = {}
static func dog_pose(breed: String, asleep: bool = false, dressed: bool = false) -> Texture2D:
	var path = "res://assets/manga/puppies/"+str(BREED_FILES[breed])+("" if dressed else "_bare")+("_sleep" if asleep else "")+"_anime.tres"
	if not dog_textures.has(path): dog_textures[path] = load(path)
	return dog_textures[path]

# The first paw-offer drawing is a relaxed sit with both forepaws planted.
static var seated_shiba: Dictionary = {}
static func sitting_pose(dressed: bool) -> Texture2D:
	if not seated_shiba.has(dressed):
		var seat = AtlasTexture.new()
		seat.atlas = trick_sheet("Shiba Inu",dressed)
		seat.region = trick_frames("Shiba Inu","Paw",dressed)[0]
		seat.filter_clip = true
		seated_shiba[dressed] = seat
	return seated_shiba[dressed]

static func walk_sheet(breed: String, dressed: bool = false) -> Texture2D:
	var path = "res://assets/manga/puppies/"+str(BREED_FILES[breed])+("" if dressed else "_bare")+"_walk_anime.png"
	if EXTRA_DOGS.has(breed): path = "res://"+str(EXTRA_DOGS[breed]["dressed" if dressed else "bare"].atlas)
	if not dog_textures.has(path): dog_textures[path] = load(path)
	return dog_textures[path]

static var DRESSED_WALK_DATA: Dictionary = with_extra(preload("res://assets/manga/puppies/walk_anime_frames.json").data,"walk",true)
static var WALK_DATA: Dictionary = with_extra(preload("res://assets/manga/puppies/bare_anime_frames.json").data.walks,"walk")
static var WALK_REGIONS: Dictionary = walk_values("regions")
static var WALK_ANCHORS: Dictionary = walk_values("anchors")
static var WALK_HEIGHTS: Dictionary = walk_values("height")
static var RESIDENT_DATA: Dictionary = preload("res://assets/manga/characters/anime_frames.json").data

static func walk_values(field: String) -> Dictionary:
	var result = {}
	for breed in WALK_DATA:
		if field == "regions":
			result[breed] = []
			for bounds in WALK_DATA[breed][field]:
				result[breed].append(Rect2(bounds[0],bounds[1],bounds[2],bounds[3]))
		else:
			result[breed] = WALK_DATA[breed][field]
	return result

const REN = preload("res://assets/manga/characters/ren_anime_0.tres")
const BACKGROUNDS = {"Fairground":"res://assets/manga/backgrounds/fairground.webp","Lighthouse Room":"res://assets/manga/backgrounds/lighthouse_room_anime.png","Harbor": "res://assets/manga/backgrounds/harbor_anime.png", "Keeper’s Cottage": "res://assets/manga/backgrounds/cottage_anime.png","Home": "res://assets/manga/backgrounds/home_anime.png", "Park": "res://assets/manga/backgrounds/park_anime.png", "Beach": "res://assets/manga/backgrounds/beach_anime.png",
	"Puppy Club": "res://assets/manga/backgrounds/club_anime.png",
	"Shop": "res://assets/manga/backgrounds/shop_anime.png",
	"Vet Clinic": "res://assets/manga/backgrounds/vet_anime.png",
	"Lighthouse": "res://assets/manga/backgrounds/lighthouse_anime.png",
}
const OUTDOOR_PORTRAITS = {
	"Park":"res://assets/manga/backgrounds/park_portrait.png",
	"Harbor":"res://assets/manga/backgrounds/harbor_portrait.png",
	"Lighthouse":"res://assets/manga/backgrounds/lighthouse_portrait.png",
	"Moment:Recall":"res://assets/manga/backgrounds/practice_portrait.png",
	"Moment:Cottage":"res://assets/manga/backgrounds/discovery_portrait.png",
	"Moment:Lighthouse":"res://assets/manga/backgrounds/gathering_portrait.png"
}

static func background(place: String, portrait: bool = false) -> Texture2D:
	if portrait:
		if place=="Home": return HOME_PORTRAIT
		if place in OUTDOOR_PORTRAITS: return load(OUTDOOR_PORTRAITS[place])
		if place in ROOM_PORTRAITS: return load(ROOM_PORTRAITS[place])
	return load(BACKGROUNDS.get(place,BACKGROUNDS.Home))

const JUNE = preload("res://assets/manga/characters/june_anime_0.tres")
const LEAH = preload("res://assets/manga/characters/leah_anime_0.tres")

const BEN = preload("res://assets/manga/characters/ben_anime_0.tres")
const KAI = preload("res://assets/manga/characters/kai_anime_0.tres")
const OWEN = preload("res://assets/manga/characters/owen_anime_0.tres")

const NORA_CORAL = preload("res://assets/manga/characters/nora_anime_1.tres")
const JUNE_MINT = preload("res://assets/manga/characters/june_anime_1.tres")

const BEN_TRAINING = preload("res://assets/manga/characters/ben_anime_1.tres")
const LEAH_TUNIC = preload("res://assets/manga/characters/leah_anime_1.tres")
const OWEN_PARCEL = preload("res://assets/manga/characters/owen_anime_1.tres")
const REN_SWEATER = preload("res://assets/manga/characters/ren_anime_1.tres")

# Meteorological seasons follow the player's local calendar. Archived memories can supply their own date.
static func season(date: String = "") -> String:
	var month = int(Time.get_date_dict_from_system(false).month) if date.is_empty() else date.substr(5,2).to_int()
	if month in [3,4,5]: return "spring"
	if month in [6,7,8]: return "summer"
	if month in [9,10,11]: return "fall"
	return "winter"

const WARDROBES = {"nora":[NORA,NORA_CORAL], "june":[JUNE,JUNE_MINT], "ben":[BEN,BEN_TRAINING],
	"leah":[LEAH,LEAH_TUNIC], "owen":[OWEN,OWEN_PARCEL], "ren":[REN,REN_SWEATER], "kai":[KAI]}
const SEASONAL_DIR = "res://assets/manga/characters/seasonal/"
static var seasonal_regions: Dictionary = preload("res://assets/manga/characters/seasonal/frames.json").data
static var resident_cache: Dictionary = {}

const STANDING_RESIDENTS = ["june","kai","ren","nora"]

static func standing_frame(person: String, framing: String="full", date: String="", wave: bool=false) -> AtlasTexture:
	var outfit = season(date)
	var pose = "nora_wave" if wave and person=="nora" else person
	var key = pose+"/"+outfit+"/"+framing
	if resident_cache.has(key): return resident_cache[key]
	var frame = AtlasTexture.new()
	if framing=="torso":
		frame.atlas = load("res://assets/manga/characters/standing/"+person+"_close_"+outfit+".webp")
		var cell = frame.atlas.get_size()
		if person=="nora": cell.x *= .5
		frame.region = Rect2(Vector2(cell.x if pose=="nora_wave" else 0.0,0),cell)
		# These solo plates include extra clear space around both shoulders.
		# Use the common clear margin across all four outfits to keep the framing steady.
		if person!="nora": frame.region=frame.region.grow_side(SIDE_LEFT,-50).grow_side(SIDE_RIGHT,-45)
	else:
		frame.atlas = load("res://assets/manga/characters/standing/"+pose+"_"+outfit+".webp")
		var height = {"full":1.0,"portrait":.66}[framing]
		frame.region = Rect2(Vector2.ZERO,frame.atlas.get_size()*Vector2(1,height))
	frame.filter_clip = true
	resident_cache[key] = frame
	return frame

static func seasonal_frames(person: String, wardrobe: String, pose: String) -> Array[Texture2D]:
	var sheet_id = person+"_"+wardrobe
	var key = sheet_id+"/"+pose
	if resident_cache.has(key): return resident_cache[key]
	var sheet: Texture2D = load(SEASONAL_DIR+sheet_id+".webp")
	var frames: Array[Texture2D] = []
	for bounds in seasonal_regions[sheet_id][pose]:
		var frame = AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(bounds[0],bounds[1],bounds[2],bounds[3])
		frame.filter_clip = true
		frames.append(frame)
	resident_cache[key] = frames
	return frames

static func work_frames(person: String, date: String = "") -> Array[Texture2D]:
	var wardrobe = season(date)
	person = person.to_lower()
	if wardrobe != "summer": return seasonal_frames(person,wardrobe,"work")
	var sheet: Texture2D = load("res://assets/manga/characters/"+person+"_work.webp")
	var columns = 4 if person=="nora" else 3
	var rows = 1 if person=="kai" else 2
	var cell = sheet.get_size()/Vector2(columns,rows)
	var frames: Array[Texture2D] = []
	for column in columns:
		var frame = AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(Vector2(column*cell.x,0),cell)
		frame.filter_clip = true
		frames.append(frame)
	return frames

# Full-length arrival poses use the same outfits as the close-up work illustrations.
static func floor_work_frames(person: String, date: String = "") -> Array[Texture2D]:
	if person=="Owen": return [MomentArt.resident(person,date)]
	var key=person.to_lower()
	if key not in STANDING_RESIDENTS: return work_frames(person,date)
	var poses: Array[Texture2D]=[standing_frame(key,"full",date)]
	if key=="nora": poses.append(standing_frame(key,"full",date,true))
	return poses

static func june_with_basket(date: String = "") -> Texture2D:
	var wardrobe = season(date)
	if wardrobe != "summer": return seasonal_frames("june",wardrobe,"event")[0]
	return preload("res://assets/manga/characters/june_basket_yellow.webp")

static func clinic_texture(grooming: bool, date: String = "") -> Texture2D:
	var wardrobe = season(date)
	if wardrobe=="summer": return CLINIC_GROOM if grooming else CLINIC_CHECK
	return load(SEASONAL_DIR+"leah_"+wardrobe+("_groom.webp" if grooming else "_check.webp"))

static func clinic_standing(date: String = "") -> AtlasTexture:
	var column = ["spring","summer","fall","winter"].find(season(date))
	var frame = AtlasTexture.new()
	frame.atlas = load("res://assets/manga/characters/leah_standing.webp")
	frame.region = Rect2(Vector2(column*CLINIC_FRAME_SIZE.x,0),CLINIC_FRAME_SIZE)
	frame.filter_clip = true
	return frame

static func resident_frames(source: Texture2D, torso_up: bool = false, date: String = "") -> Array[Texture2D]:
	var person: String = ""
	for name in WARDROBES:
		if source in WARDROBES[name]:
			person = name
			break
	if person.is_empty():
		var frame = AtlasTexture.new()
		frame.atlas = source
		frame.region = source.get_image().get_used_rect()
		return [frame]
	var wardrobe = season(date)
	var pose = "torso" if torso_up else "portrait"
	if person in STANDING_RESIDENTS:
		var stills: Array[Texture2D]=[standing_frame(person,pose,date)]
		if person=="nora": stills.append(standing_frame(person,pose,date,true))
		return stills
	if wardrobe != "summer": return seasonal_frames(person,wardrobe,pose)
	var key = person+"_summer/"+pose
	if resident_cache.has(key): return resident_cache[key]
	var registered: Dictionary = RESIDENT_DATA[person]
	var sheet: Texture2D = load("res://"+registered.atlas)
	var result: Array[Texture2D] = []
	var pose_index = 0
	var poses: Array = registered.torso_rows[0] if torso_up else registered.rows[0]
	for bounds in poses:
		var frame = AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(bounds[0],bounds[1],bounds[2],bounds[3])
		frame.filter_clip = true
		if torso_up:
			var margin: Array = registered.torso_margins[0][pose_index]
			frame.margin = Rect2(margin[0],margin[1],margin[2],margin[3])
		else:
			var registration: Dictionary = registered.registration[0]
			frame.margin = Rect2(Vector2(registration.offsets[pose_index],0),Vector2(registration.padding,0))
		result.append(frame)
		pose_index += 1
	resident_cache[key] = result
	return result

static var DRESSED_TRICK_DATA: Dictionary = with_extra(preload("res://assets/manga/puppies/trick_anime_frames.json").data,"tricks",true)
static var TRICK_DATA: Dictionary = with_extra(preload("res://assets/manga/puppies/bare_anime_frames.json").data.tricks,"tricks")
static var trick_cache: Dictionary = {}
static func trick_frames(breed: String, command: String, dressed: bool = false) -> Array[Rect2]:
	var result: Array[Rect2] = []
	var data = DRESSED_TRICK_DATA if dressed else TRICK_DATA
	if not data.has(breed) or not data[breed].rows.has(command):
		return result
	for bounds in data[breed].rows[command]:
		result.append(Rect2(bounds[0],bounds[1],bounds[2],bounds[3]))
	return result

static func trick_sheet(breed: String, dressed: bool = false) -> Texture2D:
	var key = breed + str(dressed)
	if not trick_cache.has(key):
		trick_cache[key] = load("res://"+(DRESSED_TRICK_DATA if dressed else TRICK_DATA)[breed].atlas)
	return trick_cache[key]

static func with_extra(original: Dictionary, group: String, dressed: bool = false) -> Dictionary:
	var result = original.duplicate(true)
	for breed in EXTRA_DOGS:
		result[breed] = EXTRA_DOGS[breed]["dressed" if dressed else "bare"][group]
	return result

static func adult_height(breed: String) -> float:
	return {"Dachshund":180.0,"Miniature Collie":280.0,"Beagle":250.0,"Corgi":210.0,"Toy Poodle":220.0}.get(breed,320.0)

static func sleeping_width(breed: String) -> float:
	return {"Dachshund":350.0,"Miniature Collie":370.0,"Beagle":365.0,"Corgi":350.0,"Toy Poodle":310.0}.get(breed,390.0)

static var expression_cache: Dictionary = {}
static var RUN_DATA: Dictionary = preload("res://assets/manga/puppies/run_angles_frames.json").data
static var run_cache: Dictionary = {}
static func run_sheet(breed: String) -> Texture2D:
	if not run_cache.has(breed): run_cache[breed] = load("res://"+RUN_DATA[breed].atlas)
	return run_cache[breed]

static func tug_mouth(breed: String, dressed: bool = false) -> Vector2:
	var clothing = "dressed" if dressed else "bare"
	var point: Array = EXTRA_DOGS[breed][clothing].mouth if EXTRA_DOGS.has(breed) else REACTIONS[clothing].mouths[breed]
	return Vector2(point[0],point[1])

static func expression_texture(breed: String, pose: String, dressed: bool = false) -> Texture2D:
	var key = breed+pose+str(dressed)
	if not expression_cache.has(key):
		var data: Dictionary
		var box: Array
		if EXTRA_DOGS.has(breed):
			data = EXTRA_DOGS[breed]["dressed" if dressed else "bare"]
			box = data.moments[pose]
		else:
			data = REACTIONS["dressed" if dressed else "bare"]
			box = data.breeds[breed][pose]
		var frame = AtlasTexture.new()
		frame.atlas = load("res://"+data.atlas)
		frame.region = Rect2(box[0],box[1],box[2],box[3])
		frame.filter_clip = true
		expression_cache[key] = frame
	return expression_cache[key]
