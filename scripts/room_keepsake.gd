extends TextureButton

static var ART: Texture2D:
	get: return load("res://assets/manga/backgrounds/room_keepsakes.webp")
# Mount each object on its illustrated wall.
const ROOMS = {
	"Shop": [0, Vector2(.42,.21), "room_biscuit_molds"],
	"Vet Clinic": [1, Vector2(.29,.175), "room_paw_print"],
	"Puppy Club": [2, Vector2(.23,.34), "room_club_snapshots"],
	"Keeper’s Cottage": [3, Vector2(.42,.19), "room_knot_sampler"],
	"Lighthouse Room": [4, Vector2(.40,.23), "room_star_chart"]
}

var room: String

static func mount(backdrop: TextureRect, place: String, interactive: bool) -> void:
	if not ROOMS.has(place): return
	var spec: Array = ROOMS[place]
	var object = new()
	object.room = place
	object.name = "RoomKeepsake"
	object.texture_normal = picture(spec[0])
	object.ignore_texture_size = true
	object.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	var memory: Dictionary = IslandMemories.ENTRIES[spec[2]]
	object.tooltip_text = memory.title if interactive else ""
	object.accessibility_name = memory.title
	object.mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	object.focus_mode = Control.FOCUS_ALL if interactive else Control.FOCUS_NONE
	if interactive: object.pressed.connect(object.inspect.bind(spec[2]))
	backdrop.add_child(object)
	object.add_to_group("island_lighting")
	backdrop.resized.connect(object.arrange)
	object.arrange()

static func picture(index: int) -> AtlasTexture:
	var art = AtlasTexture.new()
	art.atlas = ART
	art.region = Rect2(256*index,0,256,256)
	art.filter_clip = true
	return art

func arrange() -> void:
	var backdrop: TextureRect = get_parent()
	visible = backdrop.texture != null and backdrop.texture.resource_path == Art.ROOM_PORTRAITS[room]
	if not visible: return
	var source = backdrop.texture.get_size()
	var drawn = source*maxf(backdrop.size.x/source.x,backdrop.size.y/source.y)
	size = Vector2.ONE*drawn.x*.225
	position = (backdrop.size-drawn)*.5+drawn*ROOMS[room][1]-size*.5

func inspect(key: String) -> void:
	var game = get_node("/root/Game")
	if IslandMemories.unlock(game,key):
		if not game.save_game():
			game.say(game.save_error)
			return
		if collected(game.life.memories).size()==ROOMS.size():
			game.say("All five keepsakes! Your island postcard is in the Journal under Memories.")
			return
	game.say(IslandMemories.ENTRIES[key].text)

static func collected(memories: Dictionary) -> Array[String]:
	var places: Array[String] = []
	for place in ROOMS:
		if memories.has(ROOMS[place][2]): places.append(place)
	return places

static func add_album(parent: VBoxContainer, discoveries: Array[String]) -> void:
	if discoveries.is_empty():
		parent.add_child(UI.label("Tap a wall keepsake inside an island building to start your collection.",21))
		return
	var album = UI.column(8)
	var complete = discoveries.size()==ROOMS.size()
	var title = "Open island postcard" if complete else "Room keepsakes · %d of %d" % [discoveries.size(),ROOMS.size()]
	var fold = UI.button(title,func(): album.visible=not album.visible,Color("fff0cf"))
	fold.custom_minimum_size.y = 60
	parent.add_child(fold)
	parent.add_child(album)
	album.hide()
	if complete:
		var postcard = TextureRect.new()
		postcard.texture = Art.ISLAND
		postcard.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		postcard.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		postcard.custom_minimum_size.y = 210
		postcard.mouse_filter = Control.MOUSE_FILTER_IGNORE
		album.add_child(postcard)
		album.add_child(UI.label("Greetings from Puppy Island",24,UI.TEAL))
	for place in discoveries:
		var spec: Array = ROOMS[place]
		var entry: Dictionary = IslandMemories.ENTRIES[spec[2]]
		var row = HBoxContainer.new()
		album.add_child(row)
		var illustration = TextureRect.new()
		illustration.texture = picture(spec[0])
		illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		illustration.custom_minimum_size = Vector2(64,64)
		row.add_child(illustration)
		var caption = UI.label(entry.title+"\n"+entry.text,21)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(caption)
