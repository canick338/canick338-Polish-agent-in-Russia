class_name ChoiceSelector
extends VBoxContainer

signal choice_made(target_id)


func display(choices: Array) -> void:
	_clear()
	if choices.is_empty():
		return

	for choice in choices:
		var button := Button.new()
		button.text = str(choice.get("label", ""))
		button.pressed.connect(_on_Button_pressed.bind(int(choice.get("target", -1))))
		add_child(button)

	if get_child_count() > 0:
		var first_btn := get_child(0) as Button
		if first_btn:
			first_btn.grab_focus()


func _clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()


func _on_Button_pressed(target_id: int) -> void:
	_clear()
	choice_made.emit(target_id)
