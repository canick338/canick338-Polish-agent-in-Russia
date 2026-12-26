class_name JSONDialogueLoader
extends RefCounted

const KEY_END_OF_SCENE := -1
const KEY_RESTART_SCENE := -2
const ERROR_NONEXISTENT_JUMP_POINT := -3

# Monotonic node ID allocator (prevents any index collisions in nested/sibling branches)
var _next_id: int = 0

# Mapping for jump points
var _jump_points := {}
var _unresolved_jump_nodes := []


func load_scene(path: String) -> SceneTranspiler.DialogueTree:
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		push_error("Failed to open JSON file: " + path)
		return null

	var content = file.get_as_text()
	var json = JSON.new()
	var error = json.parse(content)
	if error != OK:
		push_error("JSON Parse Error in %s at line %s: %s" % [path, json.get_error_line(), json.get_error_message()])
		return null

	var data = json.data
	if not data is Array:
		push_error("Root of dialogue JSON must be an Array: " + path)
		return null

	return _build_tree(data, path)


func _alloc_id() -> int:
	var id := _next_id
	_next_id += 1
	return id


func _build_tree(data: Array, source_path: String = "") -> SceneTranspiler.DialogueTree:
	_next_id = 0
	_jump_points.clear()
	_unresolved_jump_nodes.clear()

	var tree = SceneTranspiler.DialogueTree.new()
	tree.index = 0

	_process_block(data, tree, KEY_END_OF_SCENE)
	tree.index = _next_id

	for jump_node in _unresolved_jump_nodes:
		push_warning("JSONDialogueLoader: Unresolved jump target '%s' in %s" % [jump_node.jump_point, source_path])

	return tree


## Compiles a JSON block into tree.nodes and links its tail to `exit_target`.
## Returns the entry node ID of this block (or `exit_target` if empty).
func _process_block(block: Array, tree: SceneTranspiler.DialogueTree, exit_target: int) -> int:
	var entry_id: int = -1
	var prev_sequential: SceneTranspiler.BaseNode = null
	var pending_marks: Array[String] = []

	for item in block:
		if not item is Dictionary:
			continue

		var type: String = str(item.get("type", ""))

		# Marks don't create runtime nodes; attach them to the next emitted node
		if type == "command" and str(item.get("name", "")) == "mark":
			var args: Array = item.get("args", [])
			var mark_name: String = str(_clean_value(args[0])) if args.size() > 0 else ""
			if mark_name != "":
				pending_marks.append(mark_name)
			continue

		if type == "choice":
			var node_id := _alloc_id()
			var join_id := _alloc_id()
			var join_node := SceneTranspiler.PassCommandNode.new(exit_target)
			tree.nodes[join_id] = join_node

			var choice_node := _create_choice_node(tree, item, join_id)
			_attach_event(choice_node, item)
			tree.nodes[node_id] = choice_node

			if entry_id == -1:
				entry_id = node_id
			_resolve_pending_marks(pending_marks, node_id)
			if prev_sequential != null:
				prev_sequential.next = node_id
			prev_sequential = join_node
			continue

		if type == "if":
			var node_id := _alloc_id()
			var join_id := _alloc_id()
			var join_node := SceneTranspiler.PassCommandNode.new(exit_target)
			tree.nodes[join_id] = join_node

			var cond_node := _create_conditional_node(tree, item, join_id)
			_attach_event(cond_node, item)
			tree.nodes[node_id] = cond_node

			if entry_id == -1:
				entry_id = node_id
			_resolve_pending_marks(pending_marks, node_id)
			if prev_sequential != null:
				prev_sequential.next = node_id
			prev_sequential = join_node
			continue

		var node: SceneTranspiler.BaseNode = null
		match type:
			"dialogue":
				node = _create_dialogue_node(exit_target, item)
			"command":
				node = _create_command_node(exit_target, item)
			_:
				push_warning("Unknown JSON node type: " + type)

		if node:
			var node_id := _alloc_id()
			_attach_event(node, item)
			tree.nodes[node_id] = node

			if entry_id == -1:
				entry_id = node_id
			_resolve_pending_marks(pending_marks, node_id)
			if prev_sequential != null:
				prev_sequential.next = node_id

			# Nodes that transfer control unconditionally should not have their `next`
			# overwritten by subsequent unreachable nodes in the same block.
			if node is SceneTranspiler.JumpCommandNode \
				or node is SceneTranspiler.SceneCommandNode \
				or node is SceneTranspiler.RestartCommandNode:
				prev_sequential = null
			else:
				prev_sequential = node

	# Resolve any trailing marks placed at the end of a block
	if not pending_marks.is_empty():
		var target_for_marks := exit_target
		if target_for_marks == KEY_END_OF_SCENE:
			target_for_marks = _alloc_id()
			var end_pass := SceneTranspiler.PassCommandNode.new(KEY_END_OF_SCENE)
			tree.nodes[target_for_marks] = end_pass
			if prev_sequential != null:
				prev_sequential.next = target_for_marks
			if entry_id == -1:
				entry_id = target_for_marks
		_resolve_pending_marks(pending_marks, target_for_marks)

	return entry_id if entry_id != -1 else exit_target


