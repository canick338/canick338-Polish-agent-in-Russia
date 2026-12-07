extends Control
## Сцена карточной игры "21" (очки) с реакциями Данилы и Рабочего

# UI ссылки
@onready var player_hand_container: HBoxContainer = %PlayerHand
@onready var dealer_hand_container: HBoxContainer = %DealerHand
@onready var player_score_label: Label = %PlayerScoreLabel
@onready var dealer_score_label: Label = %DealerScoreLabel
@onready var match_score_label: Label = %MatchScoreLabel
@onready var status_label: Label = %StatusLabel
@onready var hit_button: TextureButton = %HitButton
@onready var stand_button: TextureButton = %StandButton
@onready var next_round_button: Button = %NextRoundButton
@onready var new_game_button: Button = %NewGameButton

@onready var danila_portrait: TextureRect = $DanilaContainer/DanilaPortrait
@onready var worker_portrait: TextureRect = $WorkerContainer/WorkerPortrait
@onready var balance_label: Label = %BalanceLabel
@onready var current_bet_label: Label = %BetLabel
@onready var betting_overlay: Control = %BettingOverlay
@onready var bets_hbox: HBoxContainer = %BetsHBox

# Текстуры эмоций Данилы
const TEX_DANI_NEUTRAL = preload("res://Characters/Danila/danila_neutral.png")
const TEX_DANI_HAPPY = preload("res://Characters/Danila/danila_happy.png")
const TEX_DANI_SORRY = preload("res://Characters/Danila/danila_worried.png")
const TEX_DANI_SAD = preload("res://Characters/Danila/danila_sad.png")
const TEX_DANI_SHOCKED = preload("res://Characters/Danila/danila_surprised.png")

# Текстуры эмоций Рабочего (заглушки загружаются по путям)
const WORKER_PATH = "res://Characters/Worker/"
var tex_worker_neutral: Texture2D
var tex_worker_happy: Texture2D
var tex_worker_angry: Texture2D
var tex_worker_smug: Texture2D

var deck: Array[Card] = []
var player_hand: Array[Card] = []
var dealer_hand: Array[Card] = []
var player_score: int = 0
var dealer_score: int = 0
var current_bet: int = 0
var game_state: String = "intro" # intro, betting, playing, match_ended

# Match System
var player_match_wins: int = 0
var dealer_match_wins: int = 0
const WINS_NEEDED: int = 3

signal card_game_finished(player_won: bool, player_score: int, dealer_score: int)

# Звуки
var card_sound: AudioStreamPlayer
var chip_sound: AudioStreamPlayer
var card_slide_sound: AudioStreamPlayer

var loans_taken: int = 0
const MAX_LOANS: int = 1

func _ready():
	_load_worker_assets()
	_setup_audio()
	
	# Подключить кнопки игрового процесса
	if hit_button: 
		hit_button.pressed.connect(_on_hit_pressed)
		_connect_button_animations(hit_button)
	if stand_button: 
		stand_button.pressed.connect(_on_stand_pressed)
		_connect_button_animations(stand_button)
	if next_round_button: next_round_button.pressed.connect(_start_next_round)
	if new_game_button: new_game_button.pressed.connect(_on_new_game_pressed)
	
	# Кнопки меню (IntroOverlay)
	if %StartGameButton: %StartGameButton.pressed.connect(_on_intro_start_pressed)
	# ExitButton — выход из ИНТРО (с подтверждением)
	if %ExitButton: %ExitButton.pressed.connect(_on_quit_pressed)
	# SkipButton — выход ВО ВРЕМЯ игры (с подтверждением)
	var skip_btn = get_node_or_null("UI/SkipButton")
	if skip_btn: skip_btn.pressed.connect(_on_quit_pressed)
	
	# Подключить кнопки ставок
	for btn in bets_hbox.get_children():
		if btn is Button:
			btn.pressed.connect(_on_bet_pressed.bind(btn))
			
	if %BegButton:
		%BegButton.pressed.connect(_on_beg_pressed)
	if %StealButton:
		%StealButton.pressed.connect(_on_steal_pressed)
	if %BossContinueButton:
		%BossContinueButton.pressed.connect(_on_boss_continue_pressed)
	if %RestartButton:
		%RestartButton.pressed.connect(_on_restart_pressed)
	
	_set_danila_emotion(TEX_DANI_NEUTRAL)
	_set_worker_emotion(tex_worker_neutral)
	
	# Показать интро, скрыть игровые элементы
	%IntroOverlay.visible = true
	betting_overlay.visible = false
	if skip_btn: skip_btn.visible = false  # Скрыта до начала игры
	
	# Clear editor placeholders
	_clear_hand_containers()




