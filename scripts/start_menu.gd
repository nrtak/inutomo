extends Control

var start_button: Button
var guide_overlay: Control
var settings_overlay: Control
var name_center: CenterContainer
var name_panel: PanelContainer
var name_scroll: ScrollContainer
var name_heading: Label
var name_description: Label
var name_content: VBoxContainer
var keyboard_height_override = -1.0
var previous_keyboard = -1.0
var entering = false
var name_overlay: Control
var name_input: LineEdit
var name_error: Label
var sound_button: Button
var title: Label
var puppy: TextureRect
var controls: PanelContainer

func _ready() -> void:
	add_to_group("responsive_scenes")
	Game.set_process(false)
	Sound.set_location("Home")
	var background = TextureRect.new()
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	Daylight.apply_home(background)
	var shade = ColorRect.new()
	shade.color = Color(0.12, 0.20, 0.20, 0.10)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	title = UI.control_caption(ProjectSettings.get_setting("application/config/name"), 76, UI.PRIMARY)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", UI.PRIMARY)
	title.add_theme_constant_override("outline_size", 16)
	title.add_theme_color_override("font_shadow_color", Color("19474380"))
	title.add_theme_constant_override("shadow_offset_y", 9)
	add_child(title)
	controls = UI.card()
	controls.set_meta("screen_layout_manual", true)
	var surface = UI.style(BeachStyle.PAPER, 42)
	surface.set_border_width_all(0)
	controls.add_theme_stylebox_override("panel", surface)
	add_child(controls)
	var content = UI.column(12)
	controls.add_child(content)
	start_button = UI.button("Continue" if Game.intro_seen else "Start Adventure", enter_game, UI.PRIMARY)
	UI.pill(start_button, UI.PRIMARY)
	start_button.add_theme_font_size_override("font_size", 31)
	start_button.custom_minimum_size.y = 96
	content.add_child(start_button)
	var secondary = HBoxContainer.new()
	secondary.add_theme_constant_override("separation", 12)
	content.add_child(secondary)
	var help_button = UI.button("How to Play", show_guide, Color("fff0cf"))
	UI.pill(help_button, Color("ffdfa0"))
	help_button.add_theme_font_size_override("font_size", 23)
	secondary.add_child(help_button)
	sound_button = UI.button("Settings", show_sound_settings, Color("fff0cf"))
	UI.pill(sound_button, Color("c8e7df"))
	sound_button.add_theme_font_size_override("font_size", 23)
	secondary.add_child(sound_button)
	puppy = TextureRect.new()
	puppy.texture = Art.sitting_pose(false) if Game.breed=="Shiba Inu" else Art.dog_pose(Game.breed)
	puppy.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	puppy.material = UI.art_cutout()
	puppy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	puppy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	puppy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(puppy)
	resized.connect(arrange_screen)
	arrange_screen()

func arrange_screen() -> void:
	if not is_instance_valid(puppy): return
	var safe = UI.safe_insets(28)
	var room = Rect2(Vector2(safe.left,safe.top), size-Vector2(safe.left+safe.right,safe.top+safe.bottom))
	var tall = size.y > size.x
	var center = room.get_center()
	var column_x = center.x if tall else room.position.x + room.size.x*.25
	title.add_theme_font_size_override("font_size",clampi(int(room.size.x*(.113 if tall else .083)),42,86))
	title.reset_size()
	controls.size = Vector2(minf(620,room.size.x*(1.0 if tall else .48)),controls.get_combined_minimum_size().y)
	controls.position = Vector2(column_x-controls.size.x*.5,room.end.y-controls.size.y if tall else center.y-50)
	title.position = Vector2(column_x-title.size.x*.5,room.position.y+room.size.y*.09 if tall else controls.position.y-title.size.y-36)
	# Use the rug as the baseline. Short screens also need room for both button rows.
	var floor_y = minf(size.y*.74,controls.position.y-24) if tall else size.y*.80
	var height = minf(room.size.x*.67,floor_y-title.get_rect().end.y-20) if tall else minf(room.size.x*.39,room.size.y*.62)
	puppy.size = Vector2.ONE*maxf(0,height)
	puppy.position = Vector2((center.x if tall else room.position.x+room.size.x*.76)-puppy.size.x*.5,floor_y-puppy.size.y)

