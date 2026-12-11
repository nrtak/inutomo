extends MarginContainer
var host: Control
var featured_day = ""
var shopping = false
var vet_supplies = false
var location = "Bag"
var category = "All"
var wallet: Label
var feedback: CommandHint
var need_readouts: Dictionary = {}
var detail_overlay: Control
var detail_kind = ""
var detail_wear: Button
var toy_greeting: Control
var continue_button: Button
var detail_count: Label
var detail_action: Button
var detail_notice: CommandHint
var list: GridContainer
var shelf_scroll = preload("res://scripts/remembered_list.gd").new()
var rows: Dictionary = {}
var category_buttons: Dictionary = {}
const CATEGORY_COLORS = {"Featured": Color("fff0bd"), "All": Color("f9d8e2"), "Food": Color("ffdfb5"), "Toys": Color("c8eddd"), "Care": Color("c2ecf4"), "Comfort": Color("e1d9f6"), "Accessories": Color("f9d8e2")}

func _ready() -> void:
 location = "Vet Clinic" if vet_supplies else ("Shop" if shopping else "Bag")
 add_theme_constant_override("margin_left", 0)
 var panel = UI.card()
 panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
 add_child(panel)
 var content = UI.column(10)
 panel.add_child(content)
 var header = BoxContainer.new()
 header.add_theme_constant_override("separation", 12)
 content.add_child(header)
 wallet = UI.label("", 26, UI.TEAL)
 wallet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 header.add_child(wallet)
 var purse = HBoxContainer.new()
 header.add_child(purse)
 var coin = TextureRect.new()
 coin.texture = preload("res://assets/manga/ui/coin.svg")
 coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 coin.custom_minimum_size = Vector2(34, 34)
 purse.add_child(coin)
 var balance = UI.label("", 25)
 balance.autowrap_mode = TextServer.AUTOWRAP_OFF
 purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
 balance.name = "CoinBalance"
 balance.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 purse.add_child(balance)
 wallet.set_meta("balance", balance)
 if not shopping:
  var visit = UI.icon_button("Visit Shop", UI.place_icon("Shop"), host.show_page.bind("Shop"), Color("ffdfb5"))
  visit.custom_minimum_size = Vector2(180, 84)
  visit.size_flags_horizontal = Control.SIZE_SHRINK_END
  header.add_child(visit)
 if vet_supplies:
  content.add_child(UI.hint_label("Get a free checkup first. One treatment starts recovery.", 22))
 var tabs = GridContainer.new()
 tabs.columns = 6
 tabs.set_meta("portrait_columns",3)
 tabs.add_theme_constant_override("separation", 8)
 content.add_child(tabs)
 tabs.visible = not shopping
 var categories = [] if shopping else ["All"] + Goods.CATEGORIES
 if vet_supplies: category = "Care"
 elif shopping and category=="All": category = "Food"
 for title in categories:
  var tab = UI.icon_button(title, Goods.icon({"Featured": "CelebrationTreat", "All": "Treat", "Food": "Treat", "Toys": "Toy", "Care": "Brush", "Comfort": "Bed", "Accessories": "CoralBandana"}[title]), select_category.bind(title), CATEGORY_COLORS[title])
  tab.custom_minimum_size.y = 84
  tab.add_theme_font_size_override("font_size", 23)
  tab.expand_icon = true
  tab.add_theme_constant_override("icon_max_width", 36)
  tabs.add_child(tab)
  category_buttons[title] = tab
 feedback = UI.hint_label("", 21)
 feedback.visible = false
 attach_feedback(content,feedback)
 if not shopping:
  var stats=GridContainer.new()
  stats.columns=2
  stats.add_theme_constant_override("h_separation",18)
  content.add_child(stats)
  for key in ["Hunger","Happiness","Cleanliness","Energy"]:
   var line=HBoxContainer.new()
   line.size_flags_horizontal=Control.SIZE_EXPAND_FILL
   line.add_theme_constant_override("separation",8)
   stats.add_child(line)
   var icon=TextureRect.new()
   icon.texture=UI.care_icon(key)
   icon.custom_minimum_size=Vector2(34,34)
   icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
   icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
   line.add_child(icon)
   var reading=UI.label("",24)
   reading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
   line.add_child(reading)
   need_readouts[key]=reading
 var scroll = shelf_scroll
 scroll.bookmarks = host.list_bookmarks
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 content.add_child(scroll)
 list = GridContainer.new()
 list.columns = 2
 list.add_theme_constant_override("h_separation", 16)
 list.add_theme_constant_override("v_separation", 18)
 list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.add_child(list)
 if vet_supplies or not shopping:
  list.minimum_size_changed.connect(func():
   var fit=vet_supplies or rows.is_empty()
   panel.size_flags_vertical=Control.SIZE_SHRINK_BEGIN if fit else Control.SIZE_EXPAND_FILL
   scroll.custom_minimum_size.y=minf(list.get_combined_minimum_size().y,host.size.y*.45) if fit else 0.0
  )
 Game.changed.connect(refresh)
 rebuild()
 scroll.open_section(location+"/"+category)

