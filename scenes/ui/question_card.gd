extends Control

## QuestionCard
## 負責題目呈現、選項洗牌、鍵盤熱鍵 1~4、非懲罰溫和晃動與重播音檔

@onready var card_panel: Panel = $CardPanel
@onready var type_badge: Label = $CardPanel/VBox/Header/TypeBadge
@onready var replay_btn: Button = $CardPanel/VBox/Header/ReplayButton
@onready var prompt_label: Label = $CardPanel/VBox/PromptLabel
@onready var hint_label: Label = $CardPanel/VBox/HintLabel
@onready var options_container: GridContainer = $CardPanel/VBox/OptionsGrid

var current_question: Dictionary = {}
var option_buttons: Array = []
var last_clicked_button: Button = null
var is_locked: bool = false

func _ready() -> void:
	GameManager.question_started.connect(_on_question_started)
	GameManager.question_answered_correct.connect(_on_question_answered_correct)
	GameManager.question_first_try_failed.connect(_on_first_try_failed)
	GameManager.question_second_try_failed.connect(_on_second_try_failed)
	
	replay_btn.pressed.connect(_on_replay_pressed)
	
	# 重播按鈕精緻樣式
	var replay_style = StyleBoxFlat.new()
	replay_style.bg_color = Color(0.18, 0.24, 0.35, 0.9)
	replay_style.set_corner_radius_all(8)
	replay_style.content_margin_left = 12
	replay_style.content_margin_right = 12
	replay_style.content_margin_top = 4
	replay_style.content_margin_bottom = 4
	replay_style.border_width_left = 1
	replay_style.border_width_top = 1
	replay_style.border_width_right = 1
	replay_style.border_width_bottom = 1
	replay_style.border_color = Color(0.5, 0.65, 0.85, 0.5)
	replay_btn.add_theme_stylebox_override("normal", replay_style)
	
	var replay_hover = replay_style.duplicate()
	replay_hover.bg_color = Color(0.25, 0.34, 0.48, 0.98)
	replay_hover.border_color = Color(1.0, 0.85, 0.35, 0.8)
	replay_btn.add_theme_stylebox_override("hover", replay_hover)
	
	# 初始化清空預設文字
	prompt_label.text = ""
	hint_label.text = ""
	
	# 若 GameManager 已載入題目，立即顯示（防止延遲載入漏接信號）
	if GameManager.is_game_active and not GameManager.current_question.is_empty():
		_on_question_started(GameManager.current_question, GameManager.current_question_idx + 1, GameManager.active_questions.size())

func _unhandled_input(event: InputEvent) -> void:
	if is_locked or not GameManager.is_question_waiting_input:
		return
		
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key = event.keycode
		var selected_idx = -1
		
		if key == KEY_1 or key == KEY_KP_1:
			selected_idx = 0
		elif key == KEY_2 or key == KEY_KP_2:
			selected_idx = 1
		elif key == KEY_3 or key == KEY_KP_3:
			selected_idx = 2
		elif key == KEY_4 or key == KEY_KP_4:
			selected_idx = 3
		elif key == KEY_SPACE:
			_on_replay_pressed()
			return
			
		if selected_idx >= 0 and selected_idx < option_buttons.size():
			var btn = option_buttons[selected_idx]
			if btn.visible:
				_on_option_button_pressed(btn)

