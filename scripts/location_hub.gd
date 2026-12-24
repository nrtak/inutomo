class_name LocationHub
extends VBoxContainer

var host: Control
var location = "Puppy Club"
var wallet: Label
var description: CommandHint
var feedback: CommandHint
var buy_buttons: Dictionary = {}
var groom_button: Button
var health_button: Button
var primary_actions: Container
var portrait_dock: bool
var dock_panel: PanelContainer
var stage_space: Control
var unavailable: Label
var choices: GridContainer
var beach_scroll: ScrollContainer
var beach_content: VBoxContainer
var talk_button: Button
var plans_mode = false
var secondary_store: VBoxContainer
var shell_patch: TextureButton
var invitation_ball: TextureButton

static func plans_title(place: String) -> String:
 return {"Vet Clinic":"Care & health records","Shop":"Picks & errands","Park":"Park plans","Beach":"Walks & beach plans","Harbor":"Harbor stories","Keeper’s Cottage":"Cottage plans","Lighthouse":"Lighthouse plans","Lighthouse Room":"Lookout plans","Puppy Club":"Neighbor requests"}.get(place,place+" plans")

func _ready() -> void:
 set_process(false)
 set_meta("screen_layout_manual",true)
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_theme_constant_override("separation", 8)
 portrait_dock = host.size.y > host.size.x and not plans_mode
 var scroll = ScrollContainer.new()
 beach_scroll = scroll
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 var content = UI.column(10)
 beach_content = content
 content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.add_child(content)
 if portrait_dock:
  stage_space = Control.new()
  stage_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
  stage_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
  dock_panel = UI.card()
  var paper=dock_panel.get_theme_stylebox("panel").duplicate()
  paper.set_border_width_all(0)
  paper.set_corner_radius_all(40)
  paper.bg_color=BeachStyle.PAPER
  paper.content_margin_top=6
  paper.content_margin_bottom=6
  dock_panel.add_theme_stylebox_override("panel",paper)
  content.add_theme_constant_override("separation",5)
  add_child(stage_space)
  add_child(dock_panel)
  dock_panel.add_child(scroll)
 else:
  var row = HBoxContainer.new()
  row.mouse_filter = Control.MOUSE_FILTER_IGNORE
  row.size_flags_vertical = Control.SIZE_EXPAND_FILL
  add_child(row)
  if plans_mode:
   var panel=UI.card()
   panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
   panel.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
   row.add_child(panel)
   panel.add_child(scroll)
   content.minimum_size_changed.connect(func(): scroll.custom_minimum_size.y=minf(content.get_combined_minimum_size().y,host.size.y*.65))
  else:
   var spacer=Control.new()
   spacer.mouse_filter=Control.MOUSE_FILTER_IGNORE
   spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL
   row.add_child(spacer)
   row.add_child(scroll)
   var air=Control.new()
   air.name="BeachBreathingRoom"
   air.mouse_filter=Control.MOUSE_FILTER_IGNORE
   content.add_child(air)
 wallet = UI.label("", 23)
 wallet.visible = false
 content.add_child(wallet)
 description = UI.hint_label("", 23)
 description.visible = false
 content.add_child(description)
 feedback = UI.hint_label("", 21)
 feedback.minimum_size_changed.connect(func(): arrange_beach.call_deferred())
 beach_scroll.resized.connect(func(): arrange_beach.call_deferred())
 feedback.visible = false
 if portrait_dock:
  feedback.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 elif location == "Lighthouse":
  var note = UI.style(Color("fff6e4"))
  note.content_margin_left = 12
  note.content_margin_right = 12
  note.content_margin_top = 8
  note.content_margin_bottom = 8
  feedback.add_theme_stylebox_override("normal", note)
 content.add_child(feedback)
 primary_actions = GridContainer.new() if portrait_dock else UI.column(10)
 content.add_child(primary_actions)
 choices = GridContainer.new()
 choices.columns = 1
 choices.add_theme_constant_override("v_separation", 10)
 content.add_child(choices)
 unavailable = UI.label("", 21, UI.TEAL)
 content.add_child(unavailable)
 if location == "Harbor" and not Game.life.story.get("welcome", false):
  IslandStory.advance(Game, "welcome")
 if location == "Keeper’s Cottage" and not Game.life.story.get("met_keeper", false):
  IslandStory.advance(Game, "meet")
 match location:
  "Harbor":
   description.text = "The ferry brings supplies and new island stories."
   wallet.visible = false
   var story: Dictionary = Game.life.story
   if not story.get("welcome", false):
    add_primary("Meet Owen", UI.resident_icon(Art.OWEN), harbor_welcome)
   elif not story.get("kit", false):
    add_primary("Collect lantern kit", preload("res://assets/manga/ui/lantern.svg"), story_action.bind("kit"))
   elif story.get("lantern", false) and not story.get("repair_supplies", false):
    add_primary("Collect repair crate", preload("res://assets/manga/ui/menu_bag.svg"), story_action.bind("repair_supplies"))
   elif story.get("beacon_checked",false):
    add_primary("Lighthouse",UI.place_icon("Lighthouse"),host.request_page.bind("Lighthouse"))
   else:
    add_primary("Visit Cottage", UI.place_icon("Keeper’s Cottage"), host.request_page.bind("Keeper’s Cottage"))
   if story.get("welcome", false):
    pass
   else:
    add_choice("Visit Cottage", UI.place_icon("Keeper’s Cottage"), host.request_page.bind("Keeper’s Cottage"))
   add_choice("Parcels", preload("res://assets/manga/ui/menu_bag.svg"), host.show_page.bind("Life:Deliveries"), Color("c8eddd"))
   feedback.text = IslandStory.next_step(Game).text
  "Keeper’s Cottage":
   description.text = "Ren keeps a welcoming light beside the coastal path."
   wallet.visible = false
   var story: Dictionary = Game.life.story
   if not story.get("met_keeper", false):
    add_primary("Meet Ren", UI.resident_icon(Art.REN), meet_ren)
   elif not story.get("kit", false):
    add_primary("Visit Harbor", UI.place_icon("Harbor"), host.request_page.bind("Harbor"))
   elif not story.get("delivered", false):
    add_primary("Deliver lantern kit", preload("res://assets/manga/ui/lantern.svg"), story_action.bind("deliver"))
   elif not story.get("lantern", false):
    add_primary("Prepare lantern", preload("res://assets/manga/ui/sunset.svg"), story_action.bind("lantern"))
   elif not story.get("beacon_checked", false):
    var step = IslandStory.restoration_step(Game)
    if step.place != location:
     add_primary(step.button, UI.place_icon(step.place), host.request_page.bind(step.place))
    else:
     add_primary(step.button, preload("res://assets/manga/ui/sunset.svg"), story_action.bind(step.action))
   else:
    add_primary("Visit lighthouse", UI.place_icon("Lighthouse"), host.enter_lighthouse)
   if story.get("met_keeper", false) and not story.get("lantern", false):
    pass
   elif not story.get("lantern",false) or story.get("beacon_checked",false) or IslandStory.restoration_step(Game).place!="Harbor":
    add_choice("Visit Harbor", UI.place_icon("Harbor"), host.request_page.bind("Harbor"))
   add_choice("Story Journal", preload("res://assets/manga/ui/menu_journal.svg"), host.request_page.bind("Journal"))
   feedback.text = IslandStory.next_step(Game).text
  "Park":
   description.text = "An open plaza for little paws and bouncy balls."
   var text = "Resume Fetch" if Game.has_outing("Fetch") else "Play Fetch"
   add_primary(text, preload("res://assets/manga/ui/play.svg"), host.start_activity.bind("Fetch"), Color("c8eddd"))
   add_choice("Scent trail", preload("res://assets/manga/ui/leaf.svg"), host.start_scent_trail, Color("fff0bd"))
   add_choice("Training", preload("res://assets/manga/ui/training_treat.svg"), host.request_page.bind("Moment:Recall"), Color("f9d8e2"))
   feedback.text = "Three throws. Earn island coins."
  "Beach":
   add_primary("Find shells", beach_picture(0), open_shell_hunt.bind(false), Color("f9d8e2"))
   add_primary("Beach cleanup", beach_picture(1), host.open_beach_activity.bind("Cleanup"), Color("c8eddd"))
   add_primary("Sand fetch", beach_picture(2), host.open_beach_activity.bind("Sand Fetch"), Color("c2ecf4"))
   add_choice("Resume Walk" if Game.has_outing("Walk") else "Go for a walk", preload("res://assets/manga/ui/beach_leaf.svg"), host.start_activity.bind("Walk"),BeachStyle.PAPER)
  "Puppy Club":
   description.text = "Meet Nora and your island friends."
   wallet.visible = false
   add_primary(("Cozy playdate" if IslandWeather.current()=="Light rain" else "Puppy playdate"), preload("res://assets/manga/ui/heart.svg"), host.show_page.bind("Life:Playdate"))
   add_primary("Meet the dogs", preload("res://assets/manga/ui/club.svg"), host.show_page.bind("Life:Dog Friends"), Color("c2ecf4"))
   if portrait_dock:
    add_choice("Island Welcome Day",preload("res://assets/manga/ui/heart.svg"),host.request_page.bind("Life:Welcome Day"))
    add_choice("Neighbor festivals",preload("res://assets/manga/ui/sunset.svg"),host.request_page.bind("Life:Events"))
    add_choice("Island stories",preload("res://assets/manga/ui/menu_journal.svg"),host.request_page.bind("Life:Stories"))
   else: add_primary("Club events & stories", preload("res://assets/manga/ui/sunset.svg"), host.show_page.bind("Life:Club Plans"), Color("fff0bd"))
   if IslandFestivals.fairground_open(Game):
    add_choice("Visit the Fairground",preload("res://assets/manga/ui/club.svg"),host.request_page.bind("Fairground"))
  "Fairground":
   var gathering=IslandFestivals.featured()
   var today=IslandFestivals.EVENTS[gathering]
   add_primary(today.name,load("res://assets/manga/ui/"+today.icon+".svg"),host.request_page.bind("Festival:"+gathering),Color("fff0bd"))
   var guest=IslandFestivals.fair_guest()
   var stall=IslandFestivals.FAIR_STALLS[guest]
   add_primary(stall[0],Art.speaker_face(guest),func(): host.show_resident(IslandFestivals.PORTRAITS[guest],guest,stall[0],stall[1]),Color("c8eddd"))
   var season=IslandJourney.available_season(Game)
   if season!="" and Game.life.adventure.hosting=="":
    add_primary("Host a gathering",preload("res://assets/manga/ui/welcome_ribbon.svg"),host_gathering,Color("f9d8e2"))
   elif season!="" and IslandJourney.hosting_finale(Game)!=gathering:
    add_primary("Hosting plans",preload("res://assets/manga/ui/menu_journal.svg"),host.request_page.bind("Life:Daily"))
   if not Game.life.memories.has("fair_pennant"):
    var pennant=add_primary("Sign pennant",preload("res://assets/manga/ui/welcome_ribbon.svg"),hang_pennant,Color("f9d8e2"))
    pennant.name="WelcomePennant"
  "Shop":
   add_primary("Food & treats", preload("res://assets/manga/ui/feed.svg"), host.browse_shop.bind("Food"), Color("ffdfb5"))
   add_primary("Toys & care", preload("res://assets/manga/ui/play.svg"), host.browse_shop.bind("Toys"), Color("c8eddd"))
   add_primary("Style & comfort", preload("res://assets/manga/ui/bandana_coral.svg"), host.browse_shop.bind("Accessories"), Color("f9d8e2"))
   add_choice("Daily picks", preload("res://assets/manga/ui/welcome_ribbon.svg"), host.browse_shop.bind("Featured"))
  "Vet Clinic":
   description.text = "Checkups, treatment and supplies."
   health_button = add_primary("Free checkup", UI.place_icon("Vet Clinic"), clinic_main_action, Color("c2ecf4"))
   groom_button = add_choice("Grooming", preload("res://assets/manga/ui/care.svg"), groom, Color("c8eddd"))
   add_choice("Supplies", preload("res://assets/manga/ui/medicine.svg"), host.request_page.bind("Vet Supplies"), Color("f9d8e2"))
   add_choice("Rest at Home", preload("res://assets/manga/ui/rest.svg"), rest_at_home, Color("e1d9f6"))
   add_choice("Health history", preload("res://assets/manga/ui/menu_journal.svg"), host.show_page.bind("Life:Health Record"), Color("ffdfb5"))
  "Lighthouse":
   if IslandAdventure.tower_open(Game):
    add_primary("Visit observation room", UI.place_icon("Lighthouse"), host.enter_lighthouse)
   else:
    feedback.text = "Help Ren restore the cottage to open the lighthouse."
    add_primary("Visit Ren", UI.place_icon("Keeper’s Cottage"),host.request_page.bind("Keeper’s Cottage"))
   add_choice("Island map", preload("res://assets/manga/ui/island.svg"), host.show_page.bind("Island"))
  "Lighthouse Room":
   add_primary("Take a keepsake photo", preload("res://assets/manga/ui/beach_camera.svg"),host.open_photo_mode, Color("f9d8e2"))
 if Game.life.welcome_day.started and not Game.life.welcome_day.celebrated:
  if location == "Shop" and not Game.life.welcome_day.treats:
   add_choice("Pack picnic treats", Goods.picture("Treat"), prepare_picnic, Color("fff0bd"))
  elif location in ["Park", "Beach"]:
   add_choice("Welcome Day plans", preload("res://assets/manga/ui/heart.svg"), host.request_page.bind("Life:Welcome Day"), Color("fff0bd"))
 Game.changed.connect(refresh)
 if location == "Keeper’s Cottage" and (not Game.life.story.get("path_repaired",false) or "Sea glass" in Game.life.keepsakes):
  add_choice("Explore with Ren", preload("res://assets/manga/ui/sea_glass.svg"), host.request_page.bind("Moment:Cottage"), Color("c8eddd"))
 if location == "Lighthouse":
  add_choice("Gather with friends", preload("res://assets/manga/ui/heart.svg"), host.request_page.bind("Moment:Lighthouse"), Color("f9d8e2"))
 if (portrait_dock or location!="Puppy Club") and Game.life.delivery.recipient != "" and IslandLife.delivery_info(Game).place == location:
  add_choice("Deliver parcel", preload("res://assets/manga/ui/menu_bag.svg"), deliver_parcel, Color("fff0bd"))
 if Game.life.connections.mystery<5 and ((location=="Puppy Club" and portrait_dock) or (location!="Puppy Club" and IslandConnections.mystery_step(Game).place==location)):
  var mystery = IslandConnections.mystery_step(Game)
  var button = add_choice(mystery.button,load("res://assets/manga/ui/"+mystery.icon+".svg"),mystery_action,Color("fff0bd"))
  button.set_meta("mystery",true)
 var featured_id=IslandFestivals.featured()
 var featured=IslandFestivals.EVENTS[featured_id]
 if location==featured.place and (portrait_dock or location!="Puppy Club"):
  add_choice(featured.name,load("res://assets/manga/ui/"+featured.icon+".svg"),host.request_page.bind("Festival:"+featured_id),Color("fff0bd"))
 if IslandSurprises.ready_at(Game,location):
  var request=IslandSurprises.REQUESTS[Game.life.surprises.kind]
  add_choice("Return "+request.object,load("res://assets/manga/ui/"+request.icon+".svg"),complete_neighbor_request,Color("c8eddd"))
 if portrait_dock: organize_dock()
 else: organize_actions()
 feedback.visible = location == "Lighthouse" and not feedback.text.is_empty()
 refresh()
 if plans_mode:
  host.resized.connect(arrange_beach)
  arrange_beach.call_deferred()
  return
 show_greeting()
 host.habitat.present_location_dog()
 if location=="Fairground" and Game.life.memories.has("fair_pennant"):
  var banner=TextureRect.new()
  banner.name="SignedPawPrint"
  banner.texture=preload("res://assets/manga/ui/club.svg")
  banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
  banner.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  banner.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  var backdrop=host.habitat.background
  backdrop.add_child(banner)
  var hang=func():
   var source=backdrop.texture.get_size()
   var drawn=source*maxf(backdrop.size.x/source.x,backdrop.size.y/source.y)
   banner.size=Vector2.ONE*drawn.x*.032
   banner.position=(backdrop.size-drawn)*.5+drawn*Vector2(.743,.254)-banner.size*.5
  backdrop.resized.connect(hang)
  hang.call()
 if location=="Beach": add_shell_patch()
 if location=="Park" and not Game.has_outing("Fetch"):
  add_invitation_ball()
 if is_instance_valid(invitation_ball):
  set_process(true)
  host.resized.connect(set_process.bind(true))
 if not Game.resting:
  host.habitat.puppy.napping=false
  var pup=host.habitat.puppy
  if location=="Shop" or location==IslandConnections.favorite_place(Game):
   pup.welcome_listen=1.6
  pup.notice_point(pup.position-Vector2(100,0))
 host.resized.connect(arrange_beach)
 arrange_beach.call_deferred()