func _create_exit_overlay():
	"""Создаёт оверлей подтверждения выхода."""
	var overlay = PanelContainer.new()
	overlay.name = "ExitOverlay"
	overlay.z_index = 20
	overlay.set_anchors_preset(Control.PRESET_CENTER)
	overlay.custom_minimum_size = Vector2(500, 250)
	overlay.offset_left = -250
	overlay.offset_top = -125
	overlay.offset_right = 250
	overlay.offset_bottom = 125
	overlay.visible = false
	
	# Стиль панели
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.08, 0.95)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_right = 12
	style.corner_radius_bottom_left = 12
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.8, 0.6, 0.2, 0.8)
	overlay.add_theme_stylebox_override("panel", style)
	
	var vbox = VBoxContainer.new()
	vbox.name = "VBoxContainer"
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 15)
	overlay.add_child(vbox)
	
	# Текст диалога
	var dialog_label = Label.new()
	dialog_label.name = "ExitDialogLabel"
	dialog_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dialog_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_label.add_theme_font_size_override("font_size", 18)
	vbox.add_child(dialog_label)
	
	# Кнопки
	var btn_box = HBoxContainer.new()
	btn_box.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_box.add_theme_constant_override("separation", 20)
	vbox.add_child(btn_box)
	
	var stay_btn = Button.new()
	stay_btn.name = "StayButton"
	stay_btn.text = "Остаться"
	stay_btn.custom_minimum_size = Vector2(140, 45)
	stay_btn.add_theme_font_size_override("font_size", 16)
	stay_btn.pressed.connect(_on_exit_stay)
	btn_box.add_child(stay_btn)
	
	var leave_btn = Button.new()
	leave_btn.name = "LeaveButton"
	leave_btn.text = "Уйти"
	leave_btn.custom_minimum_size = Vector2(140, 45)
	leave_btn.add_theme_font_size_override("font_size", 16)
	leave_btn.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	leave_btn.pressed.connect(_on_exit_confirm)
	btn_box.add_child(leave_btn)
	
	
	var ui_layer = get_node_or_null("UI")
	if ui_layer:
		ui_layer.add_child(overlay)
	else:
		add_child(overlay)


