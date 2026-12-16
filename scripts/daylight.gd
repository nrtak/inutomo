extends Node

# Local device time is intentionally independent of save progress and UTC.
const PERIODS = [
	{"start": 0, "name": "Late night", "tone": Color("849acb"), "light": 0.34, "cool": 0.65},
	{"start": 300, "name": "Early morning", "tone": Color("ffcfb7"), "light": 0.65, "cool": 0.18},
	{"start": 420, "name": "Morning", "tone": Color("fff1d8"), "light": 0.96, "cool": 0.0},
	{"start": 660, "name": "Noon", "tone": Color.WHITE, "light": 1.0, "cool": 0.0},
	{"start": 840, "name": "Afternoon", "tone": Color("fff0dc"), "light": 0.98, "cool": 0.0},
	{"start": 960, "name": "Late afternoon", "tone": Color("ffc393"), "light": 0.88, "cool": 0.08},
	{"start": 1080, "name": "Evening", "tone": Color("e9c3d5"), "light": 0.63, "cool": 0.28},
	{"start": 1200, "name": "Night", "tone": Color("93a9d5"), "light": 0.40, "cool": 0.55}
]
var material: ShaderMaterial
var current_period = ""
var clock = 0.0
var transition: Tween
var location_materials: Dictionary = {}
var current_weather = ""
var weather_clock = 0.0
var weather_transition: Tween
const SKY_HEIGHTS = {
	"Park Portrait":.39, "Harbor Portrait":.373, "Lighthouse Portrait":.375,
	"Moment:Recall Portrait":.298, "Moment:Cottage Portrait":.39, "Moment:Lighthouse Portrait":.39,
	"Fairground":.29,"Island Portrait":0.14,"Beach Portrait":0.415,"Home Portrait":0.45,"Shop Portrait":0.21,"Island":0.16,"Home":0.30,"Moment:Home":0.30,"Shop":0.29,"Vet Clinic":0.26,"Lighthouse Room":0.28,"Park":0.38,"Puppy Club":0.36,"Beach":0.37,"Beach Arrival":0.40,"Harbor":0.36,"Keeper’s Cottage":0.34,"Lighthouse":0.40,"Moment:Recall":0.35,"Moment:Beach":0.40,"Moment:Cottage":0.36,"Moment:Lighthouse":0.44}
