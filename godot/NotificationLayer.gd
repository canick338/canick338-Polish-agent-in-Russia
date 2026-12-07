extends CanvasLayer

@onready var panel: PanelContainer = %Panel
@onready var icon: TextureRect = %Icon
@onready var name_label: Label = %Name
@onready var title_label: Label = $Panel/HBox/VBox/Title

var _queue: Array[Dictionary] = []
var _is_showing: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameGlobal.card_unlocked.connect(_on_card_unlocked)
	panel.position.y = -140


func _on_card_unlocked(card_id: String) -> void:
	if card_id not in GameGlobal.CARD_DATABASE:
		return

	var data = GameGlobal.CARD_DATABASE[card_id]
	var tex: Texture2D = null
	var tex_path: String = str(data.get("texture_path", ""))
	if tex_path != "" and ResourceLoader.exists(tex_path):
		tex = load(tex_path)

	show_notification(tr(str(data.get("name", card_id))), "ДОБАВЛЕНО В ДОСЬЕ", tex)


func show_notification(message: String, title: String = "УВЕДОМЛЕНИЕ", icon_texture: Texture2D = null) -> void:
	_queue.append({
		"title": title,
		"message": message,
		"icon": icon_texture
	})
	if not _is_showing:
		_process_queue()


func _process_queue() -> void:
	if _queue.is_empty():
		_is_showing = false
		return

	_is_showing = true
	var item: Dictionary = _queue.pop_front()

	if title_label:
		title_label.text = item["title"]
	if name_label:
		name_label.text = item["message"]
	if icon:
		if item["icon"] != null:
			icon.texture = item["icon"]
			icon.visible = true
		else:
			icon.texture = null
			icon.visible = false

	if has_node("/root/AudioManager"):
		AudioManager.play_event("notification")

	var tween = create_tween()
	tween.tween_property(panel, "position:y", 16.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(2.6)
	tween.tween_property(panel, "position:y", -140.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tween.finished
	if is_inside_tree():
		_process_queue()