func add_invitation_ball() -> void:
 var greeting=host.world_host.get_node("LocationGreeting")
 host.habitat.puppy.offers_fetch=true
 if Game.can_explore(): host.habitat.puppy.arrival_frame=7
 invitation_ball=TextureButton.new()
 invitation_ball.name="FetchInvitation"
 invitation_ball.ignore_texture_size=true
 invitation_ball.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
 invitation_ball.tooltip_text="Roll the ball"
 invitation_ball.accessibility_name="Roll the ball to "+Game.puppy_name
 invitation_ball.size=Vector2(76,76)
 greeting.add_child(invitation_ball)
 invitation_ball.visible=Game.can_explore()
 invitation_ball.pressed.connect(func():
  if host.has_open_overlay() or not Game.can_explore(): return
  host.start_activity("Fetch")
  if host.page=="Fetch": host.body.get_child(0).roll_invitation_ball()
 )

func _process(_delta: float) -> void:
 if plans_mode or not is_instance_valid(host) or not is_instance_valid(host.habitat) or host.page!=location: return
 if Game.paused_at>0 or host.has_open_overlay(): return
 var room=host.habitat
 var dog=room.puppy
 if location=="Park" and not Game.can_explore():
  dog.arrival_frame=-1
  if is_instance_valid(invitation_ball): invitation_ball.hide()
  set_process(false)
  return
 if location=="Park" and is_instance_valid(invitation_ball):
  # The dog draws the toy under its muzzle. Only the hit target lives in the HUD.
  dog.arrival_frame=7
  invitation_ball.show()
  var center=dog.action_item.global_position if dog.action_item.visible else room.world.to_global(dog.fetch_muzzle())
  invitation_ball.position=invitation_ball.get_parent().get_global_transform().affine_inverse()*center-invitation_ball.size*.5

