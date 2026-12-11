extends VBoxContainer
## Keep longer conversations readable in the available width, including on a short phone.
var words: CommandHint
var paging: HBoxContainer
var previous: Button
var following: Button
var counter: Label
var pages: Array[String] = []
var page := 0
var message := ""
var measured_width := -1.0
var measured_lines := 0

func _ready() -> void:
	words = UI.hint_label("",25)
	add_child(words)
	paging = HBoxContainer.new()
	paging.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(paging)
	previous = UI.button("‹",turn.bind(-1))
	previous.tooltip_text="Previous page"
	previous.accessibility_name="Previous page"
	following = UI.button("Next",turn.bind(1),UI.PRIMARY)
	counter = UI.label("",20,UI.TEAL_INK)
	counter.autowrap_mode=TextServer.AUTOWRAP_OFF
	counter.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	for button in [previous,following]:
		button.custom_minimum_size = Vector2(88,56)
		button.add_theme_font_size_override("font_size",21)
	previous.custom_minimum_size.x=56
	paging.add_child(previous)
	paging.add_child(counter)
	paging.add_child(following)
	paging.hide()
	resized.connect(reflow)
	get_viewport().size_changed.connect(reflow)

func say(value: String) -> void:
	message = value
	page = 0
	measured_width = -1
	reflow()

func reflow() -> void:
	if not is_inside_tree() or not is_instance_valid(words): return
	var line_limit=2 if get_viewport_rect().size.y<800 else 4
	if measured_width==size.x and measured_lines==line_limit: return
	measured_width=size.x
	measured_lines=line_limit
	var initial_width=minf(570,get_viewport_rect().size.x-48)-64
	var width=maxf(100,(size.x if size.x>0 else initial_width)-6)
	var font=words.get_theme_font("bold_font")
	var font_size=words.get_theme_font_size("normal_font_size")
	var limit=font.get_height(font_size)*line_limit+.5
	var current=""
	pages.clear()
	for paragraph in message.split("\n",false):
		for word in paragraph.split(" ",false):
			var line = current + ("" if current.is_empty() or current.ends_with("\n") else " ") + word
			if not current.strip_edges().is_empty() and font.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,width,font_size).y>limit:
				var boundary=current.rfind("\n")
				for ending in [". ","! ","? "]:
					boundary=maxi(boundary,current.rfind(ending))
				if boundary>=current.length()*.5:
					pages.append(current.left(boundary+1).strip_edges())
					current=(current.substr(boundary+1).strip_edges()+" "+word).strip_edges()
				else:
					pages.append(current.strip_edges())
					current=word
			else:
				current=line
		current+="\n"
	pages.append(current.strip_edges())
	page=clampi(page,0,pages.size()-1)
	display()

func turn(direction: int) -> void:
	page=clampi(page+direction,0,pages.size()-1)
	display()

func display() -> void:
	words.set_hint(pages[page])
	paging.visible=pages.size()>1
	counter.text="%d of %d" % [page+1,pages.size()]
	previous.disabled=page==0
	following.disabled=page==pages.size()-1
