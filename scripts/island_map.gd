extends Control
const PortraitIsland = preload("res://scripts/portrait_island.gd")
static var PORTRAIT_ART: Texture2D:
 get: return load("res://assets/manga/backgrounds/island_portrait.png")
var portrait_map = false
var sign_points = SIGN_POINTS
var foot_points = FOOT_POINTS
var landmarks = LANDMARKS
var host: Control
var selected = "Home"
var canvas: Control
var map_image: TextureRect
var sky_edge: TextureRect
var pins: Dictionary = {}
var map_rect = Rect2()
var map_dog: PuppyActor
var travelling = false
var travel_clock = 0.0
var travel_duration = 0.38
var route_ink: Line2D
var route_border: Line2D
var travel_path = PackedVector2Array()
var target_place = ""
const MAX_ZOOM = 3.0
const TAP_SLOP = 10.0
const MOUSE_POINTER = -1
var zoom_level = 1.0
var view_origin = Vector2.ZERO
var previous_view_size = Vector2.ZERO
var pointers: Dictionary = {}
var press_position = Vector2.ZERO
var can_tap = false
var pinch_span = 0.0
var pinch_zoom = 1.0
var pinch_anchor = Vector2.ZERO
var pan_hint: Label
var hint_time=0.0
var locate: Button
var explored=false
var signs: Dictionary = {}
const LANDMARKS = {
 "Home":Rect2(.145,.16,.15,.15),"Puppy Club":Rect2(.455,.07,.17,.24),
 "Shop":Rect2(.24,.42,.15,.18),"Vet Clinic":Rect2(.686,.38,.18,.18),
 "Lighthouse":Rect2(.86,.045,.10,.19),"Keeper’s Cottage":Rect2(.905,.198,.075,.095),
 "Park":Rect2(.465,.36,.095,.13),"Beach":Rect2(.59,.63,.29,.18),"Harbor":Rect2(.33,.73,.15,.17)
}
const SIGN_POINTS = {
 "Home":Vector2(.213,.247),"Puppy Club":Vector2(.568,.255),"Shop":Vector2(.312,.49),
 "Vet Clinic":Vector2(.79,.493),"Lighthouse":Vector2(.86,.19),"Keeper’s Cottage":Vector2(.86,.31),
 "Park":Vector2(.60,.53),"Beach":Vector2(.635,.666),"Harbor":Vector2(.395,.75)
}

