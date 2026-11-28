extends Control

## Menu
## 首頁選單：支援「一個人玩」（含簡單/中等/困難難度）與「多人模式」（管理者開啟大廳/玩家加入大廳）
## 具備街機動態視覺、柔和光影陰影、清楚字體層次與即時按鈕回饋

@onready var btn_mode_single: Button = $CardFrame/VBox/TopModeSelect/BtnSingle
@onready var btn_mode_multi: Button = $CardFrame/VBox/TopModeSelect/BtnMulti

@onready var single_container: VBoxContainer = $CardFrame/VBox/SingleContainer
@onready var multi_container: VBoxContainer = $CardFrame/VBox/MultiContainer

# 單人難度
@onready var btn_diff_easy: Button = $CardFrame/VBox/SingleContainer/DifficultySelect/BtnEasy
@onready var btn_diff_medium: Button = $CardFrame/VBox/SingleContainer/DifficultySelect/BtnMedium
@onready var btn_diff_hard: Button = $CardFrame/VBox/SingleContainer/DifficultySelect/BtnHard

# 課次與題型
@onready var btn_lesson2: Button = $CardFrame/VBox/SingleContainer/LessonSelect/BtnLesson2
@onready var btn_lesson3: Button = $CardFrame/VBox/SingleContainer/LessonSelect/BtnLesson3
@onready var btn_type_listen: Button = $CardFrame/VBox/SingleContainer/TypeSelect/BtnListen
@onready var btn_type_cloze: Button = $CardFrame/VBox/SingleContainer/TypeSelect/BtnCloze
@onready var btn_type_all: Button = $CardFrame/VBox/SingleContainer/TypeSelect/BtnAll
@onready var btn_start_single: Button = $CardFrame/VBox/SingleContainer/StartButton

# 多人入口
@onready var btn_admin_lobby: Button = $CardFrame/VBox/MultiContainer/BtnAdminLobby
@onready var btn_player_join: Button = $CardFrame/VBox/MultiContainer/BtnPlayerJoin

# 密碼彈窗
@onready var password_modal: Control = $PasswordModal
@onready var password_input: LineEdit = $PasswordModal/Card/PasswordInput
@onready var password_error: Label = $PasswordModal/Card/ErrorLabel
@onready var btn_pwd_confirm: Button = $PasswordModal/Card/HBox/BtnConfirm
@onready var btn_pwd_cancel: Button = $PasswordModal/Card/HBox/BtnCancel

var current_main_tab: String = "single" # "single", "multi"
var selected_difficulty: String = "medium"
var selected_lesson: String = "lesson_2"
var selected_type: String = "listen_and_select"

func _ready() -> void:
	btn_mode_single.pressed.connect(_on_tab_changed.bind("single"))
	btn_mode_multi.pressed.connect(_on_tab_changed.bind("multi"))
	
	btn_diff_easy.pressed.connect(_on_diff_selected.bind("easy"))
	btn_diff_medium.pressed.connect(_on_diff_selected.bind("medium"))
	btn_diff_hard.pressed.connect(_on_diff_selected.bind("hard"))
	
	btn_lesson2.pressed.connect(_on_lesson_selected.bind("lesson_2"))
	btn_lesson3.pressed.connect(_on_lesson_selected.bind("lesson_3"))
	
	btn_type_listen.pressed.connect(_on_type_selected.bind("listen_and_select"))
	btn_type_cloze.pressed.connect(_on_type_selected.bind("speed_cloze"))
	btn_type_all.pressed.connect(_on_type_selected.bind("all"))
	
	btn_start_single.pressed.connect(_on_start_single_pressed)
	
	btn_admin_lobby.pressed.connect(_on_admin_lobby_pressed)
	btn_player_join.pressed.connect(_on_player_join_pressed)
	
	btn_pwd_confirm.pressed.connect(_on_password_confirm_pressed)
	btn_pwd_cancel.pressed.connect(_on_password_cancel_pressed)
	password_input.text_submitted.connect(func(_t): _on_password_confirm_pressed())
	
	password_modal.visible = false
	_setup_start_button()
	_update_ui()

func _on_tab_changed(tab: String) -> void:
	AudioManager.play_click()
	current_main_tab = tab
	_update_ui()

func _on_diff_selected(diff: String) -> void:
	AudioManager.play_click()
	selected_difficulty = diff
	_update_ui()

func _on_lesson_selected(lesson: String) -> void:
	AudioManager.play_click()
	selected_lesson = lesson
	_update_ui()

func _on_type_selected(qtype: String) -> void:
	AudioManager.play_click()
	selected_type = qtype
	_update_ui()

func _setup_start_button() -> void:
	var style_normal = StyleBoxFlat.new()
	style_normal.bg_color = Color(0.95, 0.55, 0.16, 0.95)
	style_normal.border_width_left = 2
	style_normal.border_width_top = 2
	style_normal.border_width_right = 2
	style_normal.border_width_bottom = 2
	style_normal.border_color = Color(1.0, 0.92, 0.65, 1.0)
	style_normal.set_corner_radius_all(12)
	style_normal.shadow_color = Color(0.95, 0.55, 0.16, 0.4)
	style_normal.shadow_size = 10
	style_normal.content_margin_top = 10
	style_normal.content_margin_bottom = 10
	btn_start_single.add_theme_stylebox_override("normal", style_normal)
	
	var style_hover = style_normal.duplicate()
	style_hover.bg_color = Color(1.0, 0.65, 0.22, 1.0)
	style_hover.shadow_size = 14
	style_hover.shadow_color = Color(1.0, 0.7, 0.2, 0.55)
	btn_start_single.add_theme_stylebox_override("hover", style_hover)
	
	var style_pressed = style_normal.duplicate()
	style_pressed.bg_color = Color(0.82, 0.44, 0.1, 1.0)
	btn_start_single.add_theme_stylebox_override("pressed", style_pressed)
	
	btn_start_single.add_theme_color_override("font_color", Color(1, 1, 1, 1))

