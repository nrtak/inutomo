extends SceneTree
var failures = 0
func _initialize() -> void:
	call_deferred("run")
func check(condition: bool, description: String) -> void:
	if not condition:
		push_error(description)
		failures += 1
func run() -> void:
	var game = root.get_node("Game")
	game.set_process(false)
	game.storage_path = "user://growth_test.json"
	check(game.breed=="Shiba Inu" and game.is_puppy(),"A new dog starts as a tiny Shiba Inu")
	game.points = 40
	game.active_seconds = 0
	game.collection = []
	game.journal = []
	game.last_stage = "Tiny puppy"
	game.intro_seen = true
	game.last_growth_visit = "2032-04-01"
	game.advance(7200, false)
	check(game.active_seconds == 0 and game.is_puppy(), "Offline time cannot rush growth")
	game.advance(599)
	check(game.stage_index() == 0, "Repeated care cannot skip the tiny stage")
	game.advance(1)
	game.begin_growth_visit("2032-04-01")
	check(game.stage_index()==0 and game.pending_stage=="","Same-day reopens and care leave the puppy as seen")
	game.begin_growth_visit("2032-04-02")
	check(game.pending_stage=="Young puppy" and game.stage_index()==0,"The first daily visit invites the player before applying growth")
	game.reveal_growth()
	game.pending_stage=""
	check(game.stage_index() == 1, "Young stage requires ten active minutes")
	game.advance(1200)
	game.begin_growth_visit("2032-04-03")
	game.reveal_growth()
	game.pending_stage=""
	check(game.stage_index() == 2, "Growing stage requires thirty active minutes")
	game.points = 39
	game.advance(1800)
	check(game.is_puppy(), "Time alone does not replace care")
	game.grow("A little care.")
	game.save_game()
	game.load_game()
	check(game.is_puppy() and game.pending_stage=="","An eligible puppy survives a save and same-day reload unchanged")
	game.begin_growth_visit("2032-04-02")
	game.begin_growth_visit("2032-04-03")
	check(game.pending_stage=="","A backward clock and repeat visit cannot trigger evolution")
	game.begin_growth_visit("2032-04-04")
	game.load_game()
	check(game.pending_stage=="Adult" and game.is_puppy(),"Closing before the reveal keeps the invitation and puppy")
	game.reveal_growth()
	game.load_game()
	game.reveal_growth()
	check(not game.is_puppy() and game.breed=="Shiba Inu" and game.collection.size() == 1, "Both growth requirements unlock adulthood")
	game.advance(100)
	check(game.collection.size() == 1, "Adulthood is awarded only once")
	check(game.save_game(), "New growth progress saves")
	var stored_time: float = game.active_seconds
	game.active_seconds = 0
	game.load_game()
	check(game.active_seconds == stored_time, "Growth time survives save and load")
	var old_save = game.read_data(game.storage_path)
	old_save.erase("growth_stage")
	old_save.erase("last_growth_visit")
	old_save.erase("active_seconds")
	check(game.valid_save(old_save), "Older saves remain valid")
	for old_breed in ["Puppy","Golden Retriever","Toy Poodle","Shiba Inu"]:
		old_save.breed=old_breed
		old_save.points=20
		old_save.active_seconds=1800
		old_save.pending_stage=""
		var file=FileAccess.open(game.storage_path,FileAccess.WRITE)
		file.store_string(JSON.stringify(old_save))
		file.close()
		game.load_game()
		check(game.breed=="Shiba Inu" and game.growth_stage()==("Growing puppy" if old_breed=="Puppy" else "Adult"),"Legacy dog keeps its age on becoming a Shiba: "+old_breed)
		check(game.points==20 and game.active_seconds==1800 and game.puppy_name==old_save.name and game.coins==old_save.coins,"Conversion preserves care, name and currency")
		game.save_game()
		game.load_game()
		check(game.is_puppy()==(old_breed=="Puppy"),"Reopening a converted save preserves its stage")
	old_save.active_seconds = -1
	check(not game.valid_save(old_save), "Malformed growth time is rejected")
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(game.storage_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(game.storage_path + suffix))
	print("Growth checks: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