const FOOT_POINTS = {
 "Home":Vector2(0.29,0.329), "Puppy Club":Vector2(0.491,0.324),
 "Park":Vector2(0.525,0.53), "Shop":Vector2(0.391,0.563),
 "Vet Clinic":Vector2(0.708,0.55), "Beach":Vector2(0.712,0.80),
 "Harbor":Vector2(0.317,0.823), "Keeper’s Cottage":Vector2(0.937,0.295),
 "West path":Vector2(0.37,0.38), "Club path":Vector2(0.54,0.38),
 "Shop path":Vector2(0.43,0.55), "East path":Vector2(0.61,0.50),
 "South path":Vector2(0.505,0.645), "Beach path":Vector2(0.57,0.71),
 "Harbor path":Vector2(0.46,0.68), "Clinic side":Vector2(0.84,0.54),
 "Clinic corner":Vector2(0.86,0.47), "Cottage path":Vector2(0.846,0.405),
 "Bridge path":Vector2(0.875,0.34),
 "West plaza":Vector2(0.42,0.44), "Lower plaza":Vector2(0.455,0.51),
 "Club bend":Vector2(0.585,0.395), "East plaza":Vector2(0.61,0.445),
 "Clinic approach":Vector2(0.69,0.55), "Pier path":Vector2(0.425,0.72),
 "Home entry":Vector2(0.295,0.34), "Home steps":Vector2(0.30,0.36), "Home landing":Vector2(0.325,0.39)
}
const PATH_LINKS = [
 ["Home","Home entry"],["Home entry","Home steps"],["Home steps","Home landing"],["Home landing","West path"],["West path","West plaza"],
 ["West plaza","Lower plaza"],["Lower plaza","Park"],
 ["Puppy Club","Club path"],["Club path","Club bend"],
 ["Club bend","East plaza"],["East plaza","East path"],
 ["Shop","Shop path"],["Shop path","Park"],
 ["Vet Clinic","Clinic approach"],["Clinic approach","East path"],["East path","Park"],
 ["Park","South path"],["South path","Beach path"],["Beach path","Beach"],
 ["South path","Harbor path"],["Harbor path","Pier path"],["Pier path","Harbor"],
 ["Vet Clinic","Clinic side"],["Clinic side","Clinic corner"],
 ["Clinic corner","Cottage path"],["Cottage path","Bridge path"],
 ["Bridge path","Keeper’s Cottage"]
]
const PLACES = {
 "Harbor": {"point": Vector2(0.43, 0.84), "text": "Meet Owen at the ferry office.", "art": "Harbor"},
 "Keeper’s Cottage": {"point": Vector2(0.90, 0.35), "text": "Meet Ren beside the lighthouse.", "art": "Keeper’s Cottage"},
 "Home": {"point": Vector2(0.23, 0.20), "text": "Meals, play, gentle care and cozy naps.", "art": "Home"},
 "Puppy Club": {"point": Vector2(0.54, 0.20), "text": "Meet Nora and choose your next outing.", "art": "Puppy Club"},
 "Park": {"point": Vector2(0.53, 0.49), "text": "Visit the plaza and play three rounds of Fetch.", "art": "Park"},
 "Shop": {"point": Vector2(0.28, 0.50), "text": "Visit June for treats, toys, care goods and comfort.", "art": "Shop"},
 "Vet Clinic": {"point": Vector2(0.80, 0.49), "text": "Leah offers a free checkup and gentle grooming.", "art": "Vet Clinic"},
 "Beach": {"point": Vector2(0.73, 0.77), "text": "Explore three discoveries, then walk back up the path.", "art": "Beach"},
 "Lighthouse": {"point": Vector2(0.77, 0.13), "text": "Help Ren restore the beacon, then visit the observation room.", "art": "Lighthouse"}
}
func _ready() -> void:
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 var bg = TextureRect.new()
 var sea = GradientTexture2D.new()
 sea.gradient = Gradient.new()
 sea.gradient.colors = PackedColorArray([Color("71c6ed"),Color("20b8d7")])
 sea.fill_from = Vector2(0,0)
 sea.fill_to = Vector2(0,1)
 bg.texture = sea
 Daylight.apply_to(bg,"Map surround")
 bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
 bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(bg)
 var inset = MarginContainer.new()
 inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var margins = {"left": 0, "right": 0, "top": 0, "bottom": 0}
 for edge in margins:
  inset.add_theme_constant_override("margin_" + edge, margins[edge])
 add_child(inset)
 var layout = Control.new()
 inset.add_child(layout)
 canvas = Control.new()
 canvas.clip_contents = true
 canvas.mouse_filter = Control.MOUSE_FILTER_STOP
 canvas.gui_input.connect(pan_input)
 canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 layout.add_child(canvas)
 map_image = TextureRect.new()
 map_image.texture = Art.ISLAND
 Daylight.apply_to(map_image, "Island")
 map_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 map_image.stretch_mode = TextureRect.STRETCH_SCALE
 map_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
 # Continue the sky under tall phone insets without stretching the landmarks.
 sky_edge = TextureRect.new()
 sky_edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 sky_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
 sky_edge.hide()
 canvas.add_child(sky_edge)
 canvas.add_child(map_image)
 var ambience = AmbientLife.new()
 ambience.location = "Island"
 map_image.add_child(ambience)
 var featured=IslandFestivals.EVENTS[IslandFestivals.featured()]
 var places = PLACES.keys()
 for new_place in ["Harbor", "Keeper’s Cottage"]:
  places.erase(new_place)
  places.append(new_place)
 for place in places:
  var caption = "Cottage" if place == "Keeper’s Cottage" else place
  var pin = UI.button(caption, travel_to.bind(place), UI.PLACE_COLORS[place])
  # Use the same gesture surface over signs and scenery. Buttons still support focus and activation.
  pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
  pin.custom_minimum_size=Vector2(64,44)
  for state in ["normal","hover","pressed","disabled"]:
   pin.add_theme_stylebox_override(state,StyleBoxEmpty.new())
  for state in ["font_color","font_hover_color","font_pressed_color","font_disabled_color","font_focus_color","font_hover_pressed_color"]:
   pin.add_theme_color_override(state,Color.TRANSPARENT)
  var words=UI.control_caption(caption,16,UI.ON_PRIMARY)
  words.add_theme_color_override("font_outline_color",UI.ON_PRIMARY)
  words.add_theme_constant_override("outline_size",6)
  words.add_theme_color_override("font_shadow_color",Color("48301f70"))
  words.add_theme_constant_override("shadow_offset_x",0)
  words.add_theme_constant_override("shadow_offset_y",2)
  words.add_theme_constant_override("shadow_outline_size",6)
  if place==featured.place:
   words.text="★ "+caption
   pin.accessibility_name=caption+", "+featured.name
  words.autowrap_mode=TextServer.AUTOWRAP_OFF
  words.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  words.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
  pin.add_child(words)
  signs[place]=words
  canvas.add_child(pin)
  pin.z_index = 10
  pins[place] = pin
 canvas.resized.connect(place_pins)
 selected = host.current_place if host.current_place in PLACES else "Home"
 map_dog = PuppyActor.new()
 map_dog.controlled = true
 map_dog.include_actor_scale_in_width_limit = true
 map_dog.z_index = 1
 canvas.add_child(map_dog)
 # The map ink shader already filters the miniature silhouette in screen space.
 map_dog.sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 map_dog.sleep_material.set_shader_parameter("small_sprite",true)
 map_dog.style_material.set_shader_parameter("small_sprite",true)
 map_dog.set_process(false)
 Game.stage_reached.connect(func(_stage):
  map_dog.set_breed()
  place_pins()
 )
 pan_hint = UI.control_caption("Pinch to zoom",22,BeachStyle.PAPER)
 var paper = UI.style(BeachStyle.PAPER,24)
 paper.set_border_width_all(0)
 paper.content_margin_top=8
 paper.content_margin_bottom=8
 pan_hint.add_theme_stylebox_override("normal",paper)
 pan_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 pan_hint.autowrap_mode=TextServer.AUTOWRAP_OFF
 pan_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(pan_hint)
 locate=UI.button("Find my dog",center_on_dog,Color("fff6e5"))
 locate.custom_minimum_size=Vector2(155,64)
 locate.add_theme_font_size_override("font_size",22)
 add_child(locate)
 call_deferred("place_pins")