func _on_quit_pressed():
	"""Обработка нажатия кнопки выхода с учётом контекста."""
	var ui_layer = get_node_or_null("UI")
	var overlay = ui_layer.get_node_or_null("ExitOverlay") if ui_layer else get_node_or_null("ExitOverlay")
	
	# Создать оверлей если его нет
	if not overlay:
		_create_exit_overlay()
		overlay = ui_layer.get_node_or_null("ExitOverlay") if ui_layer else get_node_or_null("ExitOverlay")
	
	var label: Label = null
	
	# Найти ExitDialogLabel в дереве
	for child in overlay.get_children():
		if child is VBoxContainer:
			for sub in child.get_children():
				if sub.name == "ExitDialogLabel":
					label = sub
					break
	
	if not label:
		# Safety fallback — just quit
		card_game_finished.emit(false, player_match_wins, dealer_match_wins)
		return
	
	# Контекстный диалог
	match game_state:
		"intro":
			label.text = "Данила: \"Некогда мне в карты играть.\"\n\nОтказаться от игры?"
			_set_danila_emotion(TEX_DANI_NEUTRAL)
		"playing":
			# Середина раунда — нельзя просто уйти
			label.text = "Рабочий: \"Хаха, сбежать решил? Давай хоть раунд доиграем!\"\n\nТочно хотите уйти посреди игры?"
			_set_worker_emotion(tex_worker_smug)
		"betting":
			# Фаза ставок — можно уйти спокойно
			if player_match_wins > dealer_match_wins:
				label.text = "Данила: \"Надо уходить в нужный момент. Сегодня я в ударе!\"\n\nУйти победителем?"
				_set_danila_emotion(TEX_DANI_HAPPY)
			elif player_match_wins < dealer_match_wins:
				label.text = "Данила: \"Не мой день сегодня...\"\n\nУйти из-за стола?"
				_set_danila_emotion(TEX_DANI_SAD)
			else:
				label.text = "Данила: \"Извините, мужики, устал сегодня. Не в духе.\"\n\nУйти из-за стола?"
				_set_danila_emotion(TEX_DANI_NEUTRAL)
		"round_ended", "match_ended":
			# Между раундами
			if player_match_wins >= WINS_NEEDED:
				label.text = "Данила: \"Отличная игра! Но мне пора.\"\nРабочий: \"Ладно, победитель. До следующего раза!\"\n\nЗавершить игру?"
				_set_danila_emotion(TEX_DANI_HAPPY)
				_set_worker_emotion(tex_worker_happy)
			else:
				label.text = "Данила: \"Хватит на сегодня.\"\nРабочий: \"Как хочешь, новичок.\"\n\nЗавершить игру?"
				_set_danila_emotion(TEX_DANI_NEUTRAL)
		_:
			label.text = "Завершить карточную игру?"
	
	overlay.visible = true


func _on_exit_stay():
	"""Игрок решил остаться."""
	var ui_layer = get_node_or_null("UI")
	var overlay = ui_layer.get_node_or_null("ExitOverlay") if ui_layer else get_node_or_null("ExitOverlay")
	if overlay:
		overlay.visible = false
	
	# Восстановить эмоции
	_set_danila_emotion(TEX_DANI_NEUTRAL)
	_set_worker_emotion(tex_worker_neutral)


func _on_exit_confirm():
	"""Игрок подтвердил выход."""
	var ui_layer = get_node_or_null("UI")
	var overlay = ui_layer.get_node_or_null("ExitOverlay") if ui_layer else get_node_or_null("ExitOverlay")
	if overlay:
		overlay.visible = false
	
	game_state = "exited"
	var player_won = player_match_wins > dealer_match_wins
	card_game_finished.emit(player_won, player_match_wins, dealer_match_wins)


func _on_beg_pressed():
	# Trigger Boss Warning instead of immediate money
	%BossOverlay.visible = true
	var boss_tex = load("res://Characters/boss_of_factory/boss_of_factory_suspicious.png")
	%BossOverlay/BossSprite.texture = boss_tex
	%BossOverlay/BossText.text = "ЕЩЕ АВАНС? ЭТО КРАЙНИЙ РАЗ! (%d/%d)" % [loans_taken + 1, MAX_LOANS]
	%BossContinueButton.visible = true

func _on_boss_continue_pressed():
	%BossOverlay.visible = false
	loans_taken += 1
	GameGlobal.add_money(30, "Аванс от Бронислава")
	status_label.text = "Босс дал аванс, но он недоволен..."
	_set_danila_emotion(TEX_DANI_SORRY)
	start_betting_phase()

func _on_steal_pressed():
	# Trigger angry boss instantly
	_show_boss_game_over()

func _on_intro_start_pressed():
	%IntroOverlay.visible = false
	
	# Скрыть кнопку интро, показать кнопку выхода из игры
	if %ExitButton: %ExitButton.visible = false
	var skip_btn = get_node_or_null("UI/SkipButton")
	if skip_btn: skip_btn.visible = true
	
	start_betting_phase()