func add_shell_patch() -> void:
 var greeting=host.world_host.get_node("LocationGreeting")
 shell_patch=TextureButton.new()
 shell_patch.name="ShellInSand"
 shell_patch.tooltip_text="Look in the sand"
 shell_patch.accessibility_name="Look in the sand"
 shell_patch.material=UI.art_cutout()
 shell_patch.size=Vector2(92,88)
 greeting.add_child(shell_patch)
 var shell=MomentArt.prop("Shell")
 shell_patch.draw.connect(func():
  var area=Rect2(Vector2(17,24),Vector2(58,38))
  shell_patch.draw_texture_rect_region(shell,area,Rect2(Vector2.ZERO,shell.get_size()*Vector2(1,.58)))
  shell_patch.draw_polyline(PackedVector2Array([Vector2(10,59),Vector2(30,62),Vector2(62,62),Vector2(82,58)]),Color("c6a079"),2.0,true)
 )
 var dog=host.habitat.puppy
 var arrange_patch=func():
  if not is_instance_valid(dog) or not is_instance_valid(shell_patch) or not shell_patch.is_inside_tree(): return
  var paws=dog.global_position-greeting.global_position
  var dog_width=dog.screen_width_limit if greeting.size.y>greeting.size.x else dog.portrait_width
  var portrait=greeting.size.y>greeting.size.x
  shell_patch.position=paws+Vector2(dog_width*(-.42 if portrait else .48),8 if portrait else -26)-shell_patch.size*.5
 greeting.resized.connect(func(): arrange_patch.call_deferred())
 arrange_patch.call_deferred()
 shell_patch.visible=Game.can_explore()
 shell_patch.pressed.connect(open_shell_hunt.bind(true))
 var cue=shell_patch.create_tween()
 cue.tween_interval(1.3)
 cue.tween_callback(shell_cue.bind("Tilt",.85))
 cue.tween_interval(1.0)
 cue.tween_callback(shell_cue.bind("Sniff",2.0))

func shell_cue(pose: String, duration: float) -> void:
 if is_instance_valid(shell_patch) and shell_patch.is_visible_in_tree() and Game.paused_at<=0 and not host.has_open_overlay() and Game.can_explore():
  var dog=host.habitat.puppy
  dog.notice_point(shell_patch.global_position+shell_patch.size*.5)
  dog.begin_expression(pose,duration)

func open_shell_hunt(from_sand: bool) -> void:
 if host.page!="Beach" or not Game.can_explore() or Game.paused_at>0: return
 host.request_page("Moment:Beach")
 var hunt=host.world_host.get_node_or_null("IslandMomentView")
 if is_instance_valid(hunt):
  hunt.uncover_on_arrival=from_sand
  hunt.begin()