func center_on_dog() -> void:
 if travelling or not map_rect.has_area(): return
 pointers.clear()
 can_tap=false
 var draw_size=map_rect.size/zoom_level
 zoom_level=1.0
 view_origin=canvas.size*.5-foot_points[foot_location(selected)]*draw_size
 place_pins()

func pan_input(event: InputEvent) -> void:
 if travelling or event.device == InputEvent.DEVICE_ID_EMULATION or not map_rect.has_area():
  return
 if event is InputEventScreenTouch:
  if event.pressed:
   begin_pointer(event.index,event.position)
  else:
   end_pointer(event.index,event.position,event.canceled)
 elif event is InputEventScreenDrag:
  move_pointer(event.index,event.position)
 elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  if event.pressed:
   begin_pointer(MOUSE_POINTER,event.position)
  else:
   end_pointer(MOUSE_POINTER,event.position,event.canceled)
 elif event is InputEventMouseMotion:
  move_pointer(MOUSE_POINTER,event.position)

func begin_pointer(id: int, point: Vector2) -> void:
 pointers[id]=point
 can_tap=pointers.size()==1
 if can_tap:
  press_position=point
 elif pointers.size()==2:
  start_pinch()

func start_pinch() -> void:
 var points=pointers.values()
 pinch_span=points[0].distance_to(points[1])
 pinch_zoom=zoom_level
 pinch_anchor=((points[0]+points[1])*.5-map_rect.position)/map_rect.size

