extends Control

var texture: Texture2D
var character_name = ""
var text = ""
var duration = 6.0
var scene_style = ""
var activity_tray: Control
var habitat: Habitat
var talk: Callable

func _ready() -> void:
 name = "LocationGreeting"
 set_meta("screen_layout_manual",true)
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var portrait = ResidentPortrait.new()
 if scene_style=="Puppy Club": portrait.z_index=-1
 if character_name in ["Nora","June","Ben","Owen","Kai","Ren"]:
  portrait.configure_work(character_name,true)
 else:
  portrait.configure(texture)
 var atlas = portrait.texture
 portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 portrait.mouse_filter = Control.MOUSE_FILTER_STOP if talk.is_valid() else Control.MOUSE_FILTER_IGNORE
 portrait.tooltip_text = "Tap to hear " + character_name + "'s story"
 portrait.gui_input.connect(func(event: InputEvent):
  if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and talk.is_valid():
   talk.call()
 )
 portrait.clip_contents = false
 add_child(portrait)
 var bubble = UI.card()
 var style = UI.speech_style(BeachStyle.PAPER,42)
 style.border_color = BeachStyle.INK
 bubble.add_theme_stylebox_override("panel",style)
 bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(bubble)
 var bubble_width = clampf(get_viewport_rect().size.x*0.23,220,340)
 bubble.custom_minimum_size.x = bubble_width
 var content = UI.column(4)
 content.mouse_filter = Control.MOUSE_FILTER_IGNORE
 bubble.add_child(content)
 content.add_child(UI.label(character_name, 25, Color("306863")))
 var speech = UI.hint_label(text, 22)
 content.add_child(speech)
 var tail = Polygon2D.new()
 tail.polygon = PackedVector2Array([Vector2(0,0),Vector2(-22,22),Vector2(35,0)])
 tail.color = style.bg_color
 bubble.add_child(tail)
 if not scene_style.is_empty():
  var contour = Line2D.new()
  contour.points = tail.polygon
  contour.width = 3
  contour.default_color = BeachStyle.INK
  contour.antialiased = true
  tail.add_child(contour)
 var arrange = func():
  var edges = UI.safe_insets(24)
  if scene_style=="Vet Clinic":
   portrait.hide()
   var station=BeachStyle.clinic_station_rect(size,edges)
   if size.y>size.x:
    place_portrait_speech(bubble,tail,habitat.clinic_station,station,edges)
    return
   var width=minf(330,size.x-edges.left-edges.right-BeachStyle.column_width(size,edges)-16)
   bubble.custom_minimum_size.x=maxf(1,width)
   bubble.size=Vector2(bubble.custom_minimum_size.x,bubble.get_combined_minimum_size().y)
   bubble.position=Vector2(clampf(station.position.x,edges.left,maxf(edges.left,station.end.x-width)),maxf(edges.top+82,station.position.y-bubble.size.y-10))
   tail.rotation=0
   tail.position=Vector2(width*.30,bubble.size.y-2)
   return
  if size.y>size.x or scene_style=="Puppy Club":
   var art_size=portrait.texture.get_size()
   var scene_width=BeachStyle.stage_width(size,edges)
   var top=edges.top+88
   if size.y>size.x and is_instance_valid(activity_tray):
    top=maxf(top,activity_tray.get_global_rect().end.y-global_position.y+16)
   var width=minf(330,scene_width)
   if scene_style=="Puppy Club" and size.y<=size.x:
    bubble.custom_minimum_size.x=width
    bubble.size=Vector2(width,bubble.get_combined_minimum_size().y)
   var floor_y=BeachStyle.resident_floor(scene_style,size)
   var beside=size.y>size.x and scene_style!="Puppy Club"
   var available=maxf(1,floor_y-top if size.y>size.x else floor_y-top-bubble.size.y-18)
   # Standing residents can use the full scene height with speech beside their face.
   var pose_height=BeachStyle.standing_height(size,edges)*{"Owen":.78,"Ben":.70}.get(character_name,1.0)
   if character_name in ["Owen","Ben"]: pose_height=minf(pose_height,size.y*(.335 if character_name=="Owen" else .36))
   var resident_width=scene_width*(.56 if beside else BeachStyle.RESIDENT_WIDTH_SHARE)
   portrait.size=art_size*minf(resident_width/art_size.x,minf(pose_height,available)/art_size.y)
   portrait.position=Vector2(edges.left,floor_y-portrait.size.y)
   if is_instance_valid(habitat): portrait.position.y+=habitat.conversation_drop()
   tail.rotation=0
   if scene_style=="Puppy Club":
    portrait.position.x=edges.left+(scene_width-portrait.size.x)*.5
   if size.y>size.x:
    place_portrait_speech(bubble,tail,portrait,portrait.get_rect(),edges)
   else:
    bubble.position=Vector2(edges.left,portrait.position.y-bubble.size.y-14)
    tail.position=Vector2(clampf(portrait.position.x-edges.left+portrait.size.x*.55,24,width-38),bubble.size.y-2)
   return
  tail.rotation=0
  # Keep the line length comfortable inside the wider paper margins.
  var speech_width = clampf(size.x*0.23+48,268,388)
  bubble.custom_minimum_size.x = speech_width
  var bounds = BeachStyle.portrait_rect(size,atlas.get_size(),edges) if scene_style == "Beach" else UI.location_portrait_rect(size, atlas.get_size(), edges)
  portrait.size = bounds.size
  portrait.position = bounds.position
  var actions_width = BeachStyle.column_width(size,edges)
  var speech_left = minf(size.x*(0.35 if scene_style == "Beach" else 0.39),size.x-edges.right-actions_width-16-speech_width)
  bubble.position = Vector2(maxf(edges.left,speech_left),edges.top+56)
  bubble.size = Vector2(speech_width,bubble.get_combined_minimum_size().y)
  tail.position = Vector2(24,bubble.size.y-2)
 if is_instance_valid(activity_tray): activity_tray.item_rect_changed.connect(arrange,CONNECT_DEFERRED)
 resized.connect(arrange)
 if is_instance_valid(habitat): habitat.conversation_framing_changed.connect(arrange)
 portrait.pose_changed.connect(func(): arrange.call_deferred())
 content.minimum_size_changed.connect(arrange)
 bubble.resized.connect(func(): arrange.call_deferred())
 arrange.call_deferred()
 var fade = create_tween()
 fade.tween_interval(duration)
 fade.tween_property(bubble,"modulate:a",0.0,0.6)
 fade.tween_callback(func(): bubble.visible = false)