func _process(_delta: float) -> void:
 if shopping and not vet_supplies and featured_day != IslandLife.today():
  featured_day = IslandLife.today()
  if category == "Featured":
   rebuild()

func select_category(value: String) -> void:
 shelf_scroll.remember()
 category = value
 if shopping and not vet_supplies: feedback.get_parent().get_node("JuneHandoff").hide()
 feedback.visible = false
 feedback.text = ""
 rebuild()
 shelf_scroll.open_section(location+"/"+category)

func rebuild() -> void:
 for title in category_buttons:
  var tab: Button=category_buttons[title]
  UI.style_control(tab,UI.PRIMARY if title==category else CATEGORY_COLORS[title],true)
  tab.get_meta("caption").add_theme_color_override("font_color",UI.ON_PRIMARY if title==category else UI.CONTROL_INK)
 rows.clear()
 for child in list.get_children():
  list.remove_child(child)
  child.queue_free()
 var display_order: Array = Goods.ITEMS.keys()
 if category == "Featured":
  display_order = Goods.featured()
 elif category == "Food":
  display_order = ["PuppyMeal", "AdultMeal", "PicnicPack", "Treat", "TrainingTreat", "CelebrationTreat"]
 for kind in display_order:
  var item: Dictionary = Goods.ITEMS[kind]
  if shopping and item.get("vet_only", false) != vet_supplies:
   continue
  if category not in ["All", "Featured"] and item.category != category and not (shopping and item.category == {"Toys":"Care","Accessories":"Comfort"}.get(category,"")):
   continue
  if not shopping and Game.items.get(kind, 0) == 0:
   continue
  var card = UI.column(8)
  card.name = kind
  card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  list.add_child(card)
  var picture = UI.picture_button(item.name, Goods.picture(kind), show_details.bind(kind))
  picture.custom_minimum_size = Vector2(280, 200)
  card.add_child(picture)
  var actions = HBoxContainer.new()
  actions.add_theme_constant_override("separation", 12)
  card.add_child(actions)
  var owned = UI.label("", 23)
  owned.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  owned.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
  var information = UI.column(4)
  information.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  actions.add_child(information)
  information.add_child(owned)
  if shopping:
   information.add_child(UI.label("%d coins" % item.price, 24, UI.TEAL))
  var action = UI.icon_button("", UI.place_icon("Shop") if shopping else Goods.icon(kind), perform.bind(kind), UI.PRIMARY)
  action.custom_minimum_size = Vector2(190, 84)
  action.add_theme_font_size_override("font_size", 23)
  actions.add_child(action)
  rows[kind] = {"count": owned, "button": action}
 list.columns=1 if rows.is_empty() else 2
 list.set_meta("wide_columns",list.columns)
 if rows.is_empty():
  var empty=UI.label("Nothing here yet. Visit June's Shop for treats, toys and care goods.",25)
  empty.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  list.add_child(empty)
 refresh()