func move_pointer(id: int, point: Vector2) -> void:
 if not pointers.has(id): return
 var previous: Vector2=pointers[id]
 pointers[id]=point
 if pointers.size()>=2:
  var points=pointers.values()
  var span: float=points[0].distance_to(points[1])
  if pinch_span<1.0:
   start_pinch()
   return
  var new_zoom=clampf(pinch_zoom*span/pinch_span,1.0,MAX_ZOOM)
  view_origin=(points[0]+points[1])*.5-pinch_anchor*map_rect.size*(new_zoom/zoom_level)
  zoom_level=new_zoom
 else:
  if can_tap:
   if point.distance_to(press_position)<TAP_SLOP: return
   can_tap=false
   previous=press_position
  view_origin+=point-previous
 explored=true
 place_pins()

func end_pointer(id: int, point: Vector2, canceled: bool) -> void:
 if not pointers.erase(id): return
 var tapped=can_tap and not canceled and point.distance_to(press_position)<TAP_SLOP
 can_tap=false
 if pointers.size()>=2: start_pinch()
 if not tapped: return
 var nearest=""
 var distance=INF
 for place in pins:
  var rect:Rect2=pins[place].get_rect()
  var offset=point.distance_squared_to(rect.get_center())
  if rect.has_point(point) and offset<distance:
   nearest=place
   distance=offset
 if not nearest.is_empty():
  travel_to(nearest)
  return
 for place in landmarks:
  if landmark_rect(place).has_point(point):
   travel_to(place)
   return

func _notification(what: int) -> void:
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
  pointers.clear()
  can_tap=false

func landmark_rect(place: String) -> Rect2:
 var region: Rect2=landmarks[place]
 return Rect2(map_rect.position+region.position*map_rect.size,region.size*map_rect.size)

