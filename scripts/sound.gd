extends Node

const EFFECTS = {
 "visitor": preload("res://assets/audio/visitor.wav"),
 "purchase": preload("res://assets/audio/purchase.wav"),
 "discovery": preload("res://assets/audio/discovery.wav"),
 "happy": preload("res://assets/audio/happy.wav"),
 "feed": preload("res://assets/audio/feed.wav"),
 "play": preload("res://assets/audio/play.wav"),
 "care": preload("res://assets/audio/care.wav"),
 "rest": preload("res://assets/audio/rest.wav"),
 "growth": preload("res://assets/audio/growth.wav"),
 "step": preload("res://assets/audio/step.wav")
}
var ambience: AudioStreamPlayer
# Audio tests can exercise playback through Godot's silent driver.
var playback_enabled := DisplayServer.get_name() != "headless"
var voices: Array[AudioStreamPlayer] = []
var next_voice = 0
var suspended = false
var ambience_base_db = -24.0
var ambience_fade: Tween
var last_step_ms = -1000

func _ready() -> void:
 ambience = AudioStreamPlayer.new()
 var waves: AudioStreamWAV = preload("res://assets/audio/waves.wav").duplicate()
 waves.loop_mode = AudioStreamWAV.LOOP_FORWARD
 waves.loop_end = int(waves.get_length() * waves.mix_rate)
 ambience.stream = waves
 ambience.volume_db = -22
 add_child(ambience)
 for index in 5:
  var voice = AudioStreamPlayer.new()
  add_child(voice)
  voices.append(voice)
 Game.care_performed.connect(func(kind: String):
  # The Home dog plays the meal sound at the first bite, after walking to the bowl.
  if kind=="Feed": return
  play_effect({"Pet": "care", "Treat": "feed", "Sniff": "care", "Sit": "play", "Stay":"play", "Come":"happy"}.get(kind, kind.to_lower()), -19)
  if kind=="Play" or (kind=="Pet" and not Game.resting and not Game.is_puppy_napping()):
   play_effect("happy", -27)
 )
 if playback_enabled:
  set_enabled(Game.sound_enabled, false)

func set_location(location: String) -> void:
 var level=-24.0 if location in Art.ROOM_PORTRAITS else -16.0
 if location in ["Beach","Harbor","Lighthouse"]: level=-12.0
 if ambience_base_db==level: return
 ambience_base_db=level
 apply_mix(true)

func set_enabled(enabled: bool, persist: bool = true) -> void:
 Game.sound_enabled = enabled
 apply_mix()
 if not enabled or suspended:
  for voice in voices:
   voice.stop()
 if persist:
  Game.save_game()

func play_effect(kind: String, volume: float = -23) -> void:
 if not playback_enabled or not Game.sound_enabled or suspended or Game.effects_volume <= 0 or not EFFECTS.has(kind):
  return
 if kind=="step":
  var now=Time.get_ticks_msec()
  if now-last_step_ms<105: return
  last_step_ms=now
  volume-=4
 var voice = voices[next_voice]
 next_voice = (next_voice + 1) % voices.size()
 voice.stream = EFFECTS[kind]
 voice.set_meta("base_volume", volume)
 voice.volume_db = volume + linear_to_db(maxf(0.001, Game.effects_volume))
 voice.pitch_scale = randf_range(0.96, 1.04) if kind == "step" else 1.0
 voice.play()

func _notification(what: int) -> void:
 if what == NOTIFICATION_APPLICATION_PAUSED:
  suspended = true
  if is_instance_valid(ambience):
   set_enabled(Game.sound_enabled, false)
 elif what == NOTIFICATION_APPLICATION_RESUMED:
  suspended = false
  if is_instance_valid(ambience):
   set_enabled(Game.sound_enabled, false)

func _exit_tree() -> void:
 if is_instance_valid(ambience):
  ambience.stop()
  ambience.stream = null
 for voice in voices:
  voice.stop()
  voice.stream = null

func apply_mix(smooth: bool = false) -> void:
 if ambience_fade and ambience_fade.is_valid(): ambience_fade.kill()
 if is_instance_valid(ambience):
  if not Game.sound_enabled or suspended or Game.ambience_volume<=0:
   ambience.stop()
   return
  var target=ambience_base_db + linear_to_db(maxf(0.001, Game.ambience_volume))
  if smooth and ambience.playing and Game.ambience_volume>0:
   ambience_fade=create_tween()
   ambience_fade.tween_property(ambience,"volume_db",target,.55).set_trans(Tween.TRANS_SINE)
  else:
   ambience.volume_db=target
  if playback_enabled and not ambience.playing:
   ambience.play()

func set_levels(effects: float, waves: float, persist: bool = true) -> void:
 Game.effects_volume = clampf(effects, 0, 1)
 Game.ambience_volume = clampf(waves, 0, 1)
 for voice in voices:
  voice.volume_db = float(voice.get_meta("base_volume", -23.0)) + linear_to_db(maxf(0.001, Game.effects_volume))
  if Game.effects_volume <= 0:
   voice.stop()
 apply_mix()
 if persist:
  Game.save_game()

func feedback(kind: String) -> void:
 play_effect(kind, -22)
 if Game.haptics_enabled and not suspended and DisplayServer.get_name() != "headless" and (OS.has_feature("ios") or OS.has_feature("android")):
  Input.vibrate_handheld(25, 0.35)