func _update_ui() -> void:
	var is_single = (current_main_tab == "single")
	single_container.visible = is_single
	multi_container.visible = not is_single
	
	_highlight_button(btn_mode_single, is_single, Color(0.2, 0.58, 0.88))
	_highlight_button(btn_mode_multi, not is_single, Color(0.85, 0.45, 0.2))
	
	if is_single:
		_highlight_button(btn_diff_easy, selected_difficulty == "easy", Color(0.26, 0.72, 0.42))
		_highlight_button(btn_diff_medium, selected_difficulty == "medium", Color(0.95, 0.62, 0.18))
		_highlight_button(btn_diff_hard, selected_difficulty == "hard", Color(0.88, 0.26, 0.26))
		
		_highlight_button(btn_lesson2, selected_lesson == "lesson_2", Color(0.88, 0.35, 0.25))
		_highlight_button(btn_lesson3, selected_lesson == "lesson_3", Color(0.92, 0.72, 0.18))
		
		_highlight_button(btn_type_listen, selected_type == "listen_and_select", Color(0.22, 0.58, 0.85))
		_highlight_button(btn_type_cloze, selected_type == "speed_cloze", Color(0.28, 0.7, 0.42))
		_highlight_button(btn_type_all, selected_type == "all", Color(0.72, 0.36, 0.82))

func _highlight_button(btn: Button, is_selected: bool, active_color: Color) -> void:
	var style_normal = StyleBoxFlat.new()
	style_normal.set_corner_radius_all(10)
	style_normal.content_margin_left = 16
	style_normal.content_margin_right = 16
	style_normal.content_margin_top = 8
	style_normal.content_margin_bottom = 8
	
	if is_selected:
		style_normal.bg_color = active_color
		style_normal.border_width_left = 2
		style_normal.border_width_top = 2
		style_normal.border_width_right = 2
		style_normal.border_width_bottom = 2
		style_normal.border_color = Color(1, 1, 1, 0.95)
		style_normal.shadow_color = Color(active_color.r, active_color.g, active_color.b, 0.45)
		style_normal.shadow_size = 8
		btn.scale = Vector2(1.02, 1.02)
		btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	else:
		style_normal.bg_color = Color(0.14, 0.18, 0.26, 0.88)
		style_normal.border_width_left = 1
		style_normal.border_width_top = 1
		style_normal.border_width_right = 1
		style_normal.border_width_bottom = 1
		style_normal.border_color = Color(0.35, 0.45, 0.6, 0.4)
		style_normal.shadow_color = Color(0, 0, 0, 0.25)
		style_normal.shadow_size = 3
		btn.scale = Vector2.ONE
		btn.add_theme_color_override("font_color", Color(0.85, 0.9, 0.95, 0.9))
		
	var style_hover = style_normal.duplicate()
	if is_selected:
		style_hover.bg_color = active_color.lightened(0.12)
		style_hover.shadow_size = 10
	else:
		style_hover.bg_color = Color(0.22, 0.28, 0.4, 0.95)
		style_hover.border_color = Color(0.95, 0.82, 0.35, 0.85)
		style_hover.shadow_size = 5
		
	var style_pressed = style_normal.duplicate()
	style_pressed.bg_color = style_normal.bg_color.darkened(0.15)
	
	btn.add_theme_stylebox_override("normal", style_normal)
	btn.add_theme_stylebox_override("hover", style_hover)
	btn.add_theme_stylebox_override("pressed", style_pressed)

func _on_start_single_pressed() -> void:
	AudioManager.play_correct()
	GameManager.game_type = "single"
	GameManager.difficulty = selected_difficulty
	GameManager.selected_lesson_id = selected_lesson
	GameManager.selected_mode = selected_type
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_admin_lobby_pressed() -> void:
	AudioManager.play_click()
	password_input.text = ""
	password_error.text = ""
	password_modal.visible = true
	password_input.grab_focus()

func _on_password_confirm_pressed() -> void:
	var pwd = password_input.text
	if AdminManager.verify_password(pwd):
		AudioManager.play_correct()
		password_modal.visible = false
		get_tree().change_scene_to_file("res://scenes/multiplayer/admin_lobby.tscn")
	else:
		AudioManager.play_gentle_try_again()
		password_error.text = "密碼錯誤，請重新輸入 (預設: 12345678)"
		password_input.text = ""
		password_input.grab_focus()

func _on_password_cancel_pressed() -> void:
	AudioManager.play_click()
	password_modal.visible = false

func _on_player_join_pressed() -> void:
	AudioManager.play_click()
	get_tree().change_scene_to_file("res://scenes/multiplayer/client_lobby.tscn")