func _load_worker_assets():
	if ResourceLoader.exists(WORKER_PATH + "worker_neutral.png"):
		tex_worker_neutral = load(WORKER_PATH + "worker_neutral.png")
	if ResourceLoader.exists(WORKER_PATH + "worker_happy.png"):
		tex_worker_happy = load(WORKER_PATH + "worker_happy.png")
	if ResourceLoader.exists(WORKER_PATH + "worker_angry.png"):
		tex_worker_angry = load(WORKER_PATH + "worker_angry.png")
	if ResourceLoader.exists(WORKER_PATH + "worker_smug.png"):
		tex_worker_smug = load(WORKER_PATH + "worker_smug.png")

func _setup_audio():
	var sfx_bus := AudioManager.BUS_SFX if has_node("/root/AudioManager") else "Master"
	card_sound = AudioStreamPlayer.new()
	card_sound.name = "CardSound"
	card_sound.bus = sfx_bus
	add_child(card_sound)
	if ResourceLoader.exists("res://boardgamePackAsset/Bonus/cardPlace1.ogg"):
		card_sound.stream = load("res://boardgamePackAsset/Bonus/cardPlace1.ogg")
	
	chip_sound = AudioStreamPlayer.new()
	chip_sound.name = "ChipSound"
	chip_sound.bus = sfx_bus
	add_child(chip_sound)
	if ResourceLoader.exists("res://boardgamePackAsset/Bonus/chipsCollide1.ogg"):
		chip_sound.stream = load("res://boardgamePackAsset/Bonus/chipsCollide1.ogg")
	
	card_slide_sound = AudioStreamPlayer.new()
	card_slide_sound.name = "CardSlideSound"
	card_slide_sound.bus = sfx_bus
	add_child(card_slide_sound)
	if ResourceLoader.exists("res://boardgamePackAsset/Bonus/cardSlide1.ogg"):
		card_slide_sound.stream = load("res://boardgamePackAsset/Bonus/cardSlide1.ogg")

func start_betting_phase():
	game_state = "betting"
	current_bet = 0
	player_match_wins = 0
	dealer_match_wins = 0
	_update_money_ui()
	_update_match_score_ui()
	
	betting_overlay.visible = true
	betting_overlay.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(betting_overlay, "modulate:a", 1.0, 0.3)
	
	%InternalBalanceLabel.text = "ВАШ БАЛАНС: %s" % GameGlobal.format_money(GameGlobal.player_money)
	
	hit_button.visible = false
	stand_button.visible = false
	new_game_button.visible = false
	next_round_button.visible = false
	
	# Bankruptcy Check
	if GameGlobal.player_money < 10:
		%BetsHBox.visible = false
		
		# If we have loans left, show Beg button.
		if loans_taken < MAX_LOANS:
			%BegButton.visible = true
			%StealButton.visible = false
			status_label.text = "У вас нет денег..."
			%InternalBalanceLabel.text = "ДЕНЕГ НЕТ!"
			_set_danila_emotion(TEX_DANI_SORRY)
			_set_worker_emotion(tex_worker_smug)
		
		# If no loans left, show Steal button.
		else:
			%BegButton.visible = false
			%StealButton.visible = true
			status_label.text = "Кредит исчерпан. Но есть вариант..."
			%InternalBalanceLabel.text = "ВЫ БАНКРОТ"
			_set_danila_emotion(TEX_DANI_SHOCKED)
			_set_worker_emotion(tex_worker_happy)

	else:
		%BegButton.visible = false
		%StealButton.visible = false
		%BetsHBox.visible = true
		status_label.text = "Сделайте вашу ставку на матч..."
		_update_bet_buttons()
		_set_worker_emotion(tex_worker_smug)