# Keep the everyday activities together. Requests appear only while they are available.
func organize_dock() -> void:
 var daily_actions={
  "Park":["Scent trail","Training"], "Shop":["Daily picks"],
  "Vet Clinic":["Grooming","Supplies","Health history"], "Harbor":["Parcels"],
  "Puppy Club":["Neighbor festivals","Island stories"],
  "Keeper’s Cottage":["Explore with Ren","Story Journal"], "Beach":["Go for a walk","Resume Walk"],
  "Lighthouse":["Gather with friends"]
 }
 for button in choices.get_children():
  if location=="Lighthouse" and button.text=="Island map":
   choices.remove_child(button)
   button.queue_free()
  elif button.text in daily_actions.get(location,[]):
   button.reparent(primary_actions)
 # Give a current errand a slot without adding a second row.
 for button in choices.get_children():
  if button.text not in ["Pack picnic treats","Deliver parcel","Bring the star home"]: continue
  if primary_actions.get_child_count()>=4: primary_actions.get_child(-1).reparent(choices)
  button.reparent(primary_actions)
  break
 for grid in [primary_actions,choices]:
  grid.visible=grid.get_child_count()>0
  if not grid.visible: continue
  grid.columns=mini(grid.get_child_count(),clampi(int((host.size.x-UI.safe_insets().left-UI.safe_insets().right)/150),2,4))
  grid.add_theme_constant_override("h_separation",10)
  grid.add_theme_constant_override("v_separation",8)
  for button in grid.get_children(): dock_tile(button)
 # The first row stays in one place as symptoms and notices change.
 beach_content.move_child(feedback,primary_actions.get_index()+1)
 if choices.get_child_count()>0: add_today_menu()
 beach_content.minimum_size_changed.connect(arrange_beach.call_deferred)

func dock_tile(button: Button) -> void:
 button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var caption: Label=button.get_meta("caption")
 if button==talk_button:
  var picture=button.get_meta("picture")
  picture.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
  picture.offset_left=10
  picture.offset_right=55
  picture.offset_top=9
  picture.offset_bottom=-9
  caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  caption.offset_left=66
  caption.offset_right=-9
  caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
  caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
  caption.add_theme_font_size_override("font_size",24)
 else:
  UI.style_action_tile(button)
  caption.text={"Puppy playdate":"Playdate","Cozy playdate":"Playdate","Meet the dogs":"Meet dogs","Island stories":"Stories","Style & comfort":"Style & beds","Health history":"Records","Daily parcel":"Parcel","Neighbor festivals":"Festivals","Island Welcome Day":"Welcome Day","Visit the Fairground":"Fairground"}.get(button.text,button.text)
  if button==groom_button: caption.text="Groom\n12 coins"
  var picture: Control=button.get_meta("picture")
  if button.get_parent()==primary_actions:
   caption.text={"Pack picnic treats":"Pack treats","Deliver parcel":"Deliver","Bring the star home":"Return star","Host a gathering":"Host","Hosting plans":"Hosting","Food & treats":"Treats","Toys & care":"Toys","Style & beds":"Style","Go for a walk":"Walk","Resume Walk":"Resume","Beach cleanup":"Cleanup","Health history":"Records","Visit observation room":"Lookout","Take a keepsake photo":"Photo","Explore with Ren":"Explore","Collect lantern kit":"Lantern kit","Collect repair crate":"Repair crate"}.get(caption.text,caption.text)
   var key={"Festivals":"Events","Treats":"Feed","Toys":"Play","Play Fetch":"Play","Resume Fetch":"Play","Records":"Stories","Story Journal":"Stories","Grooming":"Care","Parcels":"Bag"}.get(caption.text,caption.text)
   UI.dock_icon(button,"Care" if button==groom_button else key)
   if caption.text.length()>10: caption.add_theme_font_size_override("font_size",20)
   if button==groom_button:
    caption.add_theme_font_size_override("font_size",18)
    caption.offset_top=-52
   if key=="Events" and Game.life.festivals[IslandFestivals.featured()].claimed<IslandLife.today():
    UI.event_dot(button)
  else:
   UI.toolbar_action(button)
   picture.hide()
   button.custom_minimum_size.y=62
   caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
   caption.add_theme_color_override("font_color",UI.TEAL_INK)
   caption.add_theme_font_size_override("font_size",19)
 button.accessibility_name=button.text if button!=groom_button else "Groom for 12 coins"
 if button==groom_button: button.tooltip_text=button.accessibility_name

func organize_actions() -> void:
 var all=primary_actions.get_children()+choices.get_children()
 var main: Array[Button]=[]
 var extra: Array[Button]=[]
 var compact: Array[Button]=[]
 var first=primary_actions.get_child(0) if primary_actions.get_child_count()>0 else null
 for button in all:
  var core=false
  match location:
   "Puppy Club": core=button.get_parent()==primary_actions
   "Beach":
    core=button.get_parent()==primary_actions
    if button.text in ["Go for a walk","Resume Walk"]: compact.append(button); continue
   "Park": core=button==first or button.text in ["Training","Scent trail"]
   "Shop": core=button.get_parent()==primary_actions
   "Vet Clinic": core=button==health_button or button==groom_button or button.text=="Supplies"
   "Harbor": core=button==first or button.text=="Parcels"
   "Keeper’s Cottage": core=button==first or button.text=="Explore with Ren"
   "Lighthouse":
    if button.text=="Island map": button.queue_free(); continue
    core=true
   "Lighthouse Room","Fairground": core=true
  if core: main.append(button)
  else: extra.append(button)
 if location=="Beach" and not extra.is_empty():
  extra=compact+extra
  compact.clear()
 secondary_store=UI.column()
 secondary_store.visible=false
 add_child(secondary_store)
 for button in all:
  if not button.is_queued_for_deletion(): button.reparent(secondary_store)
 if plans_mode:
  for button in extra: button.reparent(primary_actions)
  if extra.is_empty():
   description.text="The main activities are on the arrival screen."
   description.visible=true
 else:
  for button in main: button.reparent(primary_actions)
  for button in compact: button.reparent(choices)
  if extra.size()==1:
   extra[0].reparent(choices)
  elif not extra.is_empty():
   var action=host.request_page.bind("Plans:"+location)
   if main.size()<3: add_primary(plans_title(location),preload("res://assets/manga/ui/menu_journal.svg"),action,Color("fff0bd"))
   else: add_choice(plans_title(location),preload("res://assets/manga/ui/menu_journal.svg"),action,Color("fff0bd"))

func add_primary(text: String, picture: Texture2D, action: Callable, color: Color = Color("c8eddd")) -> Button:
 var button = UI.location_button(text, picture, action, color)
 button.custom_minimum_size = Vector2(380, 112)
 primary_actions.add_child(button)
 BeachStyle.style_button(button,color)
 return button

func add_choice(text: String, picture: Texture2D, action: Callable, color: Color = Color("f9d8e2")) -> Button:
 var button = UI.location_button(text, picture, action, color)
 button.custom_minimum_size = Vector2(380, 72)
 button.add_theme_font_size_override("font_size", 22)
 choices.add_child(button)
 BeachStyle.style_button(button,color)
 return button

