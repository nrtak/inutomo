extends Button

var grooming: bool
var result: CommandHint
var close_button: Button
var patient: PuppyActor
var station: TextureRect
var caption: Label
var readings: PanelContainer
var pager: Control
var elapsed=0.0
var fur: ShaderMaterial
var original_material: Material

func _ready() -> void:
	name="ClinicVisit"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for state in ["normal","hover","pressed","focus"]: add_theme_stylebox_override(state,StyleBoxEmpty.new())
	accessibility_name="Show result"
	pressed.connect(reveal)
	result.self_modulate.a=0
	if readings: readings.hide()
	if pager: pager.modulate.a=0
	caption=UI.label("Just a gentle brush…" if grooming else "Let’s listen for a moment…",25)
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	result.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close_button.text="Show result"
	original_material=patient.sprite.material
	fur=patient.style_material.duplicate()
	var frame=patient.sprite.texture as AtlasTexture
	if frame:
		var bounds=frame.region
		var atlas_size=frame.atlas.get_size()
		fur.set_shader_parameter("wag_rect",Vector4(bounds.position.x/atlas_size.x,bounds.position.y/atlas_size.y,bounds.size.x/atlas_size.x,bounds.size.y/atlas_size.y))
		fur.set_shader_parameter("recolor",patient.outfit_equipped())

func _process(delta: float) -> void:
	if Game.paused_at>0: return
	elapsed+=delta
	if Game.reduce_motion or elapsed>=1.65:
		reveal()
		return
	patient.sprite.material=fur
	var lean=sin(clampf((elapsed-.12)/1.36,0,1)*PI) if grooming else 0.0
	var flick=sin(clampf((elapsed-.55)/.24,0,1)*PI) if not grooming else 0.0
	fur.set_shader_parameter("clinic_motion",Vector2(.035*flick,-.047*lean))
	if grooming: move_brush(.009*pow(sin(elapsed*PI/.8),2))

func move_brush(reach: float) -> void:
	station.material.set_shader_parameter("reach",reach)
	station.get_child(0).material.set_shader_parameter("reach",reach)

func reveal() -> void:
	if Game.paused_at>0 or not is_processing(): return
	set_process(false)
	hide()
	patient.sprite.material=original_material
	if grooming: move_brush(0)
	caption.hide()
	result.self_modulate.a=1
	if readings: readings.show()
	if pager: pager.modulate.a=1
	close_button.text="Done" if get_viewport_rect().size.y>get_viewport_rect().size.x else "Close"