func _resolve_pending_marks(pending_marks: Array[String], target_id: int) -> void:
	for mark_name in pending_marks:
		_add_jump_point(mark_name, target_id)
	pending_marks.clear()


func _attach_event(node: SceneTranspiler.BaseNode, item: Dictionary) -> void:
	var evt = item.get("signal", null)
	if evt == null:
		evt = item.get("event", null)

	if evt:
		if evt is String:
			node.event = {"name": evt, "args": []}
		elif evt is Dictionary:
			node.event = evt.duplicate(true)
			if not node.event.has("args"):
				node.event["args"] = []
		else:
			push_warning("Invalid event format in JSON: " + str(evt))


func _create_dialogue_node(next_idx: int, data: Dictionary) -> SceneTranspiler.DialogueNode:
	var node = SceneTranspiler.DialogueNode.new(next_idx, str(data.get("text", "")))

	if data.has("character"):
		node.character = str(_clean_value(data["character"]))
	if data.has("mood"):
		node.expression = str(_clean_value(data["mood"]))
	if data.has("expression"):
		node.expression = str(_clean_value(data["expression"]))
	if data.has("animation"):
		node.animation = str(_clean_value(data["animation"]))
	if data.has("side"):
		node.side = str(_clean_value(data["side"]))
	if data.has("translation_key"):
		node.translation_key = str(_clean_value(data["translation_key"]))

	return node


func _create_command_node(next_idx: int, data: Dictionary) -> SceneTranspiler.BaseNode:
	var cmd_name: String = str(data.get("name", ""))
	var args: Array = data.get("args", [])

	match cmd_name:
		"background":
			var bg_name = str(_clean_value(args[0])) if args.size() > 0 else ""
			var node = SceneTranspiler.BackgroundCommandNode.new(next_idx, bg_name)
			if args.size() > 1:
				node.transition = str(_clean_value(args[1]))
			return node

		"scene":
			var scene_path = str(_clean_value(args[0])) if args.size() > 0 else ""
			return SceneTranspiler.SceneCommandNode.new(KEY_END_OF_SCENE, scene_path)

		"end_scene":
			return SceneTranspiler.SceneCommandNode.new(KEY_END_OF_SCENE, "WorldMap")

		"restart_scene":
			return SceneTranspiler.RestartCommandNode.new(KEY_RESTART_SCENE)

		"jump":
			var jump_point = str(_clean_value(args[0])) if args.size() > 0 else ""
			if _jump_points.has(jump_point):
				return SceneTranspiler.JumpCommandNode.new(_jump_points[jump_point])
			else:
				var node = SceneTranspiler.JumpCommandNode.new(KEY_END_OF_SCENE)
				node.jump_point = jump_point
				_unresolved_jump_nodes.append(node)
				return node

		"transition":
			var trans_name = str(_clean_value(args[0])) if args.size() > 0 else ""
			return SceneTranspiler.TransitionCommandNode.new(next_idx, trans_name)

		"cutscene":
			var vid_path = str(_clean_value(args[0])) if args.size() > 0 else ""
			if not vid_path.begins_with("res://"):
				vid_path = "res://Cutscenes/" + vid_path
			if not vid_path.ends_with(".ogv") and not vid_path.ends_with(".webm"):
				vid_path += ".ogv"

			var node = SceneTranspiler.CutsceneCommandNode.new(next_idx, vid_path)
			if args.size() > 1:
				node.can_skip = str(args[1]) == "true"
			if args.size() > 2:
				node.auto_continue = str(args[2]) == "true"
			return node

		"minigame":
			var game_name = str(_clean_value(args[0])) if args.size() > 0 else ""
			return SceneTranspiler.MinigameCommandNode.new(next_idx, game_name)

		"set":
			var symbol = str(_clean_value(args[0])) if args.size() > 0 else ""
			var val = args[1] if args.size() > 1 else null
			return SceneTranspiler.SetCommandNode.new(next_idx, symbol, val)

		"unlock":
			var card_id = str(_clean_value(args[0])) if args.size() > 0 else ""
			return SceneTranspiler.UnlockCommandNode.new(next_idx, card_id)

		"achievement":
			var ach_id = str(_clean_value(args[0])) if args.size() > 0 else ""
			return SceneTranspiler.AchievementCommandNode.new(next_idx, ach_id)

		"shake":
			var target = str(_clean_value(args[0])) if args.size() > 0 else "camera"
			var intensity = float(args[1]) if args.size() > 1 else 1.0
			return SceneTranspiler.ShakeCommandNode.new(next_idx, target, intensity)

		"wait":
			var duration = float(args[0]) if args.size() > 0 else 0.5
			return SceneTranspiler.WaitCommandNode.new(next_idx, duration)

		"cinematic":
			if args.size() < 1:
				push_error("Cinematic command requires image path")
				return null

			var image_path = str(_clean_value(args[0]))
			if image_path not in ["hide", "clear", "none"] and not image_path.begins_with("res://"):
				if not "/" in image_path:
					image_path = "res://Story/CG/" + image_path

			var node = SceneTranspiler.CinematicCommandNode.new(next_idx, image_path)
			if args.size() > 1:
				node.effect = str(_clean_value(args[1]))
			if args.size() > 2:
				node.duration = float(args[2])
			return node

		"camera":
			var preset = str(_clean_value(args[0])) if args.size() > 0 else "wide"
			var cam_dur = float(args[1]) if args.size() > 1 else 0.55
			return SceneTranspiler.CameraCommandNode.new(next_idx, preset, cam_dur)

		_:
			push_warning("Unknown command: " + cmd_name)
			return null


