extends Control

const CLOSED = preload("res://assets/manga/ui/treat_hand.svg")
const OPEN = preload("res://assets/manga/ui/treat_palm.svg")
# Keep both hands still. The dog's nose extends farther than a raised paw.
const SPOTS = [Vector2(505,632), Vector2(775,632)]
const HANDS = [Vector2(415,632), Vector2(865,632)]

var moment: Control
var dog: PuppyActor
var hands: Array[TextureButton] = []
var card: PanelContainer
var hint: CommandHint
var stage = "hide"
var chosen = -1
var remaining = 0.0

func _ready() -> void:
	name = "WhichHand"
	set_meta("screen_layout_manual",true)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	dog = moment.host.habitat.puppy
	card = UI.card()
	add_child(card)
	var words = UI.column(6)
	card.add_child(words)
	words.add_child(UI.label("Which hand?",25,UI.TEAL))
	hint = UI.hint_label("Tap a hand to hide a treat.",23)
	words.add_child(hint)
	words.add_child(UI.button("Back to play",moment.end_hand_game))
	for index in range(2):
		var hand = TextureButton.new()
		hand.texture_normal = CLOSED
		hand.flip_h = index == 1
		hand.ignore_texture_size = true
		hand.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		hand.tooltip_text = ["Left hand","Right hand"][index]
		hand.accessibility_name = hand.tooltip_text
		hand.pressed.connect(press_hand.bind(index))
		add_child(hand)
		hands.append(hand)
	resized.connect(arrange)
	arrange.call_deferred()

func arrange() -> void:
	if not is_inside_tree() or not is_instance_valid(card): return
	var safe = UI.safe_insets(20)
	var width = minf(440,size.x-safe.left-safe.right)
	card.position = Vector2(safe.left,safe.top+90)
	card.custom_minimum_size.x = width
	card.size = Vector2(width,card.get_combined_minimum_size().y)
	for i in range(hands.size()):
		var point = get_global_transform().affine_inverse() * moment.host.habitat.world.to_global(HANDS[i])
		var span = minf((size.x-safe.left-safe.right)*.30, (size.y-safe.bottom-point.y)/.74) if size.y>size.x else 126.0
		span=clampf(span,96,244)
		hands[i].size = Vector2(span,span*5.0/6.0)
		var lift=.36 if stage=="open" and i==chosen else .11
		hands[i].position = Vector2(clampf(point.x-span*.5,safe.left,size.x-safe.right-span),minf(point.y-span*lift,size.y-safe.bottom-hands[i].size.y))

func press_hand(index: int) -> void:
	if moment.photo_paused or Game.paused_at > 0 or not moment.is_processing(): return
	if stage == "hide":
		if not IslandMoments.block_reason(Game,"Home").is_empty(): return
		chosen = index
		hint.set_hint(Game.puppy_name+" sniffs the first hand…")
		approach(0,"walk_first")
	elif stage == "open":
		if index != chosen:
			hint.set_hint("Try the hand by "+Game.puppy_name+"'s paw.")
			return
		if not IslandMoments.block_reason(Game,"Home").is_empty(): return
		stage = "done"
		hands[index].texture_normal = OPEN
		for hand in hands: hand.disabled = true
		dog.trick_command = ""
		dog.illustrated_face_left = false
		arrange()
		Game.action("Play",false)
		dog.react_to_care("Treat")
		hint.set_hint("Found it! "+Game.puppy_name+" takes the treat.")
		moment.host.set_event_finished(true)

func approach(index: int, next: String) -> void:
	stage = next
	dog.illustrated_pose = ""
	dog.illustrated_face_left = false
	dog.reaction_time = 0
	dog.expression_time = 0
	dog.trick_command = ""
	dog.decision = 3600
	if next=="choose":
		dog.target = SPOTS[index]
	else:
		var nose=dog.sniff_offset().x*dog.scale.x
		dog.target=HANDS[index]+Vector2(nose if index==0 else -nose,0)
	if Game.reduce_motion: dog.position = dog.target

func hold_pose(pose: String, seconds: float, next: String) -> void:
	dog.illustrated_pose = pose
	dog.illustrated_face_left = next=="sniff_first"
	remaining = seconds
	stage = next

func _process(delta: float) -> void:
	if not moment.is_processing() or moment.photo_paused or Game.paused_at > 0 or stage in ["done","blocked"]: return
	if not Game.can_explore():
		stage = "blocked"
		dog.target = dog.position
		dog.illustrated_pose = ""
		dog.illustrated_face_left = false
		hint.set_hint("Time for a rest. We can play again later.")
		return
	remaining -= delta
	match stage:
		"walk_first":
			if dog.position.distance_to(dog.target)<2: hold_pose("Sniff",1.7,"sniff_first")
		"sniff_first":
			if remaining <= 0:
				hint.set_hint("A sniff of the other hand…")
				approach(1,"walk_second")
		"walk_second":
			if dog.position.distance_to(dog.target)<2: hold_pose("Sniff",1.7,"sniff_second")
		"sniff_second":
			if remaining <= 0: hold_pose("Tilt",1.4,"thinking")
		"thinking":
			if remaining <= 0: approach(chosen,"choose")
		"choose":
			if dog.position.distance_to(dog.target)<2:
				stage = "open"
				dog.react_to_care("Paw")
				dog.offer_other_paw = true
				dog.illustrated_face_left = chosen == 0
				dog.trick_elapsed = .85
				arrange()
				hint.set_hint("A paw on the "+["left","right"][chosen]+" hand! Tap to open it.")
		"open":
			# Keep the offered paw in place until the player opens that hand.
			dog.trick_elapsed = minf(dog.trick_elapsed,1.6)
