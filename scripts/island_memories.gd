class_name IslandMemories
extends RefCounted

const ENTRIES = {
	"ferry_friend":{"title":"A visitor from the ferry","text":"After our parcel run, Owen brought Pippin along to say hello.","icon":"harbor"},
	"water_stop":{"title":"Leah’s water stop","text":"After our checkup, Leah found a shady spot for the puppies at Nora’s picnic.","icon":"clinic"},
	"room_biscuit_molds":{"title":"June’s biscuit molds","text":"One edge of the bone cutter is bent. June says the puppies always pick that biscuit first.","icon":"feed"},
	"room_paw_print":{"title":"The little blue paw print","text":"Leah kept the paw print of the first puppy she cared for on the island.","icon":"clinic"},
	"room_club_snapshots":{"title":"The Puppy Club ribbon","text":"The ribbon is for best muddy paws. Both puppies in Nora’s photo won.","icon":"club"},
	"room_knot_sampler":{"title":"Ren’s knot sampler","text":"The smallest knot is a little crooked. Ren kept his very first try.","icon":"cottage"},
	"room_star_chart":{"title":"The keeper’s star chart","text":"A tiny pencil star marks the night Ren first tended the lighthouse on his own.","icon":"lighthouse"},
	"neighbor_helper":{"title":"A nose for helping","text":"Our dog found a neighbor's missing belonging.","icon":"leaf"},
	"welcome_visitor":{"title":"A friend at our door","text":"An island dog came over to spend time together.","icon":"club"},
	"first_catch":{"title":"Our first lovely catch","text":"A ball, a little courage, and a happy return.","icon":"play"},
	"first_trick":{"title":"Learning as a team","text":"Our first fully learned trick with Ben.","icon":"training_treat"},
	"first_friend":{"title":"A familiar friendly face","text":"Our first island neighbor welcomed us.","icon":"heart"},
	"first_find":{"title":"A little island treasure","text":"Our dog found something special to bring home.","icon":"shell"},
	"fair_pennant":{"title":"Our place at the fair","text":"We signed the welcome pennant with a paw print.","icon":"welcome_ribbon"},
	"first_festival":{"title":"Part of the island","text":"Our first celebration with the neighbors.","icon":"club"},
	"festival_tour":{"title":"An island full of friends","text":"We joined every island gathering.","icon":"island"}
}

static func valid(data: Variant) -> bool:
	if not data is Dictionary or data.size()>ENTRIES.size(): return false
	for key in data:
		if key not in ENTRIES or not data[key] is String or not LocalDate.valid(data[key]): return false
	return true

static func unlock(game: Node, key: String) -> bool:
	if key not in ENTRIES or game.life.memories.has(key): return false
	game.life.memories[key] = IslandLife.today()
	game.remember("Memory: "+ENTRIES[key].title+".")
	return true

const PAGE_TITLES={"growth":"Those tiny paws","buddy":"Our first best friend","beacon":"A light for everyone","spring":"Spring relay","summer":"Summer shore day","fall":"Autumn showcase","winter":"Winter lights"}

static func valid_pages(pages: Variant) -> bool:
	if not pages is Dictionary or pages.size()>PAGE_TITLES.size(): return false
	for key in pages:
		var page=pages[key]
		if not PAGE_TITLES.has(key) or not page is Dictionary: return false
		if not page.get("name") is String or page.name.is_empty() or page.name.length()>16: return false
		if page.get("breed") not in GrowthRoutes.BREEDS or not IslandAdventure.date(page.get("day")): return false
		if key=="buddy" and not IslandAdventure.BUDDIES.has(page.get("buddy","")): return false
		var accessory=page.get("accessory","")
		if not accessory is String or (accessory!="" and not Goods.ITEMS.get(accessory,{}).has("color")): return false
	return true

static func keep_page(game: Node, key: String, buddy: String="", historical: bool=false) -> void:
	if game.life.picture_pages.has(key): return
	var accessory: String=game.life.accessory
	if historical or game.items.get(accessory,0)<=0 or not Goods.ITEMS.get(accessory,{}).has("color"): accessory=""
	game.life.picture_pages[key]={"name":game.puppy_name if not game.puppy_name.is_empty() else "My dog","breed":game.breed,"buddy":buddy,"accessory":accessory,"day":"" if historical else IslandLife.today()}

static func check_friend_page(game: Node, buddy: String) -> void:
	if IslandAdventure.buddy_level(IslandAdventure.buddy_visits(game,buddy))=="Best friends":
		keep_page(game,"buddy",buddy)

static func recover_pages(game: Node) -> void:
	# Older saves know the milestones, but did not record their calendar dates.
	if not game.is_puppy(): keep_page(game,"growth","",true)
	if game.life.story.get("beacon_checked",false): keep_page(game,"beacon","",true)
	for buddy in game.life.adventure.buddies:
		if IslandAdventure.buddy_level(IslandAdventure.buddy_visits(game,buddy))=="Best friends":
			keep_page(game,"buddy",buddy,true)
			break

static func suggestion(game: Node) -> Dictionary:
	var task=IslandJourney.next(game)
	if task.is_empty(): return {"text":"A quiet moment together","place":"Home","icon":"heart"}
	task.text=task.title
	return task