# Update _show_boss_game_over
func _show_boss_game_over():
	%BegButton.visible = false
	%StealButton.visible = false
	status_label.text = ""
	%BossOverlay.visible = true
	%BossContinueButton.visible = false
	%GameOverLabel.visible = false
	%RestartButton.visible = false
	
	var boss_tex = load("res://Characters/boss_of_factory/boss_of_factory_angry.png")
	%BossOverlay/BossSprite.texture = boss_tex
	%BossOverlay/BossText.text = "ТЫ ЧТО ТВОРИШЬ?! Я ВИЖУ ВСЁ!! ВОР!! \nУВОЛЕН!!!"
	
	GameGlobal.unlock_card("card_bronislav")
	
	# Glitch Effect
	var mat = %BossOverlay/BossSprite.material as ShaderMaterial
	if mat:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(mat, "shader_parameter/shake_power", 0.1, 0.5).set_trans(Tween.TRANS_BOUNCE)
		tween.tween_property(mat, "shader_parameter/color_rate", 0.05, 1.0)
		
		tween.chain().tween_interval(1.5)
		tween.chain().tween_property(mat, "shader_parameter/shake_power", 0.0, 1.0).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(mat, "shader_parameter/color_rate", 0.0, 1.0)
	
	# Camera Zoom & Sequential Shake
	var cam = $Camera2D
	if cam:
		cam.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
		cam.position = get_viewport_rect().size / 2
		
		var zoom_tw = create_tween()
		zoom_tw.tween_property(cam, "zoom", Vector2(1.2, 1.2), 3.0).set_trans(Tween.TRANS_SINE)
		
		var shake_tw = create_tween()
		for i in range(20):
			var offset = Vector2(randf_range(-10, 10), randf_range(-10, 10))
			shake_tw.tween_property(cam, "offset", offset, 0.05)
		shake_tw.tween_property(cam, "offset", Vector2.ZERO, 0.1)

	# Show Game Over UI
	await get_tree().create_timer(4.0).timeout
	if not is_inside_tree() or game_state == "exited":
		return
	%BossOverlay/BossText.visible = false
	%GameOverLabel.visible = true
	%RestartButton.visible = true

func _on_restart_pressed():
	game_state = "exited"
	card_game_finished.emit(false, 0, WINS_NEEDED)

func _update_bet_buttons():
	var balance = GameGlobal.player_money
	for btn in bets_hbox.get_children():
		var amount = 0
		var txt = btn.text
		
		# Strict check order or exact match to avoid "10" matching "100"
		if "100" in txt: amount = 100
		elif "50" in txt: amount = 50
		elif "10" in txt: amount = 10
		elif "BANK" in txt: amount = balance
		
		if "BANK" in txt:
			btn.disabled = (balance <= 0)
		else:
			btn.disabled = (amount > balance)

func _on_bet_pressed(btn: Button):
	var amount = 0
	var txt = btn.text
	
	if "100" in txt: amount = 100
	elif "50" in txt: amount = 50
	elif "10" in txt: amount = 10
	elif "BANK" in txt: amount = GameGlobal.player_money
	
	if amount > 0 and GameGlobal.remove_money(amount, "Ставка в «21»"):
		current_bet = amount
		if chip_sound and chip_sound.stream: chip_sound.play()
		_start_first_round_of_match()



func _start_first_round_of_match():
	# Скрыть ставки
	var tween = create_tween()
	tween.tween_property(betting_overlay, "modulate:a", 0.0, 0.2)
	tween.tween_callback(func(): betting_overlay.visible = false)
	
	_update_money_ui()
	_start_next_round()