func _on_question_started(q_data: Dictionary, _idx: int, _total: int) -> void:
	current_question = q_data
	is_locked = false
	last_clicked_button = null
	
	var is_cloze = (q_data.get("type", "") == "speed_cloze")
	if is_cloze:
		type_badge.text = "【極速填空】"
		prompt_label.text = q_data.get("cloze_sentence", "")
		hint_label.text = q_data.get("chinese", "")
	else:
		type_badge.text = "【聽音快選】"
		prompt_label.text = q_data.get("paiwan", "")
		hint_label.text = "聽語音選出相應的中文語意"
		
	_setup_options(q_data.get("options", []))
	
	# 卡片進場淡入彈跳
	card_panel.pivot_offset = card_panel.size * 0.5
	card_panel.scale = Vector2(0.95, 0.95)
	card_panel.modulate.a = 0.0
	var tween = create_tween().set_parallel(true)
	tween.tween_property(card_panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(card_panel, "modulate:a", 1.0, 0.2)

func _setup_options(raw_options: Array) -> void:
	# 清空現有按鈕
	for child in options_container.get_children():
		child.queue_free()
	option_buttons.clear()
	
	# 洗牌選項
	var shuffled = raw_options.duplicate()
	shuffled.shuffle()
	
	for i in range(shuffled.size()):
		var opt_text = shuffled[i]
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(460, 46)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = "[%d] %s" % [i + 1, opt_text]
		btn.set_meta("option_text", opt_text)
		
		# 按鈕精緻樣式（具備層次、邊框與微陰影）
		var style_normal = StyleBoxFlat.new()
		style_normal.bg_color = Color(0.15, 0.2, 0.3, 0.95)
		style_normal.set_corner_radius_all(10)
		style_normal.content_margin_left = 18
		style_normal.content_margin_right = 18
		style_normal.border_width_left = 2
		style_normal.border_width_top = 2
		style_normal.border_width_right = 2
		style_normal.border_width_bottom = 2
		style_normal.border_color = Color(0.4, 0.55, 0.78, 0.6)
		style_normal.shadow_color = Color(0, 0, 0, 0.35)
		style_normal.shadow_size = 4
		btn.add_theme_stylebox_override("normal", style_normal)
		
		var style_hover = style_normal.duplicate()
		style_hover.bg_color = Color(0.24, 0.34, 0.5, 0.98)
		style_hover.border_color = Color(1.0, 0.86, 0.35, 0.95)
		style_hover.shadow_color = Color(1.0, 0.86, 0.35, 0.25)
		style_hover.shadow_size = 6
		btn.add_theme_stylebox_override("hover", style_hover)
		
		var style_pressed = style_normal.duplicate()
		style_pressed.bg_color = Color(0.12, 0.16, 0.24, 1.0)
		btn.add_theme_stylebox_override("pressed", style_pressed)
		
		btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		
		btn.pressed.connect(_on_option_button_pressed.bind(btn))
		options_container.add_child(btn)
		option_buttons.append(btn)

func _on_option_button_pressed(btn: Button) -> void:
	if is_locked or not GameManager.is_question_waiting_input:
		return
		
	AudioManager.play_click()
	last_clicked_button = btn
	var chosen_text = btn.get_meta("option_text", "")
	GameManager.submit_answer(chosen_text)

func _on_replay_pressed() -> void:
	AudioManager.play_click()
	# 喇叭按鈕縮放回饋
	var tween = create_tween()
	tween.tween_property(replay_btn, "scale", Vector2(1.25, 1.25), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(replay_btn, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_SINE)
	GameManager.replay_audio()

func _on_question_answered_correct(_earned: int, _combo: int, _first_try: bool) -> void:
	is_locked = true
	if last_clicked_button:
		# 答對按鈕變綠並彈跳放大
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.18, 0.68, 0.35, 0.98)
		style.set_corner_radius_all(10)
		style.border_width_left = 3
		style.border_width_top = 3
		style.border_width_right = 3
		style.border_width_bottom = 3
		style.border_color = Color(0.75, 1.0, 0.55, 1.0)
		style.shadow_color = Color(0.18, 0.68, 0.35, 0.5)
		style.shadow_size = 10
		last_clicked_button.add_theme_stylebox_override("normal", style)
		
		last_clicked_button.pivot_offset = last_clicked_button.size * 0.5
		var tween = create_tween()
		tween.tween_property(last_clicked_button, "scale", Vector2(1.06, 1.06), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(last_clicked_button, "scale", Vector2.ONE, 0.18)

func _on_first_try_failed() -> void:
	if last_clicked_button:
		# 第一次答錯：非懲罰溫和晃動（絕無紅色大 X）
		var orig_x = last_clicked_button.position.x
		var tween = create_tween()
		tween.tween_property(last_clicked_button, "position:x", orig_x - 10.0, 0.05)
		tween.tween_property(last_clicked_button, "position:x", orig_x + 10.0, 0.05)
		tween.tween_property(last_clicked_button, "position:x", orig_x - 6.0, 0.05)
		tween.tween_property(last_clicked_button, "position:x", orig_x + 6.0, 0.05)
		tween.tween_property(last_clicked_button, "position:x", orig_x, 0.05)
		
		# 柔和暖色提示該選項不正確，並反灰避免重複點選
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.32, 0.24, 0.22, 0.85)
		style.set_corner_radius_all(10)
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		style.border_color = Color(0.7, 0.5, 0.35, 0.6)
		last_clicked_button.add_theme_stylebox_override("normal", style)
		last_clicked_button.disabled = true

func _on_second_try_failed(correct_answer: String) -> void:
	is_locked = true
	# 第二次答錯：溫柔亮出正解按鈕讓玩家學習
	for btn in option_buttons:
		if btn.get_meta("option_text", "") == correct_answer:
			var style = StyleBoxFlat.new()
			style.bg_color = Color(0.2, 0.52, 0.8, 0.98)
			style.set_corner_radius_all(10)
			style.border_width_left = 3
			style.border_width_top = 3
			style.border_width_right = 3
			style.border_width_bottom = 3
			style.border_color = Color(0.65, 0.92, 1.0, 1.0)
			style.shadow_color = Color(0.2, 0.52, 0.8, 0.5)
			style.shadow_size = 8
			btn.add_theme_stylebox_override("normal", style)
			
			btn.pivot_offset = btn.size * 0.5
			var tween = create_tween()
			tween.tween_property(btn, "scale", Vector2(1.05, 1.05), 0.15)
			tween.tween_property(btn, "scale", Vector2.ONE, 0.15)
			break
