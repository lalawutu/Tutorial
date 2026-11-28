extends Control

## Settlement
## 遊戲結算畫面：顯示總分、最高連擊、本場名次排行榜、星星彈出動畫與純中文生態鼓勵稱號

@onready var score_label: Label = $Panel/VBox/ScoreLabel
@onready var combo_label: Label = $Panel/VBox/StatsBox/MaxComboLabel
@onready var accuracy_label: Label = $Panel/VBox/StatsBox/AccuracyLabel
@onready var title_chinese_label: Label = $Panel/VBox/BadgeBox/TitleChinese

@onready var rankings_list: VBoxContainer = $Panel/VBox/RankingsBox/VBox/List

@onready var stars_container: HBoxContainer = $Panel/VBox/StarsContainer
@onready var star1: Label = $Panel/VBox/StarsContainer/Star1
@onready var star2: Label = $Panel/VBox/StarsContainer/Star2
@onready var star3: Label = $Panel/VBox/StarsContainer/Star3

@onready var btn_again: Button = $Panel/VBox/Buttons/BtnAgain
@onready var btn_menu: Button = $Panel/VBox/Buttons/BtnMenu

func _ready() -> void:
	btn_again.pressed.connect(_on_again_pressed)
	btn_menu.pressed.connect(_on_menu_pressed)
	
	_style_button(btn_again, Color(0.22, 0.62, 0.38), Color(0.6, 0.95, 0.7))
	_style_button(btn_menu, Color(0.25, 0.45, 0.75), Color(0.65, 0.85, 1.0))
	
	_display_summary()

func _style_button(btn: Button, bg_col: Color, border_col: Color) -> void:
	var style_normal = StyleBoxFlat.new()
	style_normal.bg_color = bg_col
	style_normal.border_width_left = 2
	style_normal.border_width_top = 2
	style_normal.border_width_right = 2
	style_normal.border_width_bottom = 2
	style_normal.border_color = border_col
	style_normal.set_corner_radius_all(10)
	style_normal.shadow_color = Color(bg_col.r, bg_col.g, bg_col.b, 0.4)
	style_normal.shadow_size = 6
	btn.add_theme_stylebox_override("normal", style_normal)
	
	var style_hover = style_normal.duplicate()
	style_hover.bg_color = bg_col.lightened(0.12)
	style_hover.shadow_size = 8
	btn.add_theme_stylebox_override("hover", style_hover)
	
	var style_pressed = style_normal.duplicate()
	style_pressed.bg_color = bg_col.darkened(0.15)
	btn.add_theme_stylebox_override("pressed", style_pressed)

func _display_summary() -> void:
	var s = GameManager.last_summary
	if s.is_empty():
		s = {
			"score": 1500,
			"max_combo": 8,
			"accuracy": 0.9,
			"stars": 3,
			"title_chinese": "如台灣黑熊般勇猛／百合花之最高榮耀",
			"rankings": [
				{"name": "你 (玩家)", "score": 1500, "is_player": true},
				{"name": "Kapi", "score": 1280, "is_player": false},
				{"name": "Kuliu", "score": 960, "is_player": false}
			]
		}
		
	score_label.text = "%d 分" % s.get("score", 0)
	combo_label.text = "🔥 最高連擊: %d" % s.get("max_combo", 0)
	accuracy_label.text = "🎯 達成率: %d%%" % int(s.get("accuracy", 1.0) * 100.0)
	
	title_chinese_label.text = s.get("title_chinese", "")
	
	# 顯示本場名次排行榜 (1~3 名)
	for c in rankings_list.get_children():
		c.queue_free()
		
	var ranks = s.get("rankings", [])
	var medals = ["🥇", "🥈", "🥉"]
	for i in range(mini(ranks.size(), 3)):
		var r = ranks[i]
		var hbox = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		
		var medal_lbl = Label.new()
		medal_lbl.text = medals[i] if i < medals.size() else "🎖️"
		medal_lbl.add_theme_font_size_override("font_size", 16)
		hbox.add_child(medal_lbl)
		
		var name_lbl = Label.new()
		name_lbl.text = r.get("name", "選手")
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 15)
		if r.get("is_player", false):
			name_lbl.add_theme_color_override("font_color", Color(1, 0.88, 0.35))
		else:
			name_lbl.add_theme_color_override("font_color", Color(0.85, 0.9, 0.95))
		hbox.add_child(name_lbl)
		
		var s_lbl = Label.new()
		s_lbl.text = "%d 分" % r.get("score", 0)
		s_lbl.add_theme_font_size_override("font_size", 15)
		s_lbl.add_theme_color_override("font_color", Color(0.4, 0.9, 0.5))
		hbox.add_child(s_lbl)
		
		rankings_list.add_child(hbox)
	
	# 重置星星狀態
	var star_nodes = [star1, star2, star3]
	var star_count = s.get("stars", 1)
	
	for i in range(star_nodes.size()):
		var st = star_nodes[i]
		st.modulate.a = 0.0
		st.scale = Vector2.ZERO
		st.pivot_offset = Vector2(24, 24)
		
	# 依序彈出星星動畫
	for i in range(star_count):
		var st = star_nodes[i]
		var delay = 0.4 + float(i) * 0.35
		get_tree().create_timer(delay).timeout.connect(func():
			st.modulate.a = 1.0
			AudioManager.play_correct(i + 2)
			var tween = create_tween()
			tween.tween_property(st, "scale", Vector2(1.4, 1.4), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tween.tween_property(st, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		)

func _on_again_pressed() -> void:
	AudioManager.play_click()
	GameManager.start_game(GameManager.current_lesson_id, GameManager.current_mode)
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_menu_pressed() -> void:
	AudioManager.play_click()
	NetworkManager.close_connection()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
