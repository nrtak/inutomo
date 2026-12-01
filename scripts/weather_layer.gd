class_name WeatherLayer
extends Node2D

var location = "Home"
var clock = 0.0
var weather = ""
var rain_strength = 0.0
var lighting: Node
var game: Node
const WINDOWS = {
 "Vet Clinic Portrait":Rect2(.76,.118,.20,.13),
 "Puppy Club Portrait":Rect2(.70,.176,.24,.128),
 "Keeper’s Cottage Portrait":Rect2(.67,.13,.26,.127),
 "Lighthouse Room Portrait":Rect2(.63,.174,.30,.142),
 "Home Portrait":Rect2(.12,0,.85,.535),"Shop Portrait":Rect2(.575,.112,.38,.16),"Home":Rect2(0.04,0.02,0.93,0.54),"Moment:Home":Rect2(0.04,0.02,0.93,0.54),"Shop":Rect2(0.53,0.15,0.39,0.34),"Vet Clinic":Rect2(0.34,0.12,0.32,0.36),"Lighthouse Room":Rect2(0.28,0.10,0.65,0.37)
}
static var INDOOR = WINDOWS.keys()

func _ready() -> void:
 lighting=get_node("/root/Daylight")
 game=get_node("/root/Game")
 lighting.refresh_weather(true)
 weather=lighting.current_weather
 rain_strength=1.0 if weather=="Light rain" else 0.0

func _process(delta: float) -> void:
 if not is_visible_in_tree() or game.paused_at>0:
  return
 weather = lighting.current_weather
 var target = 1.0 if weather=="Light rain" else 0.0
 rain_strength = move_toward(rain_strength,target,delta*0.3)
 if not game.reduce_motion:
  clock += delta
 queue_redraw()

func _draw() -> void:
 var background = get_parent() as TextureRect
 if not is_instance_valid(background) or background.texture==null:
  return
 var source = Vector2(background.texture.get_size())
 var factor = maxf(background.size.x/source.x,background.size.y/source.y)
 var drawn = source*factor
 var origin = (background.size-drawn)*0.5
 var area: Rect2 = WINDOWS.get(location,Rect2(0.0,0.02,1.0,0.94))
 var bounds = Rect2(origin+area.position*drawn,area.size*drawn).intersection(Rect2(Vector2.ZERO,background.size))
 if not bounds.has_area():
  return
 # Slow passing light, never a moving camera or an opaque dark overlay.
 if weather in ["Passing clouds","Light rain"] and location not in INDOOR:
  var phase = fposmod(clock/95.0,1.0) if not game.reduce_motion else 0.5
  var night=1.0-smoothstep(0.35,0.85,float(lighting.material.get_shader_parameter("exposure")))
  var alpha = sin(phase*PI)*0.035*(1.0-night*0.7)
  draw_rect(bounds,Color(0.62,0.73,0.83,alpha))
 if rain_strength<=0:
  return
 var unit = maxf(0.6,drawn.x/1280.0)
 var visibility=lerpf(0.38,1.0,clampf(float(lighting.material.get_shader_parameter("exposure")),0,1))
 if game.reduce_motion:
  # A still rain indication keeps the setting legible without drifting streaks.
  for i in 10:
   var p = bounds.position+Vector2((i+0.5)/10.0,0.25+float(i%3)*0.2)*bounds.size
   draw_line(p,p+Vector2(2,7)*unit,Color(0.76,0.9,0.96,0.3*rain_strength*visibility),unit,true)
  return
 for i in 52:
  var phase = fposmod(clock*0.22+float(i)*0.618,1.0)
  var x = fposmod(float(i)*0.381+clock*0.006,1.0)
  var p = bounds.position+Vector2(x,phase)*bounds.size
  var end = p+Vector2(3,13)*unit
  if bounds.has_point(end):
   draw_line(p,end,Color(0.75,0.90,0.98,0.26*rain_strength*visibility),unit,true)
