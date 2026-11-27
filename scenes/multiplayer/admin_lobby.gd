extends Control

## AdminLobby
## 多人競賽管理者大廳：開房、動態生成 QR Code、選課次題型、跨平台連線名單同步、修改管理者密碼與啟動競賽

@onready var status_label: Label = $VBox/MainHBox/LeftPanel/VBox/StatusLabel
@onready var btn_host: Button = $VBox/MainHBox/LeftPanel/VBox/BtnHost
@onready var lesson_options: OptionButton = $VBox/MainHBox/LeftPanel/VBox/LessonOptions
@onready var type_options: OptionButton = $VBox/MainHBox/LeftPanel/VBox/TypeOptions
@onready var btn_start_match: Button = $VBox/MainHBox/LeftPanel/VBox/BtnStartMatch

@onready var qr_container: CenterContainer = $VBox/MainHBox/MidPanel/VBox/QRContainer
@onready var web_url_label: Label = $VBox/MainHBox/MidPanel/VBox/WebUrlLabel
@onready var room_code_label: Label = $VBox/MainHBox/MidPanel/VBox/RoomCodeLabel

@onready var player_list_box: VBoxContainer = $VBox/MainHBox/RightPanel/VBox/Scroll/PlayerListBox
@onready var player_count_label: Label = $VBox/MainHBox/RightPanel/VBox/CountLabel

@onready var btn_change_pwd: Button = $VBox/TopBar/BtnChangePwd
@onready var btn_back: Button = $VBox/TopBar/BtnBack

# 改密碼彈窗
@onready var pwd_modal: Control = $ChangePwdModal
@onready var input_old_pwd: LineEdit = $ChangePwdModal/Card/OldPwdInput
@onready var input_new_pwd: LineEdit = $ChangePwdModal/Card/NewPwdInput
@onready var input_confirm_pwd: LineEdit = $ChangePwdModal/Card/ConfirmPwdInput
@onready var pwd_msg_label: Label = $ChangePwdModal/Card/MsgLabel
@onready var btn_save_pwd: Button = $ChangePwdModal/Card/HBox/BtnSave
@onready var btn_cancel_pwd: Button = $ChangePwdModal/Card/HBox/BtnCancel

var is_room_active: bool = false

func _ready() -> void:
	btn_host.pressed.connect(_on_host_pressed)
	btn_start_match.pressed.connect(_on_start_match_pressed)
	btn_back.pressed.connect(_on_back_pressed)
	
	btn_change_pwd.pressed.connect(_on_change_pwd_open)
	btn_save_pwd.pressed.connect(_on_save_pwd_pressed)
	btn_cancel_pwd.pressed.connect(func(): pwd_modal.visible = false)
	
	NetworkManager.player_list_updated.connect(_on_player_list_updated)
	NetworkManager.room_created.connect(_on_room_created)
	NetworkManager.match_started_signal.connect(_on_match_started)
	
	pwd_modal.visible = false
	btn_start_match.disabled = true
	_setup_dropdowns()

func _setup_dropdowns() -> void:
	lesson_options.clear()
	lesson_options.add_item("🏁 第 2 課〈賽跑〉", 0)
	lesson_options.add_item("🌾 第 3 課〈豐收〉", 1)
	lesson_options.set_item_metadata(0, "lesson_2")
	lesson_options.set_item_metadata(1, "lesson_3")
	
	type_options.clear()
	type_options.add_item("🎧 聽音快選", 0)
	type_options.add_item("⚡ 極速填空", 1)
	type_options.add_item("🔥 混合全挑戰", 2)
	type_options.set_item_metadata(0, "listen_and_select")
	type_options.set_item_metadata(1, "speed_cloze")
	type_options.set_item_metadata(2, "all")

func _on_host_pressed() -> void:
	AudioManager.play_click()
	if not is_room_active:
		var err = NetworkManager.host_room()
		if err == OK:
			is_room_active = true
			btn_host.text = "關閉房間"
			btn_start_match.disabled = false
	else:
		NetworkManager.close_connection()
		is_room_active = false
		btn_host.text = "開啟房間 (Host)"
		status_label.text = "狀態: 尚未開房"
		web_url_label.text = "網址: http://等待開房..."
		room_code_label.text = "房號: 8910"
		btn_start_match.disabled = true
		_clear_qr_code()
		_on_player_list_updated({})