func place_pins() -> void:
 if canvas.size.x <= 0 or canvas.size.y <= 0:
  return
 var safe = UI.safe_insets()
 var portrait = canvas.size.y>canvas.size.x
 if portrait_map!=portrait:
  portrait_map=portrait
  map_image.texture=PORTRAIT_ART if portrait else Art.ISLAND
  if portrait:
   # Only sample clear sky. The beacon starts just below the clouds.
   var sky=AtlasTexture.new()
   sky.atlas=map_image.texture
   sky.region=Rect2(Vector2.ZERO,sky.atlas.get_size()*Vector2(1,.035))
   sky.filter_clip=true
   sky_edge.texture=sky
  var location="Island Portrait" if portrait else "Island"
  map_image.material=Daylight.material_for(location)
  for child in map_image.get_children():
   if child is AmbientLife or child is WeatherLayer: child.location=location
  sign_points=PortraitIsland.SIGNS if portrait else SIGN_POINTS
  foot_points=PortraitIsland.FEET if portrait else FOOT_POINTS
  landmarks=PortraitIsland.LANDMARKS if portrait else LANDMARKS
  zoom_level=1.0
  if travelling: build_travel_path(target_place)
 # Fill wide phones without squashing the island into a short strip.
 # Keep the upper coastline in view; the extra crop comes mostly from the sea below the harbor.
 var artwork_size = map_image.texture.get_size()
 var zoom = maxf(canvas.size.x/artwork_size.x,canvas.size.y/artwork_size.y)
 # Frame the beacon itself below the menu, even though its label sits lower.
 var beacon_y=PortraitIsland.LANDMARKS["Lighthouse"].position.y
 var shore_y=PortraitIsland.SIGNS["Beach"].y
 var top_limit=safe.top+90.0
 var bottom_limit=canvas.size.y-safe.bottom-44.0
 if portrait:
  zoom=minf(zoom,(bottom_limit-top_limit)/(artwork_size.y*(shore_y-beacon_y)))
  zoom=minf(zoom,canvas.size.x/(artwork_size.x*.86))
 var drawn_size = artwork_size*zoom*zoom_level
 if portrait:
  # A short phone with large safe insets can otherwise show side gutters.
  drawn_size.x=maxf(drawn_size.x,minf(canvas.size.x*zoom_level,drawn_size.x*1.22))
 var overflow = drawn_size-canvas.size
 if previous_view_size!=canvas.size:
  pointers.clear()
  can_tap=false
  if zoom_level>1 and map_rect.has_area():
   var center=(previous_view_size*.5-map_rect.position)/map_rect.size
   view_origin=canvas.size*.5-center*drawn_size
  else:
   view_origin=Vector2(-overflow.x*.5,-overflow.y*.2)
  previous_view_size=canvas.size
 var overview=portrait and is_equal_approx(zoom_level,1)
 if overview:
  view_origin.x=-overflow.x*.5
  var top=top_limit-drawn_size.y*beacon_y
  var bottom=bottom_limit-drawn_size.y*shore_y
  view_origin.y=clampf(-overflow.y*.25,top,maxf(top,bottom))
 view_origin.x=clampf(view_origin.x,-overflow.x,0) if overflow.x>0 else -overflow.x*.5
 if not overview:
  var sky_limit=maxf(0,top_limit-drawn_size.y*beacon_y) if portrait else 0.0
  view_origin.y=clampf(view_origin.y,-overflow.y,sky_limit) if overflow.y>0 else -overflow.y*.5
 sky_edge.visible=portrait and view_origin.y>0
 if sky_edge.visible:
  sky_edge.material=map_image.material
  sky_edge.size=Vector2(drawn_size.x,view_origin.y+1)
  sky_edge.position=Vector2(view_origin.x,0)
 map_rect=Rect2(view_origin,drawn_size)
 pan_hint.visible=portrait and not explored and not travelling
 pan_hint.reset_size()
 pan_hint.position=Vector2((canvas.size.x-pan_hint.size.x)*.5,canvas.size.y-safe.bottom-pan_hint.size.y-8)
 var foot=map_rect.position+foot_points[foot_location(selected)]*drawn_size
 locate.visible=portrait and not travelling and (zoom_level>1.01 or not Rect2(Vector2.ZERO,canvas.size).grow(-70).has_point(foot))
 locate.position=canvas.size-Vector2(safe.right,safe.bottom)-locate.size
 map_image.position = map_rect.position
 map_image.size = map_rect.size
 var font=clampi(roundi(map_rect.size.x/1558.0*16),14,26)
 if portrait: font=clampi(roundi(minf(canvas.size.x*.033,canvas.size.y*.019)),17,26)
 var font_changed=font!=last_sign_font
 last_sign_font=font
 for place in pins:
  var pin: Button=pins[place]
  var words: Label=signs[place]
  if font_changed:
   pin.add_theme_font_size_override("font_size",font)
   words.add_theme_font_size_override("font_size",font)
  var width=words.get_minimum_size().x+12
  var height=font+12.0
  words.size=Vector2(width,height)
  var hit_size=clampf(canvas.size.x*.115,44,84) if portrait else 44.0
  if portrait and place in ["Lighthouse","Keeper’s Cottage"]:
   var gap=PortraitIsland.SIGNS["Keeper’s Cottage"].y-PortraitIsland.SIGNS["Lighthouse"].y
   hit_size=clampf(gap*drawn_size.y-2,44,hit_size)
  pin.size=Vector2(maxf(width,hit_size),maxf(height,hit_size))
  pin.position=map_rect.position+sign_points[place]*map_rect.size-pin.size*.5
  words.position=(pin.size-words.size)*.5
  pin.tooltip_text=pin.accessibility_name if not pin.accessibility_name.is_empty() else place
 if pan_hint.visible:
  var hint_area=pan_hint.get_rect().grow(8)
  if hint_area.intersects(landmark_rect("Harbor")) or hint_area.intersects(pins["Beach"].get_rect()):
   pan_hint.hide()
 if is_instance_valid(map_dog):
  map_dog.scale = Vector2.ONE*clampf(map_rect.size.x/zoom_level/1280.0*0.34,0.28,0.46)*zoom_level
  map_dog.screen_width_limit = map_rect.size.x * 0.06
  if travelling and is_instance_valid(route_ink):
   draw_route()
  if not travelling or is_instance_valid(route_ink):
   map_dog.position = map_rect.position + foot_points[foot_location(selected)]*map_rect.size
   map_dog.set_pose(Game.resting)
   map_dog.sprite.flip_h = false
   if not portrait and foot_location(selected) == "Puppy Club":
    var bounds = signs["Puppy Club"].get_global_rect()
    var sprite = map_dog.sprite
    var dog_rect = (sprite.global_transform * sprite.get_rect()).grow(6)
    if dog_rect.intersects(bounds):
     map_dog.global_position.y += bounds.end.y-dog_rect.position.y+1

