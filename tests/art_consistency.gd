extends SceneTree
var failures = 0
func _initialize():
 call_deferred("run")
func check(value: bool, message: String):
 if not value:
  push_error(message)
  failures += 1
func check_greetings():
 for dimensions in [Vector2i(1152,648),Vector2i(1280,720),Vector2i(1558,720)]:
  var view = SubViewport.new()
  view.size = dimensions
  root.add_child(view)
  var main = load("res://scenes/main.tscn").instantiate()
  view.add_child(main)
  for weather in IslandWeather.TYPES:
   IslandWeather.preview = weather
   for place in ["Puppy Club","Park","Beach","Shop","Vet Clinic","Harbor","Keeper’s Cottage"]:
    main.show_page(place)
    await process_frame
    await process_frame
    var greeting = main.world_host.get_node("LocationGreeting")
    var bubble: Rect2 = greeting.get_child(1).get_global_rect()
    var hub = main.body.get_child(0)
    var dog = main.habitat.puppy
    var dog_bounds: Rect2 = dog.sprite.get_global_transform()*dog.sprite.get_rect()
    check(not bubble.intersects(dog_bounds),"Long greetings leave the dog visible: "+place+" "+weather+" "+str(dimensions))
    for button in hub.primary_actions.get_children()+hub.choices.get_children():
     check(not bubble.intersects(button.get_global_rect()),"A greeting never covers an activity button")
    check(bubble.end.x <= dimensions.x-105 and bubble.end.y <= dimensions.y-25,"Greetings remain inside the phone safe area")
  main.show_page("Beach")
  await process_frame
  var greeting = main.world_host.get_node("LocationGreeting")
  var before = greeting.get_child(1).size.x
  view.size = Vector2i(1558,720) if dimensions.x<1558 else Vector2i(1152,648)
  await process_frame
  await process_frame
  var after = greeting.get_child(1).size.x
  check(after > before if dimensions.x<1558 else after < before,"An existing speech bubble adapts when the screen changes size")
  view.queue_free()
  await process_frame
 IslandWeather.preview = ""
func check_activity_art():
 var view=SubViewport.new()
 view.size=Vector2i(720,1565)
 root.add_child(view)
 for place in Art.OUTDOOR_PORTRAITS:
  var texture=Art.background(place,true)
  check(texture.get_height()>=1750 and texture.get_size().aspect()<.55,place+" has a detailed phone backdrop")
 var cases = [
  ["Park","Park","Park"], ["Harbor","Harbor","Harbor"], ["Lighthouse","Lighthouse","Lighthouse"],
  ["Fetch","Park","Moment:Recall"], ["Scent Trail","Park","Moment:Recall"],
  ["Life:Training","Park","Moment:Recall"], ["Walk","Beach","Beach"],
  ["Life:Playdate","Puppy Club","Puppy Club"]
 ]
 for kind in ["Recall","Cottage","Lighthouse"]:
  cases.append(["Moment:"+kind,IslandMoments.PLACES[kind],"Moment:"+kind])
 for spec in cases:
  # Load after the game services have entered the scene tree.
  var room=load("res://scripts/habitat.gd").new()
  room.location=spec[1]
  room.scene_page=spec[0]
  room.location_presentation=spec[0]==spec[1]
  view.add_child(room)
  var story=spec[0].begins_with("Moment:")
  if story:
   room.cinematic=true
   room.use_scenery(spec[0])
  var wide=MomentArt.background(spec[0].trim_prefix("Moment:")) if story else Art.background(spec[1])
  var upright=BeachStyle.PORTRAIT_BACKGROUND if spec[2]=="Beach" else Art.background(spec[2],true)
  for dimensions in [Vector2(720,1565),Vector2(1280,720),Vector2(720,1280)]:
   room.size=dimensions
   await process_frame
   var tall=dimensions.y>dimensions.x
   check(room.background.texture==(upright if tall else wide),spec[0]+" uses the right artwork after resizing")
   if tall:
    var key=spec[2]+" Portrait"
    check(room.background.material==root.get_node("Daylight").material_for(key),spec[0]+" matches portrait lighting")
    for layer in room.background.get_children():
     if layer is WeatherLayer or layer is AmbientLife:
      check(layer.location==key,spec[0]+" matches weather and boats to the new shoreline")
    var rect=room.background.get_global_rect()
    check(rect.position.length()<1 and rect.size.distance_to(dimensions)<1,spec[0]+" fills the display without extra camera zoom")
  room.queue_free()
  await process_frame
 view.queue_free()