const MOTION = {
 "Park Portrait":[Vector4(.40,.392,.38,.055),Vector4.ZERO,Vector4.ZERO,Vector4(.43,.445,.14,.046)],
 "Harbor Portrait":[Vector4(.56,.374,.44,.09)],
 "Lighthouse Portrait":[Vector4(.12,.377,.36,.055)],
 "Moment:Recall Portrait":[Vector4(.24,.30,.58,.075),Vector4.ZERO,Vector4.ZERO,Vector4(.82,.34,.10,.066)],
 "Moment:Cottage Portrait":[Vector4(.49,.41,.42,.026)],
 "Moment:Lighthouse Portrait":[Vector4(.18,.416,.62,.054)],
 "Vet Clinic Portrait":[Vector4(.77,.218,.19,.032)],
 "Puppy Club Portrait":[Vector4(.70,.269,.24,.035)],
 "Keeper’s Cottage Portrait":[Vector4(.67,.215,.26,.044)],
 "Lighthouse Room Portrait":[Vector4(.64,.269,.29,.046)],
 "Island Portrait":[Vector4(.35,.895,.33,.087),Vector4.ZERO,Vector4.ZERO,Vector4(.142,.278,.042,.05),Vector4(.09,.484,.046,.049),Vector4(.144,.63,.048,.055),Vector4(.496,.452,.053,.047)],
 "Beach Portrait":[Vector4(.15,.425,.84,.077)],
 "Home Portrait":[Vector4(.16,.474,.64,.058)],
 "Shop Portrait":[Vector4(.65,.237,.22,.030)],
 "Moment:Home":[Vector4(0.06,0.37,0.90,0.19)],
 "Moment:Recall":[Vector4(0.36,0.34,0.48,0.13),Vector4.ZERO,Vector4.ZERO,Vector4(0.855,0.36,0.06,0.13)],
 "Moment:Beach":[Vector4(0,0.35,1,0.34)],
 "Moment:Cottage":[Vector4(0.45,0.40,0.53,0.14)],
 "Moment:Lighthouse":[Vector4(0.19,0.43,0.69,0.20)],
 "Lighthouse Room":[Vector4(0.29,0.39,0.53,0.15)],
 "Island":[Vector4(0,0.16,1,0.84),Vector4(0,0.02,0.4,0.96),Vector4(0.56,0.02,0.44,0.96),Vector4(0.335,0.61,0.03,0.14),Vector4(0.145,0.57,0.04,0.20),Vector4(0.075,0.34,0.04,0.16),Vector4(0.485,0.375,0.055,0.10)],
 "Home":[Vector4(0.06,0.37,0.90,0.19),Vector4(0.02,0.08,0.32,0.7),Vector4(0.83,0,0.17,0.45)],
 "Park":[Vector4(0.3,0.24,0.5,0.3),Vector4(0,0,0.25,0.95),Vector4(0.73,0,0.27,0.96)],
 "Beach":[Vector4(0.32,0.25,0.68,0.5),Vector4(0,0,0.32,0.95),Vector4(0.75,0,0.25,1)],
 "Beach Arrival":[Vector4(0,0.35,1,0.36),Vector4(0,0,0.30,0.94),Vector4(0.85,0,0.15,1)],
 "Shop":[Vector4(0.45,0.22,0.52,0.43),Vector4(0,0,0.2,0.9),Vector4(0.84,0,0.16,0.9)],
 "Vet Clinic":[Vector4(0.32,0.2,0.36,0.38),Vector4(0,0,0.27,0.8),Vector4(0.78,0,0.22,0.9)],
 "Puppy Club":[Vector4(0.3,0.23,0.5,0.3),Vector4(0,0,0.3,0.94),Vector4(0.7,0,0.3,1)],
 "Harbor":[Vector4(0.25,0.25,0.75,0.45),Vector4(0,0,0.24,0.96),Vector4(0.83,0,0.17,1)],
 "Keeper’s Cottage":[Vector4(0.43,0.25,0.57,0.5),Vector4(0,0,0.30,0.96),Vector4(0.8,0,0.2,1)],
 "Lighthouse":[Vector4(0.1,0.35,0.88,0.24),Vector4(0,0,0.3,1),Vector4(0.8,0.12,0.2,0.88)]
}
# Treetop-only masks: no flowers, ground cover, bushes, or indoor plants.
const TREE_TOPS = {
 "Park Portrait":[Vector4(0,.10,.27,.18),Vector4(.67,.09,.33,.19)],
 "Harbor Portrait":[Vector4(0,.03,.23,.17),Vector4(.75,.03,.25,.17)],
 "Lighthouse Portrait":[Vector4(0,.07,.4,.21),Vector4.ZERO],
 "Moment:Recall Portrait":[Vector4(0,.09,.30,.14),Vector4(.74,.09,.26,.13)],
 "Moment:Cottage Portrait":[Vector4(0,.20,.17,.11),Vector4(.89,.206,.11,.13)],
 "Moment:Lighthouse Portrait":[Vector4(0,0,.36,.17),Vector4(.69,0,.31,.17)],
 "Island Portrait":[Vector4(.085,.139,.17,.052),Vector4(.716,.106,.079,.022)],
 "Beach Portrait":[Vector4(0,0,.25,.17),Vector4.ZERO],
 "Home Portrait":[Vector4.ZERO,Vector4(.76,0,.24,.13)],
 "Shop Portrait":[Vector4(.58,.115,.14,.062),Vector4(.84,.113,.11,.058)],
 "Moment:Home":[Vector4.ZERO,Vector4(0.78,0.0,0.22,0.16)],
 "Moment:Recall":[Vector4(0.24,0,0.17,0.18),Vector4(0.86,0,0.14,0.17)],
 "Moment:Beach":[Vector4(0,0,0.28,0.20),Vector4(0.84,0,0.16,0.18)],
 "Moment:Cottage":[Vector4(0,0,0.14,0.16),Vector4(0.9,0,0.1,0.16)],
 "Moment:Lighthouse":[Vector4(0,0,0.15,0.16),Vector4(0.91,0,0.09,0.22)],
 "Island":[Vector4(0.065,0.075,0.13,0.19),Vector4(0.26,0.13,0.075,0.15)],
 "Home":[Vector4.ZERO,Vector4(0.78,0.0,0.22,0.16)],
 "Park":[Vector4(0.0,0.0,0.23,0.24),Vector4(0.82,0.0,0.18,0.20)],
 "Beach":[Vector4(0.0,0.0,0.30,0.22),Vector4(0.82,0.0,0.18,0.20)],
 "Beach Arrival":[Vector4(0.0,0.0,0.28,0.20),Vector4(0.83,0.0,0.17,0.20)],
 "Shop":[Vector4.ZERO,Vector4(0.90,0.0,0.10,0.15)],
 "Vet Clinic":[Vector4.ZERO,Vector4.ZERO],
 "Puppy Club":[Vector4(0.0,0.0,0.25,0.22),Vector4(0.82,0.0,0.18,0.22)],
 "Harbor":[Vector4(0.0,0.0,0.18,0.23),Vector4(0.88,0.0,0.12,0.20)],
 "Keeper’s Cottage":[Vector4(0.0,0.0,0.24,0.23),Vector4(0.87,0.0,0.13,0.20)],
 "Lighthouse":[Vector4(0.0,0.0,0.30,0.25),Vector4(0.92,0.12,0.08,0.15)]
}
# Each cell marks the sky or window glass in one illustration. Unlisted art stays at daylight.
const TIME_REGIONS = {
 "Beach":0, "Beach Arrival":1, "Moment:Beach":1, "Beach Portrait":2,
 "Puppy Club":3, "Keeper’s Cottage":4, "Moment:Cottage":5, "Fairground":6,
 "Harbor":7, "Home":8, "Moment:Home":8, "Home Portrait":9, "Island":10,
 "Island Portrait":11, "Lighthouse":12, "Moment:Lighthouse":13, "Park":14,
 "Moment:Recall":15, "Shop":16, "Vet Clinic Portrait":17, "Puppy Club Portrait":18,
 "Keeper’s Cottage Portrait":19, "Lighthouse Room Portrait":20, "Shop Portrait":21,
 "Vet Clinic":22, "Lighthouse Room":23
}