func _create_choice_node(tree: SceneTranspiler.DialogueTree, data: Dictionary, join_id: int) -> SceneTranspiler.ChoiceTreeNode:
	var options = data.get("options", [])
	var choices = []

	for opt in options:
		if not opt is Dictionary:
			continue
		var opt_text = str(opt.get("text", ""))
		var children = opt.get("children", [])
		var block_entry_id := _process_block(children, tree, join_id)

		choices.append({
			"label": opt_text,
			"target": block_entry_id
		})

	return SceneTranspiler.ChoiceTreeNode.new(join_id, choices)


func _create_conditional_node(tree: SceneTranspiler.DialogueTree, data: Dictionary, join_id: int) -> SceneTranspiler.ConditionalTreeNode:
	# IF Block
	var if_cond_str = str(data.get("condition", "true"))
	var if_block_data = data.get("then", [])
	var if_entry_id := _process_block(if_block_data, tree, join_id)
	var if_expr = _create_expression_object(if_cond_str)
	var if_node = SceneTranspiler.ConditionalBlockNode.new(if_entry_id, if_expr)

	# ELIF Blocks
	var elif_nodes = []
	var elif_data_list = data.get("elif", [])
	for ef_data in elif_data_list:
		if not ef_data is Dictionary:
			continue
		var ef_cond = str(ef_data.get("condition", "true"))
		var ef_block = ef_data.get("then", [])
		var ef_entry_id := _process_block(ef_block, tree, join_id)
		var ef_expr = _create_expression_object(ef_cond)
		elif_nodes.append(SceneTranspiler.ConditionalBlockNode.new(ef_entry_id, ef_expr))

	# ELSE Block
	var else_node = null
	if data.has("else"):
		var else_data = data.get("else", [])
		var else_entry_id := _process_block(else_data, tree, join_id)
		else_node = SceneTranspiler.ConditionalBlockNode.new(else_entry_id, null)

	var tree_node = SceneTranspiler.ConditionalTreeNode.new(join_id, if_node)
	tree_node.elif_blocks = elif_nodes
	tree_node.else_block = else_node
	return tree_node


func _create_expression_object(cond_str: String):
	return SceneParser.BaseExpression.new("RAW_STRING", cond_str)


func _clean_value(val):
	return val


func _add_jump_point(mark_name: String, index: int) -> void:
	if _jump_points.has(mark_name):
		return
	_jump_points[mark_name] = index

	var remaining := []
	for jump_node in _unresolved_jump_nodes:
		if jump_node.jump_point == mark_name:
			jump_node.next = index
		else:
			remaining.append(jump_node)
	_unresolved_jump_nodes = remaining