func enter_game() -> void:
	if not Game.name_chosen and not Game.intro_seen:
		show_name_picker()
		return
	if entering:
		return
	entering = true
	start_button.disabled = true
	Game.set_process(true)
	var error = get_tree().change_scene_to_file("res://scenes/main.tscn")
	if error != OK:
		Game.set_process(false)
		entering = false
		start_button.disabled = false
		start_button.text = "Try Again"

func show_guide() -> void:
	if is_instance_valid(guide_overlay):
		return
	guide_overlay = Control.new()
	guide_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(guide_overlay)
	var shade = ColorRect.new()
	shade.color = Color(0.08, 0.15, 0.18, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	guide_overlay.add_child(shade)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	guide_overlay.add_child(center)
	var panel = UI.card()
	panel.custom_minimum_size = Vector2(800, 620)
	center.add_child(panel)
	var content = UI.column(16)
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	content.add_child(UI.label("Your first little adventure", 34, UI.TEAL))
	content.add_child(UI.hint_label(Game.personalize("HOME\nTap Mochi for a pat. Each bar sits under its button. Feed fills a tummy, Play lifts spirits, Brush cleans a coat and Rest restores energy."), 25))
	content.add_child(UI.hint_label("ISLAND\nTap a building or pinch to zoom. Try Fetch at the Park or a Walk at the Beach. You need an awake puppy with at least 15 Energy.", 25))
	content.add_child(UI.hint_label("BAG & SHOP\nSpend island coins at June’s Shop. Open Menu and choose Bag for treats. Everyday care is free.", 25))
	content.add_child(UI.hint_label("GROWTH\nAdulthood takes 40 care moments and 60 minutes together. Once your puppy is ready, Nora celebrates on your first visit of a new day.", 25))
	content.add_child(UI.hint_label("MEMORIES\nAt Home, open Menu and choose Take photo. Tap Capture to save it in your album. Progress saves automatically.", 25))
	content.add_child(UI.button("Got it!", close_guide, Color("bdeab0")))
	var overlay = guide_overlay
	var fit_guide = func():
		if overlay.is_queued_for_deletion():
			return
		var safe = UI.safe_insets(20)
		center.offset_left = safe.left
		center.offset_right = -safe.right
		center.offset_top = safe.top
		center.offset_bottom = -safe.bottom
		var available = (overlay.size - Vector2(safe.left + safe.right, safe.top + safe.bottom)).max(Vector2.ONE)
		panel.custom_minimum_size = Vector2(minf(800, available.x), minf(620, available.y))
	guide_overlay.resized.connect(fit_guide)
	fit_guide.call()

func close_guide() -> void:
	if is_instance_valid(guide_overlay):
		guide_overlay.queue_free()
	guide_overlay = null

func toggle_sound() -> void:
	Sound.set_enabled(not Game.sound_enabled)
	sound_button.text = "Sound: On" if Game.sound_enabled else "Sound: Off"

func show_name_picker() -> void:
	if is_instance_valid(name_overlay):
		return
	name_overlay = Control.new()
	name_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(name_overlay)
	var shade = ColorRect.new()
	shade.color = Color(0.1, 0.18, 0.22, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	name_overlay.add_child(shade)
	name_center = CenterContainer.new()
	var center = name_center
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	name_overlay.add_child(center)
	name_panel = UI.card()
	var panel = name_panel
	panel.custom_minimum_size.x = 760
	center.add_child(panel)
	name_content = UI.column(18)
	var content = name_content
	content.custom_minimum_size.x = 720
	name_scroll = ScrollContainer.new()
	name_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	name_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(name_scroll)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_scroll.add_child(content)
	name_heading = UI.label("A name for your little friend", 34, UI.TEAL)
	content.add_child(name_heading)
	name_description = UI.label("What would you like to call your puppy? Leave it blank to keep Mochi.", 25)
	content.add_child(name_description)
	name_input = LineEdit.new()
	name_input.placeholder_text = "Mochi"
	name_input.max_length = 16
	name_input.custom_minimum_size.y = 76
	name_input.add_theme_font_size_override("font_size", 30)
	name_input.add_theme_color_override("font_color", UI.INK)
	name_input.add_theme_color_override("font_placeholder_color", Color("8b7869"))
	name_input.add_theme_font_override("font",UI.control_font())
	name_input.add_theme_stylebox_override("normal", UI.control_box(Color.WHITE,"normal"))
	var focused=UI.control_box(Color("f0faf6"),"normal")
	focused.border_color=UI.PRIMARY
	focused.set_border_width_all(3)
	name_input.add_theme_stylebox_override("focus",focused)
	name_input.text_submitted.connect(func(_text: String): confirm_name())
	content.add_child(name_input)
	previous_keyboard = -1
	call_deferred("update_name_layout")
	name_error = UI.label("Up to 16 characters.", 21)
	content.add_child(name_error)
	content.add_child(UI.button("Meet your puppy", confirm_name, UI.PRIMARY))
	content.add_child(UI.button("Back", func():
		name_overlay.queue_free()
		name_overlay = null
	, Color("fff0cf")))

func confirm_name() -> void:
	if entering or not is_instance_valid(name_overlay): return
	var old_name = Game.puppy_name
	var old_choice = Game.name_chosen
	Game.choose_name(name_input.text)
	if not Game.save_game():
		name_error.text = Game.save_error
		Game.puppy_name = old_name
		Game.name_chosen = old_choice
		return
	name_input.release_focus()
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()
	name_overlay.queue_free()
	name_overlay = null
	enter_game()

func _process(_delta: float) -> void:
	if is_instance_valid(name_overlay):
		update_name_layout()

func update_name_layout() -> void:
	if not is_instance_valid(name_overlay):
		return
	var keyboard = maxf(0, keyboard_height_override)
	if keyboard_height_override < 0 and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		var window_height = maxf(1, DisplayServer.window_get_size().y)
		keyboard = DisplayServer.virtual_keyboard_get_height() * get_viewport_rect().size.y / window_height
	if is_equal_approx(keyboard, previous_keyboard):
		return
	previous_keyboard = keyboard
	name_description.visible = keyboard <= 0
	name_error.visible = keyboard <= 0 or not Game.save_error.is_empty()
	name_heading.add_theme_font_size_override("font_size", 26 if keyboard > 0 else 34)
	name_content.add_theme_constant_override("separation", 10 if keyboard > 0 else 18)
	name_center.offset_bottom = -keyboard
	name_panel.custom_minimum_size.y = clampf(get_viewport_rect().size.y - keyboard - 40, 180, 520)
	call_deferred("reveal_name_input")

func reveal_name_input() -> void:
	if is_instance_valid(name_overlay) and name_input.has_focus():
		name_scroll.ensure_control_visible(name_input)

func show_sound_settings() -> void:
	if is_instance_valid(settings_overlay):
		return
	settings_overlay = Control.new()
	settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(settings_overlay)
	var shade = ColorRect.new()
	shade.color = Color(0.1, 0.18, 0.22, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_overlay.add_child(shade)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_overlay.add_child(center)
	var panel = UI.card()
	panel.custom_minimum_size.x = 760
	center.add_child(panel)
	panel.custom_minimum_size.y = minf(640,get_viewport_rect().size.y-48)
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var content = UI.column(10)
	content.custom_minimum_size.x = 720
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	content.add_child(UI.label("Settings", 34, UI.TEAL))
	UI.add_preferences(content)
	content.add_child(UI.button("Done", func():
		Game.save_game()
		settings_overlay.queue_free()
		settings_overlay = null
	, Color("bdeab0")))