func refresh() -> void:
 wallet.text = "Leah’s Supplies" if vet_supplies else ("June's Shop" if shopping else Game.puppy_name + "'s Bag")
 if shopping and not vet_supplies: wallet.text={"Food":"Food & treats","Toys":"Toys & care","Accessories":"Style & beds","Comfort":"Home comforts","Care":"Care goods"}.get(category,"June’s daily picks")
 if category == "Featured":
  wallet.text = "June’s daily picks"
 wallet.get_meta("balance").text = "%d coins" % Game.coins
 for key in need_readouts:
  need_readouts[key].text="%s  %d" % [Game.need_label(key),Game.needs[key]]
 for kind in rows:
  update_item_controls(kind, rows[kind].button, rows[kind].count)
 if is_instance_valid(detail_overlay):
  update_item_controls(detail_kind, detail_action, detail_count)
  if is_instance_valid(detail_wear):
   detail_wear.visible = Game.items.get(detail_kind, 0) > 0
   detail_action.visible = not detail_wear.visible
   detail_wear.disabled = Game.life.accessory == detail_kind
   detail_wear.text = "Wearing" if detail_wear.disabled else "Wear"
   detail_wear.accessibility_name = detail_wear.text + " " + Goods.ITEMS[detail_kind].name

func update_item_controls(kind: String, button: Button, count_label: Label) -> void:
 var item: Dictionary = Goods.ITEMS[kind]
 var count = int(Game.items.get(kind, 0))
 count_label.text = "%d of %d in Bag" % [count, item.limit] if item.limit > 1 else ("Owned" if count > 0 else "Reusable")
 count_label.visible=count>0 or not shopping
 var caption: String
 if shopping:
  caption = ("At limit" if item.limit > 1 else "Owned") if count >= item.limit else "Buy"
  button.disabled = count >= item.limit or Game.coins < item.price
  if Game.coins < item.price and count < item.limit:
   count_label.text = "Need %d coins" % (item.price - Game.coins)
   count_label.visible=true
 else:
  if item.category == "Accessories":
   var wearing = Game.life.accessory == kind
   caption = "Wearing" if wearing else "Wear"
   button.disabled = count == 0 or wearing
  elif item.category in ["Toys", "Comfort"]:
   caption = "Decorate"
   button.disabled = count == 0
  else:
   caption = "Equipped" if item.limit == 1 else "Use"
   button.disabled = count == 0 or item.limit == 1 or (not item.get("vet_only",false) and Game.cooldowns.get("Goods", 0) > 0)
 UI.button_caption(button, caption)
 button.accessibility_name = "%s · %s" % [item.name, caption]

func perform(kind: String) -> void:
 if shopping and not vet_supplies:
  feedback.get_parent().get_node("JuneHandoff").hide()
  if is_instance_valid(detail_overlay): detail_notice.get_parent().get_node("JuneHandoff").hide()
 if not shopping and Goods.ITEMS[kind].category == "Accessories":
  wear_preview(kind)
  return
 if not shopping and Goods.ITEMS[kind].category in ["Toys", "Comfort"]:
  host.call_deferred("show_page", "Life:Home")
  return
 var before = int(Game.items.get(kind, 0))
 feedback.visible = true
 feedback.text = Game.buy_item(kind) if shopping else Game.use_item(kind)
 if not Game.save_error.is_empty():
  feedback.text = Game.save_error
 if is_instance_valid(detail_overlay):
  detail_notice.text = feedback.text
  detail_notice.visible = true
 if not shopping and Game.items.get(kind, 0) == 0:
  rebuild()
 refresh()
 if shopping and Game.items.get(kind, 0) > before:
  purchase_feedback(kind)
 elif not shopping and (kind in ["Treat", "TrainingTreat", "Medicine", "Bandage"] or Goods.ITEMS[kind].has("need")) and Game.items.get(kind, 0) < before:
  host.call_deferred("show_page", "Home")

func show_toy_handoff(kind: String) -> void:
 if is_instance_valid(toy_greeting): return
 host.shop_toy_seen_this_visit=true
 get_child(0).hide()
 if is_instance_valid(detail_overlay): detail_overlay.hide()
 toy_greeting=preload("res://scripts/location_greeting.gd").new()
 toy_greeting.texture=Art.JUNE
 toy_greeting.character_name="June"
 toy_greeting.scene_style="Shop"
 toy_greeting.text="I’ll leave the "+Goods.ITEMS[kind].name.to_lower()+" right here for you, "+Game.puppy_name+"!"
 toy_greeting.duration=5
 host.world_host.add_child(toy_greeting)
 continue_button=UI.button("Keep browsing",end_toy_handoff,Color("c8eddd"))
 continue_button.size_flags_vertical=Control.SIZE_SHRINK_END
 continue_button.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
 add_child(continue_button)
 var visit=preload("res://scripts/shop_toy_visit.gd").new()
 visit.host=host
 visit.toy=kind
 visit.resident=toy_greeting.get_child(0)
 visit.finished.connect(end_toy_handoff)
 host.habitat.world.add_child(visit)