func build_travel_path(place: String) -> void:
 var nodes = route_between(selected,place,PortraitIsland.PATH_LINKS if portrait_map else PATH_LINKS)
 travel_path = PackedVector2Array()
 for node in nodes:
  travel_path.append(foot_points[node])

func travel_to(place: String) -> void:
 if not PLACES.has(place) or travelling: return
 target_place = place
 build_travel_path(place)
 if travel_path.size() < 2:
  host.visit(place)
  return
 zoom_level=1.0
 previous_view_size=Vector2.ZERO
 place_pins()
 travelling = true
 locate.hide()
 pan_hint.hide()
 travel_clock = 0
 travel_duration = 0.12 if Game.reduce_motion else 0.38
 route_border=route_line(Color("fff8db"),11)
 route_ink=route_line(Color("247974"),6)
 draw_route()
 signs[place].modulate=Color("ffda7d")
 for pin in pins.values():
  pin.disabled = true
 host.menu_button.disabled = true
 host.back_button.disabled = true

func route_line(color: Color, thickness: float) -> Line2D:
 var line=Line2D.new()
 line.default_color=color
 line.width=thickness
 line.antialiased=true
 line.joint_mode=Line2D.LINE_JOINT_ROUND
 line.end_cap_mode=Line2D.LINE_CAP_ROUND
 canvas.add_child(line)
 return line

func draw_route() -> void:
 var points=PackedVector2Array()
 for point in travel_path:
  points.append(map_rect.position+point*map_rect.size)
 # Reveal the path by distance so short steps and long stretches take the same
 # speed. Leave the final part of the preview for the completed route.
 if not Game.reduce_motion and travel_clock<travel_duration*.78:
  var length=0.0
  for i in range(1,points.size()):
   length+=points[i-1].distance_to(points[i])
  var remaining=length*lerpf(.025,1.0,smoothstep(0.0,.78,travel_clock/travel_duration))
  for i in range(1,points.size()):
   var segment=points[i-1].distance_to(points[i])
   if remaining<segment:
    points[i]=points[i-1].move_toward(points[i],remaining)
    points.resize(i+1)
    break
   remaining-=segment
 route_border.points=points
 route_ink.points=points

static func foot_location(place: String) -> String:
 # The locked tower is viewed from the cottage path; the dog never crosses open water.
 return "Keeper’s Cottage" if place == "Lighthouse" else place

static func route_between(origin: String, destination: String, links: Array=PATH_LINKS) -> Array:
 origin = foot_location(origin)
 destination = foot_location(destination)
 if origin not in FOOT_POINTS or destination not in FOOT_POINTS:
  return []
 var queue = [origin]
 var previous = {origin:""}
 while not queue.is_empty():
  var current = queue.pop_front()
  if current == destination:
   break
  for link in links:
   var next = link[1] if link[0] == current else (link[0] if link[1] == current else "")
   if next != "" and not previous.has(next):
    previous[next] = current
    queue.append(next)
 if not previous.has(destination):
  return []
 var route = [destination]
 while route[0] != origin:
  route.push_front(previous[route[0]])
 return route

var last_sign_font = -1

func _process(delta: float) -> void:
 if Game.paused_at > 0: return
 if pan_hint.visible:
  hint_time+=delta
  if not Game.reduce_motion:
   pan_hint.modulate.a=1.0-smoothstep(3.5,4.0,hint_time)
  if hint_time>=4.0:
   explored=true
   pan_hint.hide()
 if not travelling: return
 travel_clock += delta
 if not Game.reduce_motion and travel_clock-delta<travel_duration*.78:
  draw_route()
 if travel_clock >= travel_duration:
  route_border.queue_free()
  route_ink.queue_free()
  signs[target_place].modulate=Color.WHITE
  travelling = false
  selected = target_place
  host.menu_button.disabled = false
  host.back_button.disabled = false
  host.visit(target_place)

func _exit_tree() -> void:
 if is_instance_valid(host):
  if is_instance_valid(host.menu_button):
   host.menu_button.disabled = false
  if is_instance_valid(host.back_button):
   host.back_button.disabled = false