func arrange_beach() -> void:
 if not is_instance_valid(beach_scroll) or not is_instance_valid(primary_actions):
  return
 if portrait_dock:
  # Reserve a fixed strip at the bottom. Fit the icons to the space left by
  # health/lock messages, so the message is visible and paws stay on the floor.
  var note_height=0.0
  for note in [feedback,unavailable]:
   if note.visible: note_height+=note.get_combined_minimum_size().y+beach_content.get_theme_constant("separation")
  var tile_height=clampi(floori(BeachStyle.DOCK_CONTENT_HEIGHT-note_height),100,154)
  for button in primary_actions.get_children():
   if button.custom_minimum_size.y!=tile_height:
    UI.size_dock_icon(button,tile_height)
  beach_scroll.custom_minimum_size.y=tile_height+note_height
  return
 var width = BeachStyle.column_width(host.size,UI.safe_insets())
 if plans_mode:
  beach_scroll.custom_minimum_size.x=0
  beach_content.custom_minimum_size.x=0
  for button in primary_actions.get_children():
   flat_row(button)
   button.custom_minimum_size=Vector2(0,84)
   button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  return
 beach_scroll.custom_minimum_size.x = width
 beach_content.custom_minimum_size.x = width
 var air=beach_content.get_node_or_null("BeachBreathingRoom")
 if air!=null:
  air.custom_minimum_size.y = clampf(host.size.y-560,32,160) if location=="Lighthouse" else 32
  if location=="Vet Clinic" and feedback.visible: air.custom_minimum_size.y=8
 var primary_height=100.0 if host.size.y<690 else 112.0
 if beach_scroll.size.y>0 and primary_actions.get_child_count()>0:
  var fixed=0.0
  var visible_children=0
  for child in beach_content.get_children():
   if not child.visible: continue
   visible_children+=1
   if child in [primary_actions,choices]: continue
   fixed+=68.0 if child==talk_button else child.get_combined_minimum_size().y
  fixed+=maxi(0,visible_children-1)*10+maxi(0,primary_actions.get_child_count()-1)*10
  fixed+=choices.get_child_count()*72+maxi(0,choices.get_child_count()-1)*10
  primary_height=clampf((beach_scroll.size.y-fixed)/primary_actions.get_child_count(),72,primary_height)
 for button in primary_actions.get_children()+choices.get_children():
  button.custom_minimum_size=Vector2(width,primary_height if button.get_parent()==primary_actions else 72)
  var caption=button.get_meta("caption")
  caption.add_theme_font_size_override("font_size",23 if width<350 else 25)
 if is_instance_valid(talk_button):
  talk_button.custom_minimum_size=Vector2(width,68)
  var picture=talk_button.get_meta("picture")
  var caption=talk_button.get_meta("caption")
  picture.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  picture.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
  picture.offset_left=14
  picture.offset_right=76
  picture.offset_top=8
  picture.offset_bottom=-8
  caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  caption.offset_left=90
  caption.offset_right=-12
  caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
  caption.add_theme_font_size_override("font_size",23)

func flat_row(button: Button) -> void:
 if button.has_meta("flat_row"): return
 button.set_meta("flat_row",true)
 var first=button.get_parent()==primary_actions and button.get_index()==0
 UI.style_control(button,Color("c2e5d8") if first and location=="Harbor" else Color("fffaf0"),true)

func refresh() -> void:
 var blocked = Game.activity_block_reason()
 if is_instance_valid(invitation_ball) and invitation_ball.visible!=blocked.is_empty(): set_process(true)
 if is_instance_valid(shell_patch): shell_patch.visible=blocked.is_empty()
 unavailable.text = blocked + "." if not blocked.is_empty() else ""
 unavailable.visible = location in ["Park", "Beach", "Puppy Club"] and not blocked.is_empty()
 if portrait_dock: unavailable.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 for button in primary_actions.get_children() + choices.get_children():
  if button.has_meta("mystery"):
   button.disabled = not IslandConnections.available(Game)
  if button.text in ["Play Fetch", "Resume Fetch", "Go for a walk", "Resume Walk", "Find shells", "Beach cleanup", "Sand fetch", "Puppy playdate", "Cozy playdate", "Scent trail", "Training"]:
   button.disabled = not blocked.is_empty()
   button.tooltip_text = blocked if not blocked.is_empty() else button.text
 if location == "Puppy Club":
  wallet.text = "Walks: %d    Fetch games: %d" % [Game.walks, Game.fetches]
 elif location == "Lighthouse":
  wallet.text = "Opens later"
 else:
  wallet.text = "Island coins: %d" % Game.coins
 for kind in buy_buttons:
  var owned = Game.items[kind]
  var full = owned >= (5 if kind == "Treat" else 1)
  UI.button_caption(buy_buttons[kind], "Owned" if full else "Buy " + kind)
  buy_buttons[kind].tooltip_text = "%d coins" % Game.PRICES[kind]
  buy_buttons[kind].disabled = full or Game.coins < Game.PRICES[kind]
 if is_instance_valid(health_button):
  UI.button_caption(health_button, "Free treatment" if PuppyHealth.unwell(Game) and Game.health.diagnosed and not Game.health.treated else "Free checkup")
  if portrait_dock: health_button.get_meta("caption").text="Treatment" if health_button.text=="Free treatment" else "Checkup"
  var treatment=health_button.text=="Free treatment"
  health_button.get_meta("picture").texture=preload("res://assets/manga/ui/medicine.svg") if treatment else UI.place_icon("Vet Clinic")
  health_button.accessibility_name=health_button.text
  health_button.tooltip_text=health_button.text
  feedback.text = PuppyHealth.clinic_hint(Game)
  feedback.visible = PuppyHealth.unwell(Game)
 if is_instance_valid(groom_button):
  groom_button.disabled = Game.coins < 12 or Game.needs.Cleanliness >= 99

func purchase(kind: String) -> void:
 feedback.text = Game.buy_item(kind)
 if not Game.save_error.is_empty():
  feedback.text = Game.save_error
 refresh()

func talk_to_nora() -> void:
 Game.meet_nora()
 host.show_resident(Art.NORA, "Nora", "Puppy Club organizer", IslandActivities.greeting(Game, "Nora", Game.personalize("Lovely to see you and Mochi!\n\nTry Fetch at the Park or a Walk at the Beach. Your Journal follows every little chapter.")))

func little_activity() -> void:
 feedback.visible = true
 feedback.text = Game.island_moment(location)
 if not Game.save_error.is_empty():
  feedback.text = Game.save_error

func checkup() -> void:
 host.show_resident(Art.LEAH, "Leah", "Veterinarian", Game.clinic_checkup(), Art.CLINIC_CHECK)

func groom() -> void:
 var before = Game.needs.Cleanliness
 var reply = Game.clinic_groom()
 refresh()
 if not Game.save_error.is_empty():
  reply = Game.save_error
 host.show_resident(Art.LEAH, "Leah", "Veterinarian", reply, Art.CLINIC_GROOM if Game.needs.Cleanliness>before and Game.save_error.is_empty() else null)

func talk_to_june() -> void:
 host.show_resident(Art.JUNE, "June", "Shopkeeper", IslandActivities.greeting(Game, "June", "Welcome! Treats, toys and little comforts await.\n\nTap a picture to learn more. Earn coins through Walks and Fetch."))

