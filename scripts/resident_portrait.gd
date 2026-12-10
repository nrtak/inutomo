class_name ResidentPortrait
extends TextureRect

signal pose_changed

const REST_SECONDS_MIN = 34.0
const REST_SECONDS_MAX = 48.0
const GESTURE_SECONDS = 6.0

var frames: Array[Texture2D] = []
var frame_index = 0
var elapsed = 0.0
var next_change = 11.0
var greeting_pending = false
var working = false
var hold_still = false
var repeat_work = true
var work_rest_frame = 0
var hit_source: Texture2D
var hit_image: Image
var nod_material: ShaderMaterial
var nod_clock = 0.0
var neck_height = .55
var nod_angle = .023

func _enter_tree() -> void:
 add_to_group("island_lighting")
 add_to_group("resident_art")

func _ready() -> void:
 set_process(frames.size()>1 and not hold_still)
 set_physics_process(false)
 if not frames.is_empty() and material==UI.resident_cutout() and not get_node("/root/Game").reduce_motion:
  nod_material = ShaderMaterial.new()
  nod_material.shader = preload("res://scripts/resident_nod.gdshader")
  material = nod_material
  update_nod_frame()
  set_physics_process(true)

func update_nod_frame() -> void:
 if nod_material==null: return
 var region=Rect2(Vector2.ZERO,Vector2.ONE)
 var image_size=texture.get_size()
 if texture is AtlasTexture:
  var sheet_size=texture.atlas.get_size()
  region=Rect2(texture.region.position/sheet_size,texture.region.size/sheet_size)
  image_size=texture.region.size
 nod_material.set_shader_parameter("source_size",image_size)
 nod_material.set_shader_parameter("frame_uv",Vector4(region.position.x,region.position.y,region.size.x,region.size.y))
 nod_material.set_shader_parameter("neck",Vector2(.5,neck_height))

func _physics_process(delta: float) -> void:
 var game=get_node("/root/Game")
 if not is_visible_in_tree() or game.paused_at>0: return
 nod_clock+=delta
 if game.reduce_motion or nod_clock>=1.0:
  material=UI.resident_cutout()
  nod_material=null
  set_physics_process(false)
  return
 var ease=sin(PI*nod_clock)
 nod_material.set_shader_parameter("angle",nod_angle*ease*ease)

func configure(source: Texture2D) -> void:
 working = false
 frames = Art.resident_frames(source,true)
 hold_still=source in [Art.OWEN,Art.OWEN_PARCEL] or frames.size()==1
 # Nora opens with a hello, then joins the quieter conversation cycle.
 greeting_pending = source in [Art.NORA,Art.NORA_CORAL]
 frame_index = frames.size()-1 if greeting_pending else 0
 texture = frames[frame_index]
 material = UI.resident_cutout()
 expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 elapsed = 0
 next_change = 4.0 if greeting_pending else randf_range(REST_SECONDS_MIN,REST_SECONDS_MAX)
 set_process(not hold_still)

func configure_work(person: String, on_location: bool) -> void:
 neck_height = .24 if on_location else .38
 nod_angle = -.055 if on_location and person=="June" else .023
 frames = Art.floor_work_frames(person) if on_location else Art.work_frames(person)
 working = true
 hold_still=frames.size()==1
 repeat_work = on_location
 work_rest_frame = 0
 greeting_pending = on_location and person=="Nora"
 show_frame(frames.size()-1 if greeting_pending else 0)
 material = UI.resident_cutout()
 elapsed = 0
 next_change = GESTURE_SECONDS
 if greeting_pending:
  next_change = 4.0
 elif on_location:
  next_change = randf_range(REST_SECONDS_MIN,REST_SECONDS_MAX)
 set_process(frames.size()>1)

func _process(delta: float) -> void:
 var game = get_node_or_null("/root/Game")
 if not is_processing() or not is_visible_in_tree() or (is_instance_valid(game) and (game.paused_at > 0 or game.reduce_motion)) or frames.size() < 2:
  return
 elapsed += delta
 if elapsed >= next_change:
  elapsed = 0
  if greeting_pending:
   greeting_pending=false
   show_frame(0)
   set_process(false)
   return
  if working:
   var step = (frame_index+1)%3
   show_frame(step)
   if step==2 and not repeat_work:
    set_process(false)
   elif repeat_work and step==work_rest_frame:
    next_change = randf_range(REST_SECONDS_MIN,REST_SECONDS_MAX)
   else:
    next_change = GESTURE_SECONDS
   return
  frame_index = 1-frame_index
  next_change = GESTURE_SECONDS if frame_index == 1 else randf_range(REST_SECONDS_MIN,REST_SECONDS_MAX)
  show_frame(frame_index)

func show_frame(index: int) -> void:
 if index < 0 or index >= frames.size():
  return
 # Draw one clean pose, avoiding doubled eyes and arms from blended cutouts.
 frame_index = index
 texture = frames[index]
 update_nod_frame()
 pose_changed.emit()

func _has_point(point: Vector2) -> bool:
 # Transparent padding must not steal a tap intended for the dog or scenery.
 if texture == null or size.x <= 0 or size.y <= 0 or not Rect2(Vector2.ZERO,size).has_point(point):
  return false
 var source = texture
 var drawn = texture.get_size()*minf(size.x/texture.get_width(),size.y/texture.get_height()) if stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_CENTERED else size
 var local = point-(size-drawn)*.5
 if not Rect2(Vector2.ZERO,drawn).has_point(local): return false
 var pixel = local/drawn*texture.get_size()
 if texture is AtlasTexture:
  var frame = texture as AtlasTexture
  pixel -= frame.margin.position
  if not Rect2(Vector2.ZERO,frame.region.size).has_point(pixel):
   return false
  pixel += frame.region.position
  source = frame.atlas
 if source != hit_source:
  hit_source = source
  hit_image = source.get_image()
 if hit_image == null or not Rect2i(Vector2i.ZERO,hit_image.get_size()).has_point(Vector2i(pixel)):
  return false
 return hit_image.get_pixelv(Vector2i(pixel)).a >= 0.5