func place_portrait_speech(bubble: PanelContainer,tail: Polygon2D,actor: Control,bounds: Rect2,edges: Dictionary) -> void:
 if not is_instance_valid(actor): return
 var face=UI.speaker_face(actor,bounds)
 var mouth=face.position+face.size*Vector2(.55,.78)
 var left=face.end.x+8
 var beside=size.x-edges.right-left>=210
 var width=minf(330,size.x-edges.right-(left if beside else edges.left))
 bubble.custom_minimum_size.x=width
 bubble.size=Vector2(width,bubble.get_combined_minimum_size().y)
 var top=edges.top+78
 if is_instance_valid(activity_tray) and activity_tray.is_visible_in_tree(): top=maxf(top,activity_tray.get_global_rect().end.y-global_position.y+8)
 var base: Vector2
 if beside:
  bubble.position=Vector2(left,maxf(top,mouth.y-bubble.size.y+24))
  base=Vector2(1,clampf(mouth.y-bubble.position.y,20,bubble.size.y-20))
 else:
  var x=clampf(mouth.x-width*.5,edges.left,maxf(edges.left,size.x-edges.right-width))
  var above=face.position.y-bubble.size.y-8>=top
  bubble.position=Vector2(x,face.position.y-bubble.size.y-8 if above else maxf(top,face.end.y+8))
  base=Vector2(clampf(mouth.x-x,20,width-20),bubble.size.y-1 if above else 1)
 tail.rotation=0
 tail.position=base
 var towards=mouth-bubble.position-base
 var tip=towards.normalized()*maxf(0,minf(24 if beside else 50,towards.length()-8))
 var tangent=Vector2.DOWN if beside else Vector2.RIGHT
 tail.polygon=PackedVector2Array([-tangent*12,tip,tangent*12])
 if tail.get_child_count(): tail.get_child(0).points=tail.polygon
