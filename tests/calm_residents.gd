extends SceneTree
var failures = 0
var portrait_taps = 0
func _initialize():
 call_deferred("run")
func check(value: bool, message: String):
 if not value:
  push_error(message)
  failures += 1
func click(view: SubViewport, point: Vector2):
 var motion = InputEventMouseMotion.new()
 motion.position = point
 view.push_input(motion,true)
 for pressed in [true,false]:
  var event = InputEventMouseButton.new()
  event.position = point
  event.button_index = MOUSE_BUTTON_LEFT
  event.pressed = pressed
  view.push_input(event,true)
  await process_frame

func check_portrait_input():
 var view = SubViewport.new()
 view.size = Vector2i(600,600)
 root.add_child(view)
 var portrait = ResidentPortrait.new()
 portrait.configure(Art.KAI)
 portrait.position = Vector2(20,20)
 portrait.size = portrait.texture.get_size()
 portrait.mouse_filter = Control.MOUSE_FILTER_STOP
 portrait.gui_input.connect(func(event):
  if event is InputEventMouseButton and event.pressed:
   portrait_taps += 1
 )
 view.add_child(portrait)
 await process_frame
 await click(view,portrait.position+Vector2(1,1))
 check(portrait_taps == 0,"Transparent portrait corners do not open a conversation")
 var frame = portrait.texture as AtlasTexture
 var image = frame.atlas.get_image()
 var visible = Vector2.ZERO
 for y in range(0,int(frame.region.size.y),8):
  for x in range(0,int(frame.region.size.x),8):
   if image.get_pixelv(Vector2i(frame.region.position)+Vector2i(x,y)).a>0.9:
    visible = Vector2(x,y)+frame.margin.position
    break
  if visible!=Vector2.ZERO:
   break
 await click(view,portrait.position+visible)
 check(portrait_taps == 1,"The visible resident still responds to an actual tap")
 view.queue_free()
 await process_frame