func run():
 var game = root.get_node("Game")
 game.set_process(false)
 game.storage_path = "user://art_consistency_test.json"
 game.intro_seen = true
 game.pending_stage = ""
 game.health = PuppyHealth.fresh()
 game.life = IslandLife.fresh()
 game.resting = false
 game.breed = "Puppy"
 game.points = 0
 game.active_seconds = 0
 game.set_reduce_motion(false,false)
 var summer_owen = Art.floor_work_frames("Owen","2026-07-01")
 check(summer_owen.size()==1 and summer_owen[0]!=null and summer_owen[0].resource_path.ends_with("/owen_dock.webp"),"Summer Harbor arrivals use Owen's dock illustration")
 for date in ["2026-04-01","2026-10-01","2026-12-14"]:
  var greeting=Art.floor_work_frames("Owen",date)
  check(greeting.size()==1 and greeting[0]!=null and greeting[0].resource_path.ends_with("/owen_dock_"+Art.season(date)+".png"),"Owen greets visitors empty-handed with his eyes open in "+Art.season(date))
 for dressed in [false,true]:
  for crop in Art.trick_frames("Shiba Inu","Paw",dressed):
   check(crop.end.y>=371 and crop.end.y<=374,"The sitting and paw poses include the toes without the next atlas row")
 for place in Art.BACKGROUNDS.keys()+["Island"]:
  var texture = Art.ISLAND if place=="Island" else Art.background(place)
  check(texture.resource_path.begins_with("res://assets/manga/backgrounds/"),"Every location and map uses the approved manga scenery")
 for breed in Art.BREED_FILES:
  var idle = Art.sitting_pose(false) if breed=="Shiba Inu" else Art.dog_pose(breed)
  check(idle == BeachStyle.dog_texture(breed,false) and Art.dog_pose(breed,true) == BeachStyle.dog_texture(breed,true),"Every location uses the same idle and sleep poses")
  check(Art.dog_pose(breed).atlas.resource_path.begins_with("res://assets/manga/") and Art.dog_pose(breed,true).atlas.resource_path.begins_with("res://assets/manga/"),"Resting and awake dogs keep the approved manga style")
  check(Art.trick_sheet(breed).resource_path.ends_with("_tricks_anime.png") or (Art.EXTRA_DOGS.has(breed) and Art.trick_sheet(breed).resource_path=="res://"+Art.EXTRA_DOGS[breed].bare.atlas),"Tricks use the registered artwork for this breed")
  check(Art.walk_sheet(breed).resource_path.ends_with("_walk_anime.png") or (Art.EXTRA_DOGS.has(breed) and Art.walk_sheet(breed).resource_path=="res://"+Art.EXTRA_DOGS[breed].bare.atlas),"Walking preserves the same dog art style")
  var sheet_bounds = Rect2(Vector2.ZERO,Art.walk_sheet(breed).get_size())
  for region in Art.WALK_REGIONS[breed]:
   check(sheet_bounds.encloses(region),"Every walk phase stays within its source sheet")
 for source in [Art.NORA,Art.NORA_CORAL,Art.JUNE,Art.JUNE_MINT,Art.BEN,Art.BEN_TRAINING,Art.LEAH,Art.LEAH_TUNIC,Art.OWEN,Art.OWEN_PARCEL,Art.REN,Art.REN_SWEATER,Art.KAI]:
  var frames = Art.resident_frames(source)
  check(not frames.is_empty(),"Every resident has a dialogue portrait")
  for frame in frames:
   check(frame.atlas.resource_path.begins_with("res://assets/manga/characters/") and Rect2(Vector2.ZERO,frame.atlas.get_size()).encloses(frame.region),"All resident poses use registered, unclipped manga art")
  check(UI.resident_icon(source).atlas == frames[0].atlas,"Menu and help portraits match the current character artwork")
  var torso_frames = Art.resident_frames(source,true)
  for frame in torso_frames:
   check(frame.get_size() == torso_frames[0].get_size(),"Every outfit keeps its torso dimensions when gestures change")
   check(Rect2(Vector2.ZERO,frame.atlas.get_size()).encloses(frame.region),"All torso poses remain inside their artwork")
 UI.safe_override = {"left":105,"right":105,"top":20,"bottom":25}
 for width in [1280,1558]:
  var view = SubViewport.new()
  view.size = Vector2i(width,720)
  root.add_child(view)
  var main = load("res://scenes/main.tscn").instantiate()
  view.add_child(main)
  for place in ["Home","Puppy Club","Park","Shop","Vet Clinic","Beach","Harbor","Keeper’s Cottage","Lighthouse"]:
   main.show_page(place)
   await process_frame
   await process_frame
   var greeting = main.world_host.get_node_or_null("LocationGreeting")
   if is_instance_valid(greeting):
    var dog = main.habitat.puppy
    var bounds: Rect2 = dog.sprite.get_global_transform()*dog.sprite.get_rect()
    check(not greeting.get_child(1).get_global_rect().intersects(bounds),"The greeting leaves the dog visible at "+place+" on "+str(width))
   if main.camera_button.get_parent() == main.menu_button.get_parent() and main.camera_button.visible:
    check(main.camera_button.get_index()+1 == main.menu_button.get_index(),"Camera and Menu retain their order after repeated travel")
   if place == "Home":
    var bowl = main.habitat.decor_sprites.get("Feed") as Sprite2D
    if is_instance_valid(bowl):
     var bounds: Rect2 = bowl.get_global_transform()*bowl.get_rect()
     check(bounds.end.y <= 695,"The Home bowl stays above the phone's bottom edge")
   if place in ["Lighthouse","Keeper’s Cottage"]:
    check(main.habitat.background.get_global_rect().position.y >= -0.1,"Tall landmarks keep their roofs inside the screen")
  view.queue_free()
  await process_frame
 await check_activity_art()
 await check_greetings()
 UI.safe_override.clear()
 for suffix in ["", ".tmp", ".bak"]:
  if FileAccess.file_exists(game.storage_path+suffix):
   DirAccess.remove_absolute(ProjectSettings.globalize_path(game.storage_path+suffix))
 print("Artwork consistency checks: ","PASS" if failures == 0 else "FAIL")
 quit(0 if failures == 0 else 1)