func _ready() -> void:
	material = ShaderMaterial.new()
	material.shader = preload("res://scripts/daylight.gdshader")
	for location in MOTION:
		material_for(location)
	refresh(true)
	set_reduced_motion(bool(get_node("/root/Game").reduce_motion))

var actor_clock=0.0

func light_actors() -> void:
	var clouds=float(material.get_shader_parameter("cloud_cover"))
	for actor in get_tree().get_nodes_in_group("island_lighting"):
		if actor.is_in_group("resident_art"): continue
		var scene=actor.get_parent()
		while scene and not ("location" in scene or "current_place" in scene):
			scene=scene.get_parent()
		var place="" if not scene else str(scene.get("location") if "location" in scene else scene.get("current_place"))
		var sheltered=place in Art.ROOM_PORTRAITS or place=="Home"
		var color=Color.WHITE.lerp(Color("cfdeeb"),clouds*(.10 if sheltered else .40))
		color.a=actor.self_modulate.a
		actor.self_modulate=color

func _process(delta: float) -> void:
	actor_clock+=delta
	if actor_clock>.18:
		actor_clock=0
		light_actors()
	clock += delta
	weather_clock += delta
	if weather_clock>=1.0:
		weather_clock=0
		refresh_weather()
	if clock >= 30:
		clock = 0
		refresh()

func period_at(minute: int) -> Dictionary:
	var local_minute = posmod(minute, 1440)
	var period: Dictionary = PERIODS[0]
	for candidate in PERIODS:
		if local_minute >= candidate.start:
			period = candidate
	return period

func refresh(immediate: bool = false) -> void:
	var local = Time.get_datetime_dict_from_system(false)
	apply_minute(int(local.hour) * 60 + int(local.minute), immediate)
	refresh_weather(immediate)

func refresh_weather(immediate: bool = false) -> void:
	var weather=IslandWeather.current()
	if weather==current_weather and not immediate: return
	current_weather=weather
	if weather_transition!=null and weather_transition.is_valid(): weather_transition.kill()
	var cover={"Sunny":0.0,"Passing clouds":0.48,"Light rain":1.0}[weather]
	var wet=1.0 if weather=="Light rain" else 0.0
	if not immediate: weather_transition=create_tween().set_parallel(true)
	for target in [material]+location_materials.values():
		if immediate:
			target.set_shader_parameter("cloud_cover",cover)
			target.set_shader_parameter("wetness",wet)
		else:
			weather_transition.tween_property(target,"shader_parameter/cloud_cover",cover,6.0)
			weather_transition.tween_property(target,"shader_parameter/wetness",wet,6.0)

