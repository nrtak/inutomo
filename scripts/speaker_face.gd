extends TextureRect

# A short spoken greeting, followed by a quiet portrait while the player reads.
const POSES = [0,2,1,2,0,3,0]
const UNTIL = [.20,.32,.63,.77,1.22,1.33]
var speaker = ""
var elapsed = 0.0

func speak(person: String) -> void:
	speaker = person
	elapsed = 0.0
	texture = Art.speaker_face(person)
	set_process(true)

func _process(delta: float) -> void:
	var game=get_node("/root/Game")
	if speaker.is_empty() or not is_visible_in_tree() or game.paused_at>0: return
	if game.reduce_motion:
		texture=Art.speaker_face(speaker)
		set_process(false)
		return
	elapsed += delta
	var beat = UNTIL.bsearch(elapsed)
	texture = Art.speaker_face(speaker,POSES[beat])
	if beat==UNTIL.size(): set_process(false)