func _start_next_round():
	# Сброс стола
	player_hand.clear()
	dealer_hand.clear()
	_clear_hand_containers()
	_create_deck()
	_shuffle_deck()
	
	game_state = "playing"
	player_score = 0
	dealer_score = 0
	
	_set_danila_emotion(TEX_DANI_NEUTRAL)
	_set_worker_emotion(tex_worker_neutral)
	
	# Скрыть кнопку след раунда
	next_round_button.visible = false
	new_game_button.visible = false
	
	# Раздача
	await get_tree().create_timer(0.3).timeout
	deal_initial_cards()
	_update_ui()
	
	hit_button.visible = true
	hit_button.disabled = false
	stand_button.visible = true
	stand_button.disabled = false
	status_label.text = "Новый раунд! Побед нужно: %d" % WINS_NEEDED

func deal_initial_cards():
	deal_card_to_player()
	deal_card_to_player()
	deal_card_to_dealer()
	var dealer_card = deal_card_to_dealer()
	dealer_card.face_up = false
	_update_scores()

func deal_card_to_player() -> Card:
	if deck.is_empty(): _create_deck(); _shuffle_deck()
	var card = deck.pop_back()
	card.face_up = true
	player_hand.append(card)
	_display_card(card, player_hand_container)
	_play_card_sound()
	return card

func deal_card_to_dealer() -> Card:
	if deck.is_empty(): _create_deck(); _shuffle_deck()
	var card = deck.pop_back()
	dealer_hand.append(card)
	_display_card(card, dealer_hand_container)
	if card.face_up: _play_card_sound()
	return card

func _update_scores():
	player_score = _calculate_score(player_hand)
	dealer_score = _calculate_score(dealer_hand)
	
	if game_state == "playing":
		if player_score > 18:
			_set_danila_emotion(TEX_DANI_SORRY)
			_set_worker_emotion(tex_worker_smug)
		elif player_score == 21:
			_set_danila_emotion(TEX_DANI_HAPPY)
			_set_worker_emotion(tex_worker_angry)
		else:
			_set_danila_emotion(TEX_DANI_NEUTRAL)
			_set_worker_emotion(tex_worker_neutral)

func _calculate_score(hand: Array[Card]) -> int:
	var score = 0
	var aces = 0
	for card in hand:
		if not card.face_up: continue
		if card.rank == Card.Rank.ACE:
			aces += 1
			score += 11
		else:
			score += card.get_value()
	while score > 21 and aces > 0:
		score -= 10
		aces -= 1
	return score

func _set_danila_emotion(texture: Texture2D):
	if not danila_portrait or danila_portrait.texture == texture: return
	_animate_portrait_change(danila_portrait, texture)

func _set_worker_emotion(texture: Texture2D):
	if not worker_portrait or worker_portrait.texture == texture or not texture: return
	_animate_portrait_change(worker_portrait, texture)

func _animate_portrait_change(rect: TextureRect, texture: Texture2D):
	var tween = create_tween()
	tween.tween_property(rect, "scale", Vector2(1.05, 1.05), 0.1)
	tween.tween_callback(func(): rect.texture = texture)
	tween.tween_property(rect, "scale", Vector2(1.0, 1.0), 0.1)