func talk_to_ben() -> void:
 host.show_resident(Art.BEN, "Ben", "Trainer", IslandActivities.greeting(Game, "Ben", Game.personalize("I'm Ben! Ready for Fetch?\n\nTap Throw in the green zone. Let Mochi bring the ball back. Three throws make a game!")))

func talk_to_owen() -> void:
 host.show_resident(Art.OWEN, "Owen", "Neighbor", IslandActivities.greeting(Game, "Owen", Game.personalize("Hi, I'm Owen! Lovely to meet you and Mochi.\n\nFind three treasures along the coast, then walk home. Your Journal keeps the memories.")))

func harbor_welcome() -> void:
 var reply = IslandStory.advance(Game, "welcome")
 host.show_resident(Art.OWEN, "Owen", "Harbor neighbor", reply)
 rebuild_story_actions()

func meet_ren() -> void:
 var reply = IslandStory.advance(Game, "meet")
 host.show_resident(Art.REN, "Ren", "Lighthouse keeper", reply)
 rebuild_story_actions()

func story_action(action: String) -> void:
 var completed_before=Game.life.story.get(action,false)
 var reply = IslandStory.advance(Game, action)
 if action in ["kit", "repair_supplies"]:
  host.show_resident(Art.OWEN, "Owen", "Harbor neighbor", reply)
 else:
  var polishing=action in ["lantern","lens_polished"] and not completed_before and Game.life.story.get(action,false) and Game.save_error.is_empty()
  host.show_resident(Art.REN, "Ren", "Lighthouse keeper", reply, null, "", polishing)
 rebuild_story_actions()

func rebuild_story_actions() -> void:
 host.call_deferred("location_story_refresh", location)

func clinic_main_action() -> void:
 if PuppyHealth.unwell(Game) and Game.health.diagnosed and not Game.health.treated:
  host.show_resident(Art.LEAH,"Leah","Veterinarian",PuppyHealth.treat(Game))
 else:
  checkup()

func health_guide() -> void:
 host.show_resident(Art.LEAH,"Leah","Veterinarian","If your puppy feels unwell, get a Free checkup. I treat illnesses and sore paws for free. Medicine or bandages from Supplies can also help after diagnosis. Rest at Home helps recovery.")

func deliver_parcel() -> void:
 var person: String = Game.life.delivery.recipient
 var portrait: Texture2D = {"Nora":Art.NORA, "Ben":Art.BEN, "Leah":Art.LEAH, "Ren":Art.REN}.get(person, Art.OWEN)
 var reply = IslandLife.deliver_parcel(Game, location)
 var delivered=not person.is_empty() and Game.life.delivery.recipient.is_empty()
 host.show_resident(portrait, person, "Parcel recipient", reply if Game.save_error.is_empty() else Game.save_error,null,Game.life.delivery.get("origin","Home") if delivered else "")

func rest_at_home() -> void:
 host.request_page("Home")
 if not Game.resting:
  Game.action("Rest")

func complete_neighbor_request() -> void:
 if not IslandSurprises.ready_at(Game,location): return
 if plans_mode:
  host.return_neighbor_item()
  return
 var origin: String=Game.life.surprises.get("origin","Home")
 var illustration=Art.june_with_basket() if Game.life.surprises.kind=="Basket" else null
 var person: String=IslandSurprises.REQUESTS[Game.life.surprises.kind].person
 var result=IslandSurprises.finish_request(Game,location)
 if result.ok: host.show_resident(IslandFestivals.PORTRAITS[person],person,"Island neighbor",result.text,illustration,origin,false,illustration!=null)

func talk_to_kai() -> void:
 host.show_resident(Art.KAI, "Kai", "Beach lifeguard", IslandActivities.greeting(Game, "Kai", Game.personalize("Hey, I'm Kai! Welcome to the beach.\n\nTry a Walk to find little shore treasures. Give Mochi a rest when those paws get tired. I'll keep an eye on the coast!")))

