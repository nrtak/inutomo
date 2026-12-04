extends ScrollContainer

var bookmarks: Dictionary
var section := ""
var selected_row := ""
var revision := 0
var restoring := false

func _exit_tree() -> void:
	remember()

func remember() -> void:
	if section.is_empty() or restoring or get_child_count()==0: return
	var state = {"offset":scroll_vertical}
	var row = get_child(0).get_node_or_null(NodePath(selected_row)) if not selected_row.is_empty() else null
	if row is Control and row.position.y+row.size.y>scroll_vertical and row.position.y<scroll_vertical+size.y:
		state.row = selected_row
		state.inset = row.position.y-scroll_vertical
	bookmarks[section] = state

func open_section(key: String) -> void:
	revision += 1
	var current_revision = revision
	section = key
	var state: Dictionary = bookmarks.get(key,{})
	selected_row = state.get("row","")
	scroll_vertical = 0
	if state.is_empty():
		restoring = false
		return
	restoring = true
	# Let the grid and scroll bounds settle at the current phone width.
	for frame in 2:
		await get_tree().process_frame
		if not is_inside_tree() or current_revision!=revision: return
	var row = get_child(0).get_node_or_null(NodePath(selected_row)) if not selected_row.is_empty() else null
	scroll_vertical = roundi(row.position.y-state.inset) if row is Control else int(state.offset)
	restoring = false