func _on_room_created(ip: String, port: int, web_port: int) -> void:
	status_label.text = "🟢 房間已啟動\nIP: %s | Port: %d" % [ip, port]
	var web_url = "http://%s:%d" % [ip, web_port]
	web_url_label.text = "網址: " + web_url
	room_code_label.text = "房號: %d (支援自動搜尋)" % port
	_show_qr_code(web_url)

func _show_qr_code(url: String) -> void:
	for c in qr_container.get_children():
		c.queue_free()
		
	var qr_script = load("res://addons/qr_code/qr_code_rect.gd")
	if qr_script:
		var qr_node = qr_script.new()
		qr_node.custom_minimum_size = Vector2(175, 175)
		qr_node.size = Vector2(175, 175)
		qr_node.mode = qr_node.QRCode.Mode.BYTE
		qr_node.data = url.to_utf8_buffer()
		qr_container.add_child(qr_node)
	else:
		var lbl = Label.new()
		lbl.text = url
		qr_container.add_child(lbl)

func _clear_qr_code() -> void:
	for c in qr_container.get_children():
		c.queue_free()
	var placeholder = Label.new()
	placeholder.text = "開房後自動生成 QR Code"
	placeholder.add_theme_font_size_override("font_size", 14)
	placeholder.add_theme_color_override("font_color", Color(0.6, 0.7, 0.8, 0.7))
	qr_container.add_child(placeholder)

func _on_player_list_updated(players: Dictionary) -> void:
	player_count_label.text = "已連線玩家 (共 %d 人)" % players.size()
	for c in player_list_box.get_children():
		c.queue_free()
		
	for pid in players:
		var p_info = players[pid]
		var p_name = p_info.get("name", "玩家")
		var is_h = p_info.get("is_host", false)
		var is_mob = p_info.get("is_mobile", false)
		
		var lbl = Label.new()
		if is_h:
			lbl.text = "👑 %s (管理者/房主)" % p_name
			lbl.add_theme_color_override("font_color", Color(1, 0.88, 0.4))
		elif is_mob:
			lbl.text = "📱 %s (手機掃碼)" % p_name
			lbl.add_theme_color_override("font_color", Color(0.4, 0.9, 0.7))
		else:
			lbl.text = "💻 %s (電腦連線)" % p_name
			lbl.add_theme_color_override("font_color", Color(0.6, 0.8, 1))
			
		lbl.add_theme_font_size_override("font_size", 14)
		player_list_box.add_child(lbl)

func _on_start_match_pressed() -> void:
	AudioManager.play_correct()
	var l_idx = lesson_options.selected
	var t_idx = type_options.selected
	var chosen_lesson = lesson_options.get_item_metadata(l_idx)
	var chosen_type = type_options.get_item_metadata(t_idx)
	
	GameManager.selected_lesson_id = chosen_lesson
	GameManager.selected_mode = chosen_type
	GameManager.game_type = "multiplayer"
	
	NetworkManager.start_multiplayer_match(chosen_lesson, chosen_type)

func _on_match_started(lesson_id: String, mode: String) -> void:
	GameManager.selected_lesson_id = lesson_id
	GameManager.selected_mode = mode
	GameManager.game_type = "multiplayer"
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_back_pressed() -> void:
	AudioManager.play_click()
	NetworkManager.close_connection()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

# --- 修改密碼彈窗 ---

func _on_change_pwd_open() -> void:
	AudioManager.play_click()
	input_old_pwd.text = ""
	input_new_pwd.text = ""
	input_confirm_pwd.text = ""
	pwd_msg_label.text = ""
	pwd_modal.visible = true

func _on_save_pwd_pressed() -> void:
	AudioManager.play_click()
	var old_p = input_old_pwd.text
	var new_p = input_new_pwd.text
	var conf_p = input_confirm_pwd.text
	
	var res = AdminManager.change_password(old_p, new_p, conf_p)
	if res.get("success", false):
		pwd_msg_label.text = "✅ 密碼修改成功！"
		pwd_msg_label.add_theme_color_override("font_color", Color(0.3, 0.9, 0.4))
		await get_tree().create_timer(1.0).timeout
		pwd_modal.visible = false
	else:
		pwd_msg_label.text = res.get("message", "修改失敗")
		pwd_msg_label.add_theme_color_override("font_color", Color(1, 0.4, 0.4))