func run():
 var game = root.get_node("Game")
 game.set_process(false)
 game.paused_at = 0
 game.set_reduce_motion(false,false)
 for person in Art.SPEAKERS:
  var face=preload("res://scripts/speaker_face.gd").new()
  root.add_child(face)
  face.speak(person)
  for sample in [[.25,2],[.50,1],[1.25,3],[1.50,0]]:
   face._process(sample[0]-face.elapsed)
   check(face.texture==Art.speaker_face(person,sample[1]),person+" uses the matching greeting drawing")
  check(not face.is_processing(),person+" settles after one greeting")
  game.set_reduce_motion(true,false)
  face.speak(person)
  face._process(.50)
  check(face.texture==Art.speaker_face(person) and not face.is_processing(),"Reduced Motion keeps the portrait still")
  game.set_reduce_motion(false,false)
  face.queue_free()
 for source in [Art.NORA,Art.NORA_CORAL,Art.JUNE,Art.JUNE_MINT,Art.BEN,Art.BEN_TRAINING,Art.LEAH,Art.LEAH_TUNIC,Art.OWEN,Art.OWEN_PARCEL,Art.REN,Art.REN_SWEATER,Art.KAI]:
  var portrait = ResidentPortrait.new()
  portrait.configure(source)
  root.add_child(portrait)
  var is_nora = source in [Art.NORA,Art.NORA_CORAL]
  for pose in portrait.frames:
   check(pose.get_size()==portrait.frames[0].get_size(),"All conversation poses keep their framing")
  var full_frame = Art.resident_frames(source)[0]
  if "/standing/" in full_frame.atlas.resource_path:
   check(portrait.frames[0].atlas!=full_frame.atlas and portrait.frames[0].get_height()>=600,"Standing residents use dedicated close-up artwork in dialogue")
  else:
   check(portrait.frames[0].get_height() < full_frame.get_height()*0.78,"Every other resident uses the larger torso framing")
  if is_nora:
   check(portrait.frame_index==1 and portrait.texture==portrait.frames[1],"Nora starts with her smiling hello wave")
  if is_nora: portrait._process(4)
  portrait._process(30)
  check(portrait.frame_index==0,"Residents spend at least half a minute at ease")
  portrait._process(portrait.next_change-portrait.elapsed+.01)
  var conversational=source in [Art.BEN,Art.BEN_TRAINING,Art.LEAH,Art.LEAH_TUNIC]
  check(portrait.frame_index==(1 if conversational else 0),"Only residents with conversational gestures change pose")
  portrait._process(6)
  check(portrait.frame_index==0 and not portrait.greeting_pending,"The resident settles after the gesture")
  check(portrait.get_child_count() == 0,"A gesture never overlays two faces or pairs of arms")
  var daylight=root.get_node("Daylight")
  for minute in [720,1020,1320]:
   daylight.apply_minute(minute,true)
   daylight.light_actors()
   var tint=portrait.self_modulate
   check(is_equal_approx(tint.r,tint.g) and is_equal_approx(tint.g,tint.b),"Lighting preserves painted skin hues throughout the day")
  game.paused_at = 1
  var elapsed = portrait.elapsed
  portrait._process(30)
  check(portrait.elapsed == elapsed,"App backgrounding pauses resident animations")
  game.paused_at = 0
  portrait.hide()
  portrait._process(30)
  check(portrait.elapsed == elapsed,"Photo mode pauses hidden residents")
  portrait.queue_free()
  await process_frame
 for entry in [["Nora",Art.NORA],["June",Art.JUNE],["Ben",Art.BEN],["Owen",Art.OWEN],["Kai",Art.KAI],["Ren",Art.REN]]:
  var portrait=ResidentPortrait.new()
  portrait.configure_work(entry[0],true)
  root.add_child(portrait)
  if entry[0]=="Nora":
   check(portrait.frame_index==1,"Nora waves once when the player arrives")
   portrait._process(4)
  var neutral=portrait.work_rest_frame
  if entry[0]!="Ben":
   portrait._process(240)
   check(not portrait.is_processing() and portrait.frame_index==0,"The resident stays settled through a long visit: "+entry[0])
   portrait.queue_free()
   await process_frame
   continue
  check(portrait.frame_index==neutral and portrait.next_change>=34,"Ben rests between demonstrations")
  for offset in [1,2,3]:
   portrait._process(portrait.next_change+.01)
   check(portrait.frame_index==(neutral+offset)%3,"Each work gesture plays in order for "+entry[0])
   check(portrait.texture.get_size()==portrait.frames[0].get_size(),"Work gestures keep the resident's scale")
  check(portrait.next_change>=34,"The resident rests between work cycles")
  game.set_reduce_motion(true,false)
  portrait._process(60)
  check(portrait.frame_index==neutral,"Reduce Motion holds the work illustration")
  game.set_reduce_motion(false,false)
  portrait.queue_free()
  await process_frame
 var greeting = load("res://scripts/location_greeting.gd").new()
 greeting.texture = Art.KAI
 greeting.character_name = "Kai"
 greeting.text = "Welcome!"
 greeting.duration = 0.01
 root.add_child(greeting)
 await create_timer(0.8).timeout
 check(is_instance_valid(greeting) and greeting.get_child(0).visible and not greeting.get_child(1).visible,"Residents stay on location after the speech bubble fades")
 greeting.queue_free()
 for lanes in AmbientLife.LANES.values():
  for lane in lanes:
   check(lane.z > lane.x and is_equal_approx(lane.y,lane.w),"All boats move in the same direction without vertical rocking")
 for regions in root.get_node("Daylight").TREE_TOPS.values():
  for region in regions:
   check(region.y+region.w <= 0.4,"Wind never animates foreground flowers or bushes")
 await check_portrait_input()
 print("Calm motion and resident checks: ","PASS" if failures == 0 else "FAIL")
 quit(0 if failures == 0 else 1)