func _display_card(card: Card, container: HBoxContainer):
	var card_control = Control.new()
	card_control.custom_minimum_size = Vector2(100, 140)
	
	var shadow = ColorRect.new()
	shadow.color = Color(0,0,0,0.5)
	shadow.size = Vector2(100, 140)
	shadow.position = Vector2(5, 5)
	card_control.add_child(shadow)
	
	var tex_rect = TextureRect.new()
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.custom_minimum_size = Vector2(100, 140)
	tex_rect.size = Vector2(100, 140)
	tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	
	var tex_path = card.get_texture_path()
	if ResourceLoader.exists(tex_path):
		tex_rect.texture = load(tex_path)
	else:
		var color = ColorRect.new()
		color.size = Vector2(100, 140)
		color.color = Color.WHITE if card.face_up else Color.NAVY_BLUE
		card_control.add_child(color)
	
	if tex_rect.texture:
		card_control.add_child(tex_rect)

	container.add_child(card_control)
	
	card_control.modulate.a = 0.0
	card_control.position.y -= 50
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(card_control, "modulate:a", 1.0, 0.3)
	tween.tween_property(card_control, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _clear_hand_containers():
	for c in player_hand_container.get_children(): c.queue_free()
	for c in dealer_hand_container.get_children(): c.queue_free()

func _update_ui():
	_update_money_ui()
	_update_match_score_ui()
	
	player_score_label.text = "Вы: %d" % player_score
	if player_score > 21:
		player_score_label.modulate = Color.RED
		player_score_label.text += " (ПЕРЕБОР)"
	elif player_score == 21:
		player_score_label.modulate = Color.GREEN
		player_score_label.text += " (MAX)"
	else:
		player_score_label.modulate = Color.WHITE
	
	if game_state == "betting":
		dealer_score_label.text = ""
	elif game_state != "playing":
		dealer_score_label.text = "Рабочий: %d" % dealer_score
		if dealer_score > 21: dealer_score_label.text += " (ПЕРЕБОР)"
	else:
		dealer_score_label.text = "Рабочий: ?"

func _update_money_ui():
	balance_label.text = "Баланс: %s" % GameGlobal.format_money(GameGlobal.player_money)
	current_bet_label.text = "Ставка: %s" % GameGlobal.format_money(current_bet)

func _update_match_score_ui():
	match_score_label.text = "СЧЕТ МАТЧА: %d - %d" % [player_match_wins, dealer_match_wins]

func _on_hit_pressed():
	if game_state != "playing": return
	hit_button.disabled = true
	
	var card = deal_card_to_player()
	_update_scores()
	_update_ui()
	
	await get_tree().create_timer(0.3).timeout
	if not is_inside_tree() or game_state != "playing":
		return
	
	if player_score > 21:
		if card_slide_sound and card_slide_sound.stream: card_slide_sound.play()
		_process_round_result("player_bust")
	else:
		hit_button.disabled = false

func _on_stand_pressed():
	if game_state != "playing": return
	
	hit_button.disabled = true
	stand_button.disabled = true
	
	# Открыть карты
	for c in dealer_hand: c.face_up = true
	_redraw_field()
	_update_scores()
	_update_ui()
	
	while dealer_score <= 21:
		var must_hit = false
		if dealer_score < 17: must_hit = true
		if dealer_score < player_score and dealer_score < 21: must_hit = true
			
		if not must_hit: break
			
		_set_worker_emotion(tex_worker_smug)
		await get_tree().create_timer(1.0).timeout
		if not is_inside_tree() or game_state != "playing":
			return
		var card = deal_card_to_dealer()
		card.face_up = true
		_update_scores()
		_redraw_field()
		_play_card_sound()
		_update_ui()
	
	# Определение результата раунда
	if dealer_score > 21:
		_process_round_result("dealer_bust")
	elif player_score > dealer_score:
		_process_round_result("player_won")
	elif dealer_score > player_score:
		_process_round_result("dealer_won")
	else:
		_process_round_result("tie")

func _process_round_result(result_code: String):
	game_state = "round_ended"
	_update_ui() # Force update to reveal dealer score
	var round_winner = "none"
	
	match result_code:
		"player_bust":
			round_winner = "dealer"
			status_label.text = "ПЕРЕБОР! Раунд за Рабочим."
		"dealer_bust":
			round_winner = "player"
			status_label.text = "РАБОЧИЙ ПЕРЕБРАЛ! Раунд за Вами."
		"player_won":
			round_winner = "player"
			status_label.text = "У вас больше! Раунд за Вами."
		"dealer_won":
			round_winner = "dealer"
			status_label.text = "У Рабочего больше. Раунд за ним."
		"tie":
			status_label.text = "Ничья в раунде."
	
	if round_winner == "player":
		player_match_wins += 1
		if chip_sound and chip_sound.stream: chip_sound.play()
		_set_danila_emotion(TEX_DANI_HAPPY)
		_set_worker_emotion(tex_worker_angry)
	elif round_winner == "dealer":
		dealer_match_wins += 1
		if card_slide_sound and card_slide_sound.stream: card_slide_sound.play()
		_set_danila_emotion(TEX_DANI_SORRY)
		_set_worker_emotion(tex_worker_happy)
	else:
		_set_danila_emotion(TEX_DANI_NEUTRAL)
		_set_worker_emotion(tex_worker_neutral)
		
	_update_match_score_ui()
	
	# Проверка победы в матче ДО показа кнопки следующего раунда
	if player_match_wins >= WINS_NEEDED:
		hit_button.visible = false
		stand_button.visible = false
		next_round_button.visible = false
		await get_tree().create_timer(1.0).timeout
		if is_inside_tree() and game_state != "exited":
			_finish_match(true)
	elif dealer_match_wins >= WINS_NEEDED:
		hit_button.visible = false
		stand_button.visible = false
		next_round_button.visible = false
		await get_tree().create_timer(1.0).timeout
		if is_inside_tree() and game_state != "exited":
			_finish_match(false)
	else:
		_end_round_ui_state()

func _finish_match(player_won_match: bool):
	game_state = "match_ended"
	hit_button.visible = false
	stand_button.visible = false
	next_round_button.visible = false
	new_game_button.visible = true
	
	if player_won_match:
		if chip_sound and chip_sound.stream: chip_sound.play()
		status_label.text = "ПОБЕДА В МАТЧЕ! ВЫ ЗАБИРАЕТЕ КУШ!"
		GameGlobal.add_money(current_bet * 2, "Выигрыш в «21»")
		_set_danila_emotion(TEX_DANI_HAPPY)
		_set_worker_emotion(tex_worker_angry)
	else:
		if card_slide_sound and card_slide_sound.stream: card_slide_sound.play()
		status_label.text = "ПОРАЖЕНИЕ В МАТЧЕ. ДЕНЬГИ УШЛИ."
		_set_danila_emotion(TEX_DANI_SAD)
		_set_worker_emotion(tex_worker_smug)
	
	_update_money_ui()

func _end_round_ui_state():
	hit_button.visible = false
	stand_button.visible = false
	if game_state == "round_ended":
		next_round_button.visible = true

func _redraw_field():
	_clear_hand_containers()
	for c in player_hand: _display_card(c, player_hand_container)
	for c in dealer_hand: _display_card(c, dealer_hand_container)

func _on_new_game_pressed():
	start_betting_phase()

func _on_skip_pressed():
	# Вызывается из IntroOverlay ExitButton — выход без подтверждения
	card_game_finished.emit(false, 0, 0)

func _shuffle_deck():
	deck.shuffle()

func _create_deck():
	deck.clear()
	for suit in Card.Suit.values():
		for rank in Card.Rank.values():
			deck.append(Card.new(suit, rank, true))

func _play_card_sound():
	if card_sound and card_sound.stream: card_sound.play()

func _shake_screen():
	# Screen shake implementation
	pass

func _connect_button_animations(btn: TextureButton):
	if not btn: return
	
	# Ensure pivot is center for scaling
	btn.pivot_offset = btn.custom_minimum_size / 2
	
	btn.mouse_entered.connect(_animate_scale.bind(btn, Vector2(1.1, 1.1)))
	btn.mouse_exited.connect(_animate_scale.bind(btn, Vector2(1.0, 1.0)))
	btn.button_down.connect(_animate_scale.bind(btn, Vector2(0.95, 0.95)))
	btn.button_up.connect(func(): 
		if btn.is_hovered():
			_animate_scale(btn, Vector2(1.1, 1.1))
		else:
			_animate_scale(btn, Vector2(1.0, 1.0))
	)

func _animate_scale(btn: Control, target_scale: Vector2):
	var tween = create_tween()
	tween.tween_property(btn, "scale", target_scale, 0.1).set_trans(Tween.TRANS_SINE)