func show_greeting() -> void:
 for child in host.world_host.get_children():
  if child.name == "LocationGreeting":
   host.world_host.remove_child(child)
   child.queue_free()
 var people = {"Puppy Club":[Art.NORA,"Nora","Welcome! A playdate or an island event?"], "Park":[Art.BEN,"Ben","Ready to play? Try Fetch or practice a trick."], "Beach":[Art.KAI,"Kai","Welcome to the beach! What shall we try?"], "Shop":[Art.JUNE,"June","Welcome! Choose a shelf to browse."], "Vet Clinic":[Art.LEAH,"Leah","Free checkups and gentle care."], "Harbor":[Art.OWEN,"Owen","Welcome! Let’s help the island."], "Keeper’s Cottage":[Art.REN,"Ren","Good to see you. The light needs us."], "Lighthouse":[Art.REN,"Ren","Welcome to the lookout! Enjoy the sea breeze."], "Lighthouse Room":[Art.REN,"Ren","Welcome inside! Enjoy the island view."]}
 if location=="Fairground":
  var event=IslandFestivals.EVENTS[IslandFestivals.featured()]
  people[location]=[IslandFestivals.PORTRAITS[event.host],event.host,"We're setting up with "+str(event.neighbors[1])+" for the "+event.name+"!"]
 if location not in people:
  return
 var person = people[location]
 var greeting = load("res://scripts/location_greeting.gd").new()
 greeting.habitat=host.habitat
 greeting.activity_tray=dock_panel
 greeting.texture = person[0]
 greeting.scene_style = location
 greeting.character_name = person[1]
 var visits = maxi(1 if Game.life.friends.has(person[1]) else 0,int(host.arrival_visits.get(location, 0)))
 greeting.duration = 6.0 if visits == 0 else 3.5
 var repeats = ["Lovely to see you both!", "Welcome back! What shall we try?", "Ready for another little adventure?"]
 greeting.text = IslandWeather.greeting(person[1],person[2] if visits == 0 else repeats[visits % repeats.size()])
 if location=="Harbor" and Game.life.story.get("welcome",false):
  var step=IslandStory.next_step(Game)
  greeting.text="The light is working! Visit the lookout or take a parcel." if Game.life.story.get("beacon_checked",false) else str(step.text).get_slice(". ",0)
  if not Game.life.story.get("kit",false):
   greeting.text="Ren's lantern kit just arrived! Can you take it to his cottage?"
  elif step.place=="Harbor":
   greeting.text="I have the repair crate for Ren. Can you take it up to the cottage?"
  greeting.duration=6.0
 greeting.talk = func():
  var recent = IslandConnections.take_recent_greeting(Game,person[1])
  # The speech marker replaces the automatic greeting in portrait. Keep
  # special lines about previous visits available on the first tap.
  if portrait_dock and recent.is_empty() and greeting.has_meta("arrival_line"):
   recent=greeting.get_meta("arrival_line")
   greeting.remove_meta("arrival_line")
  var story = IslandAdventure.chapter(Game,person[1])
  host.show_resident(person[0],person[1],"Island friend",story if recent.is_empty() else recent+"\n\n"+story)
 if location=="Lighthouse Room":
  greeting.talk=func(): host.show_resident(Art.REN,"Ren","Lighthouse keeper","See the lens behind the rail? My father used to look for that light on his way home. On clear nights, you can see it from the ferry.")
 if has_local_request(): greeting.talk=offer_local_request
 if IslandSurprises.ready_at(Game,location): greeting.talk=complete_neighbor_request
 if location == "Beach" and visits == 0 and IslandWeather.current()=="Sunny":
  greeting.text = "A peaceful evening by the sea." if Daylight.current_period in ["Evening","Night","Late night"] else "A perfect day for the beach!"
 if location=="Puppy Club" and Game.life.moments.shell:
  greeting.text="Momo told us about your day at the beach!"
 if location=="Puppy Club":
  var friend=IslandAdventure.familiar_friend(Game)
  if friend in ["Milo","Pippin"]:
   greeting.text=friend+" came over to say hello!"
 greeting.text = IslandConnections.greeting(Game,person[1],greeting.text)
 var has_story_hint = location=="Harbor" and not Game.life.story.get("beacon_checked",false)
 if Game.life.welcome_day.started and not Game.life.welcome_day.celebrated:
  var picnic_line = WelcomeDay.greeting(Game,person[1],"")
  if not picnic_line.is_empty():
   greeting.text = picnic_line
   has_story_hint = true
 var open_greeting=not has_story_hint and not IslandSurprises.ready_at(Game,location)
 var remembered_toy: String=Game.life.shop_toy
 var recall_toy=location=="Shop" and open_greeting and not host.shop_toy_seen_this_visit and not remembered_toy.is_empty() and Game.items.get(remembered_toy,0)>0 and Game.life.toy_recall_day<IslandLife.today() and Game.can_explore()
 if recall_toy:
  greeting.text="Remember this "+Goods.ITEMS[remembered_toy].name.to_lower()+", "+Game.puppy_name+"?"
  host.shop_toy_seen_this_visit=true
  Game.life.toy_recall_day=IslandLife.today()
  Game.save_game()
 elif open_greeting:
  var recent=IslandConnections.recent_greeting(Game,person[1]) if portrait_dock else IslandConnections.take_recent_greeting(Game,person[1])
  if not recent.is_empty(): greeting.text=recent
  elif location==IslandConnections.favorite_place(Game) and int(Game.life.connections.arrivals.get(person[1],0))%3==2:
   greeting.text=IslandConnections.FAVORITE_LINES[location].replace("%s",Game.puppy_name)
 if location=="Vet Clinic" and PuppyHealth.unwell(Game): greeting.text=PuppyHealth.clinic_hint(Game)
 if location=="Fairground": greeting.text=person[2]
 if portrait_dock and greeting.text!=person[2] and greeting.text not in repeats and not Game.life.connections.recent_greetings.has(person[1]):
  greeting.set_meta("arrival_line",greeting.text)
 IslandConnections.arrive(Game,person[1])
 host.arrival_visits[location] = visits + 1
 if not Game.life.friends.has(person[1]):
  IslandLife.talk(Game,person[1])
 if location == "Puppy Club":
  Game.meet_nora()
 if location=="Vet Clinic": host.habitat.clinic_talk=greeting.talk
 host.world_host.add_child(greeting)
 if recall_toy:
  var visit=preload("res://scripts/shop_toy_visit.gd").new()
  visit.host=host
  visit.resident=greeting.get_child(0)
  visit.toy=remembered_toy
  visit.recall=true
  host.habitat.world.add_child(visit)
 if location=="Shop" and portrait_dock and not Game.items.get("TugRope",0):
  add_shelf_toy()
 if location=="Shop" and Game.life.surprises.found_basket and not plans_mode:
  var basket=TextureButton.new()
  basket.name="ReturnedBasket"
  basket.texture_normal=preload("res://assets/manga/goods/woven_picnic_basket.webp")
  basket.ignore_texture_size=true
  basket.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
  basket.tooltip_text="June's picnic basket"
  greeting.add_child(basket)
  var arrange_basket=func():
   var portrait=greeting.size.y>greeting.size.x
   var width=clampf(greeting.size.x*.15,88,130)
   basket.size=Vector2.ONE*width
   if portrait:
    # Rest on the floor at the right end of the cabinet, clear of June's
    # speech and the seated dog's ears even when the room is cropped.
    var source=Art.background("Shop",true).get_size()
    var drawn=source*maxf(greeting.size.x/source.x,greeting.size.y/source.y)
    var base=greeting.size.y*.5+drawn.y*.085
    basket.position=Vector2(greeting.size.x-width-16,base-width*.92)
   else:
    basket.position=greeting.size*Vector2(.53,.74)-basket.size*.5
  greeting.resized.connect(arrange_basket)
  arrange_basket.call()
  basket.pressed.connect(func(): host.show_resident(Art.JUNE,"June","Shopkeeper","Thanks for finding my picnic basket, "+Game.puppy_name+"!",Art.june_with_basket(),"",false,true))
 talk_button=UI.icon_button("Talk to "+person[1],Art.speaker_face(person[1]),greeting.talk,Color("e7dff2"),person[1])
 talk_button.name="ResidentConversation"
 talk_button.tooltip_text="Chat with "+person[1]+" about the island"
 if portrait_dock:
  stage_space.add_child(talk_button)
  var alert=IslandSurprises.ready_at(Game,location) or has_local_request() or (location=="Puppy Club" and not Game.life.welcome_day.celebrated)
  talk_button.get_meta("picture").hide()
  var caption=talk_button.get_meta("caption")
  caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  caption.text="!" if alert else "•••"
  caption.add_theme_color_override("font_color",Color("d64c3c") if alert else UI.PRIMARY)
  caption.add_theme_font_size_override("font_size",40 if alert else 28)
  talk_button.accessibility_name=talk_button.text
  talk_button.custom_minimum_size=Vector2(100,84)
  talk_button.size=talk_button.custom_minimum_size
  UI.pill(talk_button,BeachStyle.PAPER)
  var paper=talk_button.get_theme_stylebox("normal")
  paper.set_border_width_all(2)
  paper.border_color=UI.INK
  var tail=Polygon2D.new()
  tail.color=BeachStyle.PAPER
  tail.polygon=PackedVector2Array([Vector2(7,44),Vector2(-12,64),Vector2(15,60)])
  talk_button.add_child(tail)
  var outline=Line2D.new()
  outline.points=tail.polygon
  outline.default_color=UI.INK
  outline.width=2
  tail.add_child(outline)
  greeting.get_child(0).item_rect_changed.connect(place_talk_button.bind(greeting),CONNECT_DEFERRED)
  var speech=greeting.get_child(1)
  speech.item_rect_changed.connect(place_talk_button.bind(greeting),CONNECT_DEFERRED)
  speech.visibility_changed.connect(place_talk_button.bind(greeting),CONNECT_DEFERRED)
  stage_space.item_rect_changed.connect(place_talk_button.bind(greeting),CONNECT_DEFERRED)
  place_talk_button.call_deferred(greeting)
 else: beach_content.add_child(talk_button)

func place_talk_button(greeting: Control) -> void:
 if not is_instance_valid(greeting) or not is_visible_in_tree() or not is_instance_valid(talk_button): return
 var actor=host.habitat.clinic_station if location=="Vet Clinic" else greeting.get_child(0)
 if not is_instance_valid(actor): return
 var stage=stage_space.get_global_rect()
 var face=UI.speaker_face(actor,actor.get_global_rect())
 var x=clampf(face.end.x+22,stage.position.x,stage.end.x-talk_button.size.x)
 var y=clampf(face.get_center().y-talk_button.size.y*.6,stage.position.y,stage.end.y-talk_button.size.y)
 talk_button.global_position=Vector2(x,y)

