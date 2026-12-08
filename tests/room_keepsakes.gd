extends SceneTree

var failures = 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func tap(view: SubViewport, where: Vector2) -> void:
	var move = InputEventMouseMotion.new()
	move.position = where
	view.push_input(move,true)
	for down in [true,false]:
		var click = InputEventMouseButton.new()
		click.position = where
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		view.push_input(click,true)
		await process_frame

func run() -> void:
	var game = root.get_node("Game")
	game.storage_path = "user://room_keepsakes_test.json"
	game.set_process(false)
	game.intro_seen = true
	game.name_chosen = true
	game.home_greeted = true
	game.pending_stage = ""
	game.life = IslandLife.fresh()
	for flag in IslandStory.FLAGS: game.life.story[flag] = true
	var view = SubViewport.new()
	view.size = Vector2i(720,1280)
	root.add_child(view)
	var main = load("res://scenes/main.tscn").instantiate()
	view.add_child(main)
	for place in Art.ROOM_PORTRAITS:
		main.show_page(place)
		for i in 4: await process_frame
		var prop = main.habitat.background.get_node("RoomKeepsake")
		var key = prop.ROOMS[place][2]
		check(prop.is_visible_in_tree() and prop.size.x >= 44,place+" keepsake is visible and large enough to tap")
		var point = prop.get_global_rect().get_center()
		await tap(view,point)
		check(game.life.memories.has(key),place+" keepsake responds to a tap at its pictured location")
		var journal_size = game.journal.size()
		await tap(view,point)
		check(game.journal.size()==journal_size,"Inspecting again never duplicates a memory")
	game.life.memories.clear()
	game.load_game()
	for place in Art.ROOM_PORTRAITS:
		var key = preload("res://scripts/room_keepsake.gd").ROOMS[place][2]
		check(game.life.memories.has(key),"Discovered room keepsakes survive reopening the save")
	main.show_page("Journal")
	var folds = main.find_children("*","Button",true,false).filter(func(button): return button.text=="Open island postcard")
	check(folds.size()==1,"Finishing the collection unlocks one postcard in the Journal")
	if folds.size()==1:
		var fold: Button = folds[0]
		var album = fold.get_parent().get_child(fold.get_index()+1)
		fold.pressed.emit()
		check(album.visible and album.get_child(0).texture==Art.ISLAND,"The postcard opens onto the player's island")
	print("Room keepsake checks: ", "PASS" if failures==0 else "FAIL")
	quit(1 if failures else 0)