func apply_minute(minute: int, immediate: bool = false) -> void:
	var period = period_at(minute)
	if period.name == current_period and not immediate:
		return
	current_period = period.name
	var night={"Late night":1.0,"Night":0.95,"Evening":0.16,"Early morning":0.08}.get(period.name,0.0)
	var sunset={"Late afternoon":0.72,"Evening":1.0}.get(period.name,0.0)
	var dawn=0.8 if period.name=="Early morning" else 0.0
	if transition != null and transition.is_valid():
		transition.kill()
	if immediate:
		for target in [material] + location_materials.values():
			target.set_shader_parameter("tone", period.tone)
			target.set_shader_parameter("exposure", period.light)
			target.set_shader_parameter("coolness", period.cool)
			target.set_shader_parameter("night_amount",night)
			target.set_shader_parameter("sunset_amount",sunset)
			target.set_shader_parameter("dawn_amount",dawn)
	else:
		transition = create_tween().set_parallel(true)
		for target in [material] + location_materials.values():
			transition.tween_property(target, "shader_parameter/tone", period.tone, 12.0)
			transition.tween_property(target, "shader_parameter/exposure", period.light, 12.0)
			transition.tween_property(target, "shader_parameter/coolness", period.cool, 12.0)
			transition.tween_property(target,"shader_parameter/night_amount",night,12.0)
			transition.tween_property(target,"shader_parameter/sunset_amount",sunset,12.0)
			transition.tween_property(target,"shader_parameter/dawn_amount",dawn,12.0)

func material_for(location: String) -> ShaderMaterial:
	if not MOTION.has(location) and not TIME_REGIONS.has(location):
		return material
	if not location_materials.has(location):
		var local: ShaderMaterial = material.duplicate()
		local.set_shader_parameter("region_index",TIME_REGIONS.get(location,-1))
		local.set_shader_parameter("time_regions",preload("res://assets/manga/backgrounds/time_regions.png"))
		local.set_shader_parameter("island_land_mask",location == "Island")
		local.set_shader_parameter("water_shimmer",0.0)
		local.set_shader_parameter("indoor",location in WeatherLayer.INDOOR)
		local.set_shader_parameter("open_terrace",location == "Home Portrait")
		local.set_shader_parameter("outdoor_sky",location.trim_suffix(" Portrait") in Art.OUTDOOR_PORTRAITS or location in ["Home Portrait","Beach","Beach Portrait","Beach Arrival","Fairground","Moment:Beach"])
		var window: Rect2=WeatherLayer.WINDOWS.get(location,Rect2(0,0,1,1))
		local.set_shader_parameter("weather_window",Vector4(window.position.x,window.position.y,window.size.x,window.size.y))
		local.set_shader_parameter("sky_height",SKY_HEIGHTS.get(location,0.35))
		var regions: Array = MOTION.get(location,[])
		var names = ["water_area","foliage_a","foliage_b","falls_a","falls_b","falls_c","falls_d"]
		for index in names.size():
			local.set_shader_parameter(names[index],regions[index] if index < regions.size() else Vector4.ZERO)
		var treetops: Array = TREE_TOPS.get(location,[Vector4.ZERO,Vector4.ZERO])
		local.set_shader_parameter("foliage_a",treetops[0])
		local.set_shader_parameter("foliage_b",treetops[1])
		location_materials[location] = local
	return location_materials[location]

func apply_home(background: TextureRect) -> void:
	var tall = background.size.y > background.size.x
	background.texture = Art.background("Home",tall)
	apply_to(background,"Home Portrait" if tall else "Home")
	background.resized.connect(func():
		var portrait = background.size.y > background.size.x
		var key = "Home Portrait" if portrait else "Home"
		if background.material == material_for(key): return
		background.texture = Art.background("Home",portrait)
		background.material = material_for(key)
		for child in background.get_children():
			if child is WeatherLayer: child.location = key
	)

func apply_to(background: CanvasItem, location: String = "Home") -> void:
	if IslandWeather.current()!=current_weather: refresh_weather(true)
	background.material = material_for(location)
	var layer = load("res://scripts/weather_layer.gd").new()
	layer.location = location
	background.add_child(layer)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and material != null:
		refresh(true)

func set_reduced_motion(enabled: bool) -> void:
	for target in [material]+location_materials.values():
		if is_instance_valid(target):
			target.set_shader_parameter("motion_enabled",not enabled)