func end_toy_handoff() -> void:
 if not is_instance_valid(toy_greeting): return
 toy_greeting.queue_free()
 toy_greeting=null
 var visit=host.habitat.world.get_node_or_null("ShopToyVisit")
 if visit: visit.queue_free()
 continue_button.queue_free()
 get_child(0).show()
 if is_instance_valid(detail_overlay): detail_overlay.show()

func attach_feedback(parent: Control, notice: CommandHint) -> void:
 if not shopping or vet_supplies:
  parent.add_child(notice)
  return
 var row=HBoxContainer.new()
 row.add_theme_constant_override("separation",12)
 parent.add_child(row)
 var handoff=TextureRect.new()
 handoff.name="JuneHandoff"
 handoff.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 handoff.custom_minimum_size=Vector2(94,102)
 handoff.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 handoff.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 handoff.mouse_filter=Control.MOUSE_FILTER_IGNORE
 handoff.hide()
 row.add_child(handoff)
 notice.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 row.add_child(notice)

func purchase_feedback(kind: String) -> void:
 if not vet_supplies and Goods.ITEMS[kind].category=="Toys" and Game.save_error.is_empty():
  show_toy_handoff(kind)
  return
 if not vet_supplies:
  var notice=detail_notice if is_instance_valid(detail_overlay) else feedback
  var handoff=notice.get_parent().get_node("JuneHandoff")
  handoff.texture=Art.work_frames("June")[2]
  handoff.show()
  return
 if Game.reduce_motion: return
 var item=TextureRect.new()
 item.texture=Goods.picture(kind)
 item.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 item.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 item.mouse_filter=Control.MOUSE_FILTER_IGNORE
 item.size=Vector2(110,110)
 host.add_child(item)
 item.global_position=rows[kind].button.global_position-Vector2(0,90)
 var bag=TextureRect.new()
 bag.texture=preload("res://assets/manga/ui/menu_bag.svg")
 bag.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 bag.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 bag.mouse_filter=Control.MOUSE_FILTER_IGNORE
 bag.size=Vector2(70,70)
 bag.position=Vector2(host.size.x-UI.safe_insets().right-80,145)
 host.add_child(bag)
 var animation=host.create_tween()
 animation.tween_property(item,"global_position",bag.global_position,.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
 animation.parallel().tween_property(item,"size",Vector2(45,45),.55)
 animation.tween_property(item,"modulate:a",0.0,.15)
 animation.parallel().tween_property(bag,"modulate:a",0.0,.3)
 animation.tween_callback(item.queue_free)
 animation.tween_callback(bag.queue_free)

func talk_to_june() -> void:
 host.show_resident(Art.JUNE, "June", "Shopkeeper", IslandActivities.greeting(Game,"June","Welcome! Tap a picture to learn about an item.\n\nTreats and shampoo are used up. Toys, brushes and beds stay with you."))

func show_details(kind: String) -> void:
 if is_instance_valid(detail_overlay):
  return
 shelf_scroll.selected_row = kind
 detail_kind = kind
 detail_overlay = Control.new()
 detail_overlay.set_meta("screen_layout_manual", true)
 detail_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 host.add_child(detail_overlay)
 var shade = ColorRect.new()
 shade.color = Color(0.1, 0.18, 0.22, 0.5)
 shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 detail_overlay.add_child(shade)
 var inset = MarginContainer.new()
 inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 detail_overlay.add_child(inset)
 var panel = UI.card()
 panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
 panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
 inset.add_child(panel)
 var content = UI.column(12)
 panel.add_child(content)
 var header = HBoxContainer.new()
 header.add_theme_constant_override("separation", 12)
 content.add_child(header)
 var title = UI.label(Goods.ITEMS[kind].name, 30, UI.TEAL)
 title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 header.add_child(title)
 var close = UI.button("Close", close_details, Color("fff0cf"))
 close.size_flags_horizontal = Control.SIZE_SHRINK_END
 close.custom_minimum_size = Vector2(94, 64)
 close.accessibility_name = "Close item details"
 header.add_child(close)
 var scroll = ScrollContainer.new()
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 content.add_child(scroll)
 var row = BoxContainer.new()
 row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 row.add_theme_constant_override("separation", 16)
 scroll.add_child(row)
 var picture = TextureRect.new()
 picture.texture = Art.dog_pose(Game.breed,false,true) if Goods.ITEMS[kind].category == "Accessories" else Goods.picture(kind)
 if picture.texture is AtlasTexture:
  picture.material = UI.art_cutout()
 if Goods.ITEMS[kind].category == "Accessories":
  var preview_material = ShaderMaterial.new()
  preview_material.shader = preload("res://scripts/dog_style.gdshader")
  preview_material.set_shader_parameter("bandana", Goods.ITEMS[kind].color)
  preview_material.set_shader_parameter("recolor", true)
  picture.material = preview_material
 picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 picture.custom_minimum_size = Vector2(260, 220)
 row.add_child(picture)
 var description = UI.column(16)
 description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 row.add_child(description)
 if Goods.ITEMS[kind].category == "Accessories":
  description.add_child(UI.hint_label("Preview on " + Game.puppy_name, 23, UI.TEAL))
 description.add_child(UI.hint_label(Goods.ITEMS[kind].description, 25))
 if shopping:
  description.add_child(UI.label("Price: %d coins" % Goods.ITEMS[kind].price, 25, UI.TEAL))
 detail_count = UI.label("", 24)
 description.add_child(detail_count)
 detail_notice = UI.hint_label("", 21, UI.TEAL)
 detail_notice.visible = false
 attach_feedback(description,detail_notice)
 var actions = HBoxContainer.new()
 actions.add_theme_constant_override("separation", 16)
 content.add_child(actions)
 detail_action = UI.icon_button("", UI.place_icon("Shop") if shopping else Goods.icon(kind), perform.bind(kind), UI.PRIMARY)
 actions.add_child(detail_action)
 if shopping and Goods.ITEMS[kind].category == "Accessories":
  detail_wear = UI.button("Wear", wear_preview.bind(kind), Color("f9d8e2"))
  actions.add_child(detail_wear)
 var arrange = func():
  if not is_instance_valid(panel) or not is_instance_valid(detail_overlay): return
  var safe = UI.safe_insets()
  inset.offset_left = safe.left
  inset.offset_right = -safe.right
  inset.offset_top = safe.top + minf(110, detail_overlay.size.y * 0.08)
  inset.offset_bottom = -safe.bottom
  var width = minf(780, detail_overlay.size.x - safe.left - safe.right)
  panel.custom_minimum_size.x = width
  row.vertical = width < 590
  picture.custom_minimum_size = Vector2(120, 165) if row.vertical else Vector2(210, 190)
  var frame = panel.get_theme_stylebox("panel").get_minimum_size().y
  var room = detail_overlay.size.y - inset.offset_top - safe.bottom - frame - header.size.y - actions.size.y - 24
  scroll.custom_minimum_size.y = clampf(row.get_combined_minimum_size().y, 0, maxf(0,room))
 detail_overlay.resized.connect(arrange)
 row.minimum_size_changed.connect(arrange, CONNECT_DEFERRED)
 header.resized.connect(arrange)
 actions.resized.connect(arrange)
 arrange.call_deferred()
 refresh()

func wear_preview(kind: String) -> void:
 var notice = detail_notice if is_instance_valid(detail_overlay) else feedback
 notice.visible = true
 if Game.items.get(kind, 0) == 0:
  notice.text = "Buy this accessory first. Previewing is free."
  return
 Game.life.accessory = kind
 Game.save_game()
 notice.text = "Now wearing " + Goods.ITEMS[kind].name.to_lower() + "." if Game.save_error.is_empty() else Game.save_error
 Game.changed.emit()

func close_details() -> void:
 if is_instance_valid(detail_overlay):
  detail_overlay.hide()
  detail_overlay.queue_free()
 detail_overlay = null
 detail_wear = null

func _exit_tree() -> void:
 close_details()

func talk_to_leah() -> void:
 host.show_resident(Art.LEAH, "Leah", "Veterinarian", IslandActivities.greeting(Game,"Leah","Get a free checkup before using medicine or bandages. One treatment starts recovery; extra doses do not help. Treatment at my clinic is always free."))
