class_name AmbientLife
extends Node2D

var location = "Island"
var clock = 12.0
var lighting: Node

func _ready() -> void:
 lighting=get_node("/root/Daylight")
 update_light()

func update_light() -> void:
 if not is_instance_valid(lighting): return
 var light: ShaderMaterial=lighting.material_for(location)
 var cover=float(light.get_shader_parameter("cloud_cover"))
 var brightness=1.0-cover*0.16
 modulate=Color(brightness,brightness,brightness,1)
const LANES = {
 "Park Portrait":[Vector4(.42,.405,.62,.405)],
 "Harbor Portrait":[Vector4(.59,.407,.95,.407)],
 "Lighthouse Portrait":[Vector4(.14,.39,.39,.39)],
 "Moment:Recall Portrait":[Vector4(.34,.352,.69,.352)],
 "Moment:Cottage Portrait":[Vector4(.46,.401,.569,.401)],
 "Moment:Lighthouse Portrait":[Vector4(.20,.433,.57,.433)],
 # Pass below the painted sailboat and fade before the lighthouse rocks.
 "Island Portrait":[Vector4(.415,.176,.565,.176),Vector4(.40,.932,.66,.932)],
 "Beach Portrait":[Vector4(.28,.44,.72,.44)],
 "Home Portrait":[Vector4(.25,.49,.72,.49)],
 "Shop Portrait":[Vector4(.67,.241,.87,.241)],
 "Moment:Home":[Vector4(0.53,0.43,0.77,0.43)],
 "Moment:Recall":[Vector4(0.416,0.435,0.599,0.435)],
 "Moment:Beach":[Vector4(0.31,0.43,0.76,0.43)],
 "Moment:Cottage":[Vector4(0.55,0.46,0.73,0.46)],
 "Moment:Lighthouse":[Vector4(0.19,0.48,0.40,0.48)],
 "Lighthouse Room":[Vector4(0.70,0.46,0.78,0.46)],
 "Island":[Vector4(0.015,0.20,0.095,0.20),Vector4(0.935,0.40,0.99,0.40)],
 "Home":[Vector4(0.53,0.43,0.77,0.43)],
 "Park":[Vector4(.54,.459,.615,.459)],
 "Beach":[Vector4(0.65,0.39,0.85,0.39)],
 "Beach Arrival":[Vector4(0.31,0.43,0.76,0.43)],
 "Shop":[Vector4(0.57,0.40,0.78,0.40)],
 "Harbor":[Vector4(0.58,0.53,0.71,0.53)],
 "Keeper’s Cottage":[Vector4(0.59,0.43,0.75,0.43)],
 "Lighthouse":[Vector4(0.40,0.47,0.67,0.47)]
}
func _process(delta: float) -> void:
 update_light()
 var game = get_node_or_null("/root/Game")
 if (is_instance_valid(game) and (game.paused_at > 0 or game.reduce_motion)) or not is_visible_in_tree():
  return
 clock += delta
 queue_redraw()

func _draw() -> void:
 var background = get_parent() as TextureRect
 if not is_instance_valid(background) or background.texture == null:
  return
 var texture_size = Vector2(background.texture.get_size())
 var factor = maxf(background.size.x/texture_size.x,background.size.y/texture_size.y)
 # The map fits the painted coastline to its bounds. Other scenes use a centered crop.
 var drawn = background.size if background.stretch_mode==TextureRect.STRETCH_SCALE else texture_size*factor
 var origin = (background.size-drawn)*0.5
 if location == "Beach Arrival":
  for wave in 3:
   var wave_phase = fposmod(clock/36.0+wave*0.31,1.0)
   var point = origin+Vector2(lerpf(0.20,0.82,wave_phase),0.53+wave*0.047)*drawn
   var alpha = smoothstep(0.0,0.12,wave_phase)*(1.0-smoothstep(0.86,1.0,wave_phase))*0.4
   var unit = drawn.x/1250.0
   var curve = PackedVector2Array()
   for offset in [Vector2(-48,0),Vector2(-20,2),Vector2(16,1),Vector2(42,-1)]:
    curve.append(point+offset*unit)
   draw_polyline(curve,Color(0.98,1,0.94,alpha),2.0*unit,true)
 var index = 0
 for lane in LANES.get(location,[]):
  if location != "Beach Arrival":
   var wave_phase = fposmod(clock/36.0+index*0.31,1.0)
   var wave_point = origin+Vector2(lerpf(lane.x,lane.z,wave_phase),lane.y+0.025)*drawn
   var wave_alpha = smoothstep(0.0,0.12,wave_phase)*(1.0-smoothstep(0.86,1.0,wave_phase))*0.3
   var wave_unit = drawn.x/1250.0
   draw_polyline(PackedVector2Array([wave_point+Vector2(-20,0)*wave_unit,wave_point+Vector2(0,1)*wave_unit,wave_point+Vector2(24,-1)*wave_unit]),Color(0.98,1,0.94,wave_alpha),1.8*wave_unit,true)
  var phase = fposmod(clock/28.0+index*0.43,1.0)
  var point = origin+Vector2(lerpf(lane.x,lane.z,phase),lerpf(lane.y,lane.w,phase))*drawn
  var alpha = smoothstep(0,0.08,phase)*(1-smoothstep(0.92,1,phase))*0.8
  var unit = maxf(0.6,drawn.x/1250.0)
  # Antialias the small sails so their diagonals stay smooth in motion.
  draw_line(point+Vector2(-17,3)*unit,point+Vector2(5,3)*unit,Color(0.9,1,1,alpha*0.5),unit,true)
  draw_set_transform(point,0.0,Vector2.ONE*unit)
  var ink=Color(.36,.27,.21,alpha)
  draw_line(Vector2(.5,-17),Vector2(.5,0),ink,.85,true)
  boat_shape(PackedVector2Array([Vector2(-8,0),Vector2(8,0),Vector2(5,3),Vector2(-5,3)]),Color(.82,.61,.40,alpha),ink)
  boat_shape(PackedVector2Array([Vector2(0,-17),Vector2(0,-2),Vector2(-7,-2)]),Color(1,.98,.88,alpha),ink)
  boat_shape(PackedVector2Array([Vector2(2,-13),Vector2(2,-2),Vector2(8,-2)]),Color(.94,.97,1,alpha),ink)
  draw_set_transform(Vector2.ZERO)
  index += 1

func boat_shape(points: PackedVector2Array, fill: Color, ink: Color) -> void:
 draw_colored_polygon(points,fill)
 points.append(points[0])
 draw_polyline(points,ink,.75,true)