func offer_local_request() -> void:
 if host.has_open_overlay(): return
 if not has_local_request():
  host.show_page(location)
  return
 var spec=IslandSurprises.REQUESTS[Game.life.surprises.kind]
 host.show_resident(null,spec.person,"Neighbor","Can you help me find "+spec.object+"?")
 var panel=host.resident_overlay.get_node("ConversationText")
 var row=UI.column(10)
 panel.content.add_child(row)
 var join=UI.button("I’ll help!",func():
  var answer=IslandSurprises.respond(Game,true,location)
  host.release_resident.call()
  if answer.ok: host.request_page(answer.page)
  else: host.show_feedback(answer.text)
 ,UI.PRIMARY)
 var later=UI.button("Maybe later",func():
  Game.life.surprises.deferred_day=IslandLife.today()
  Game.save_game()
  host.release_resident.call()
  host.show_page(location)
 ,BeachStyle.PAPER)
 for button in [join,later]:
  UI.pill(button,UI.PRIMARY if button==join else Color("f2e5d1"))
  button.custom_minimum_size=Vector2(0,72)
  button.add_theme_font_size_override("font_size",26)
  row.add_child(button)

func has_local_request() -> bool:
 var state=Game.life.surprises
 return state.get("deferred_day","")!=IslandLife.today() and not state.accepted and state.kind in IslandSurprises.REQUESTS and IslandSurprises.REQUESTS[state.kind].place==location and not IslandSurprises.info(Game).is_empty()

func add_shelf_toy() -> void:
 var toy=TextureButton.new()
 toy.name="ShelfToy"
 toy.accessibility_name="Tug rope, see price"
 toy.ignore_texture_size=true
 toy.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
 toy.texture_normal=Goods.picture("TugRope")
 stage_space.add_child(toy)
 var arrange=func():
  toy.size=Vector2.ONE*clampf(host.size.x*.17,80,124)
  toy.pivot_offset=toy.size*.5
  toy.rotation=.69
  toy.position=host.size*Vector2(.79,.311)-stage_space.global_position-toy.size*.5
 stage_space.item_rect_changed.connect(arrange)
 arrange.call()
 var offer=UI.card()
 offer.name="ShelfOffer"
 offer.hide()
 add_child(offer)
 var row=HBoxContainer.new()
 row.add_theme_constant_override("separation",12)
 offer.add_child(row)
 if host.size.x>=540:
  var icon=TextureRect.new()
  icon.texture=toy.texture_normal
  icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  icon.custom_minimum_size=Vector2(100,96)
  row.add_child(icon)
 var label=UI.control_caption("Tug rope\n%d coins" % Game.PRICES.TugRope,27,BeachStyle.PAPER)
 label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 row.add_child(label)
 var cancel=func():
  offer.hide()
  dock_panel.show()
  toy.disabled=false
 var buy=UI.button("Buy",func():
  if not offer.visible or host.has_open_overlay(): return
  cancel.call()
  var message=Game.buy_item("TugRope")
  if Game.items.get("TugRope",0)>0: toy.hide()
  host.show_feedback(message)
 ,UI.PRIMARY)
 UI.pill(buy,UI.PRIMARY)
 buy.name="BuyToy"
 buy.custom_minimum_size=Vector2(128,80)
 row.add_child(buy)
 var close=UI.button("×",cancel,BeachStyle.PAPER)
 close.size_flags_horizontal=Control.SIZE_SHRINK_END
 close.accessibility_name="Cancel purchase"
 close.custom_minimum_size=Vector2(72,72)
 UI.toolbar_action(close)
 row.add_child(close)
 toy.pressed.connect(func():
  if host.has_open_overlay(): return
  dock_panel.hide()
  offer.show()
  toy.disabled=true
 )

func add_today_menu() -> void:
 # Keep errands separate from the permanent four actions. Reuse their original
 # callbacks and availability checks when the player opens the list.
 var more=UI.button("Today ›",func(): pass)
 more.name="LocalPlans"
 UI.toolbar_action(more)
 more.custom_minimum_size=Vector2(114,64)
 more.add_theme_font_size_override("font_size",22)
 host.header.add_child(more)
 host.header.move_child(more,host.menu_button.get_index())
 visibility_changed.connect(func():
  if is_instance_valid(more): more.visible=is_visible_in_tree()
 )
 tree_exiting.connect(func():
  if is_instance_valid(more):
   more.hide()
   more.name="LeavingPlans"
   more.queue_free()
 )
 var panel=UI.card()
 panel.name="LocalOptions"
 stage_space.add_child(panel)
 panel.hide()
 panel.z_index=4
 choices.reparent(panel)
 choices.columns=1
 for action in choices.get_children():
  action.custom_minimum_size=Vector2(238,82)
  action.get_meta("caption").add_theme_font_size_override("font_size",22)
  action.pressed.connect(panel.hide)
 more.pressed.connect(func():
  if host.has_open_overlay(): return
  panel.visible=not panel.visible
  more.text="Close" if panel.visible else "Today ›"
  if panel.visible:
   panel.reset_size()
   panel.position=Vector2(stage_space.size.x-panel.size.x,10)
 )
 panel.visibility_changed.connect(func():
  if not panel.visible and is_instance_valid(more): more.text="Today ›"
 )

func beach_picture(index: int) -> Texture2D:
 return BeachStyle.activity_picture(index)

func host_gathering() -> void:
 if IslandJourney.start_hosting(Game):
  host.request_page("Life:Daily")
 else:
  host.show_feedback("A little rest or care first. The neighbors will wait.")

func hang_pennant() -> void:
 if not Game.can_explore():
  host.show_feedback("Your pennant will be here when your dog feels ready.")
  return
 if not IslandFestivals.fairground_open(Game) or not IslandMemories.unlock(Game,"fair_pennant"): return
 Game.save_game()
 host.show_page("Fairground")
 host.habitat.puppy.celebrate_success()
 host.show_feedback(Game.puppy_name+"'s paw print is on the welcome pennant!")

func prepare_picnic() -> void:
 var packed_before=Game.life.welcome_day.treats
 var reply = WelcomeDay.pack_treats(Game)
 var packing=not packed_before and Game.life.welcome_day.treats and Game.save_error.is_empty()
 host.show_resident(Art.JUNE, "June", "Shopkeeper", reply if Game.save_error.is_empty() else Game.save_error,null,"",packing)
 host.call_deferred("location_story_refresh", location)

func mystery_action(started_from: String = "") -> void:
 var step: int = Game.life.connections.mystery
 if step in [1,2,3]:
  host.request_page("Mystery")
  return
 var spec = IslandConnections.mystery_step(Game)
 var result = IslandConnections.advance_mystery(Game,step,location,-1,started_from if not started_from.is_empty() else (host.event_origin if plans_mode else location))
 host.show_resident(Art.NORA,"Nora","Puppy Club organizer",result.text if Game.save_error.is_empty() else Game.save_error,null,Game.life.connections.get("mystery_origin","Home") if result.ok and step==4 else "")
 if result.ok and step<4: rebuild_story_actions()
