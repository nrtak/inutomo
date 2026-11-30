class_name GrowthRoutes
extends RefCounted

const BREEDS = ["Puppy","Golden Retriever","Shiba Inu","Dachshund","Miniature Collie","Beagle","Corgi","Toy Poodle"]
const PLAYER_BREED = "Shiba Inu"

static func fresh() -> Dictionary:
	return {"Dachshund":0,"Miniature Collie":0,"Beagle":0,"Corgi":0,"Toy Poodle":0}

static func valid(data: Variant) -> bool:
	if not data is Dictionary: return false
	for key in data:
		if key not in fresh() or not IslandAdventure.integer(data[key],100000): return false
	return true

static func normalized(data: Dictionary) -> Dictionary:
	var result = fresh()
	for key in result: result[key] = int(data.get(key,0))
	return result

static func record(game: Node, activity: String) -> void:
	if not game.is_puppy(): return
	var target = {"Scent":"Dachshund","Training":"Miniature Collie","Tug":"Miniature Collie","Beach":"Beagle","Playdate":"Corgi","Grooming":"Toy Poodle"}.get(activity,"")
	if not target.is_empty():
		game.life.growth_paths = normalized(game.life.get("growth_paths",{}))
		game.life.growth_paths[target] = mini(100000,game.life.growth_paths[target]+1)
