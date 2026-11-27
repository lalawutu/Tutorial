extends Control

## ClientLobby
## 玩家加入多人大廳：支援區網自動搜尋房間一鍵加入、手動輸入 IP 備用、等待房主開始同步進入比賽

@onready var nickname_input: LineEdit = $VBox/Card/VBoxContainer/NicknameInput
@onready var ip_input: LineEdit = $VBox/Card/VBoxContainer/ManualHBox/IPInput
@onready var port_input: LineEdit = $VBox/Card/VBoxContainer/ManualHBox/PortInput
@onready var status_label: Label = $VBox/Card/VBoxContainer/StatusLabel
@onready var btn_join: Button = $VBox/Card/VBoxContainer/HBox/BtnJoin
@onready var btn_back: Button = $VBox/Card/VBoxContainer/HBox/BtnBack

@onready var rooms_list: VBoxContainer = $VBox/Card/VBoxContainer/AutoRoomsPanel/Scroll/RoomsList

@onready var waiting_panel: Panel = $VBox/WaitingPanel
@onready var waiting_label: Label = $VBox/WaitingPanel/VBox/WaitingLabel
@onready var player_list_box: VBoxContainer = $VBox/WaitingPanel/VBox/Scroll/PlayerListBox
@onready var btn_leave: Button = $VBox/WaitingPanel/VBox/BtnLeave

func _ready() -> void:
	btn_join.pressed.connect(_on_manual_join_pressed)
	btn_back.pressed.connect(_on_back_pressed)
	btn_leave.pressed.connect(_on_back_pressed)
	
	NetworkManager.join_succeeded.connect(_on_join_succeeded)
	NetworkManager.join_failed.connect(_on_join_failed)
	NetworkManager.server_disconnected_signal.connect(_on_server_disconnected)
	NetworkManager.player_list_updated.connect(_on_player_list_updated)
	NetworkManager.match_started_signal.connect(_on_match_started)
	
	if NetworkManager.lan_discovery:
		NetworkManager.lan_discovery.rooms_updated.connect(_on_rooms_updated)
		NetworkManager.lan_discovery.start_listening()
		
	waiting_panel.visible = false
	status_label.text = ""

func _exit_tree() -> void:
	if NetworkManager.lan_discovery:
		NetworkManager.lan_discovery.stop_all()

func _on_rooms_updated(rooms: Array) -> void:
	for c in rooms_list.get_children():
		c.queue_free()
		
	if rooms.is_empty():
		var hint = Label.new()
		hint.text = "正在搜尋同 Wi-Fi 房主房間... (免輸 IP，出現即可點擊一鍵加入)"
		hint.add_theme_color_override("font_color", Color(0.7, 0.8, 0.9, 0.7))
		hint.add_theme_font_size_override("font_size", 13)
		rooms_list.add_child(hint)
		return
		
	for room in rooms:
		var hbox = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		
		var lbl = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var r_name = room.get("name", "競賽房")
		var r_ip = room.get("ip", "127.0.0.1")
		var r_port = room.get("enet_port", 8910)
		var p_count = room.get("player_count", 1)
		lbl.text = "🏫 %s (%s) ｜ %d 人在線" % [r_name, r_ip, p_count]
		lbl.add_theme_color_override("font_color", Color(0.9, 0.95, 1))
		lbl.add_theme_font_size_override("font_size", 13)
		hbox.add_child(lbl)
		
		var btn = Button.new()
		btn.text = "⚡ 一鍵加入"
		btn.custom_minimum_size = Vector2(100, 32)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(_connect_to_room.bind(r_ip, r_port))
		hbox.add_child(btn)
		
		rooms_list.add_child(hbox)

func _connect_to_room(target_ip: String, target_port: int) -> void:
	AudioManager.play_click()
	var nick = nickname_input.text.strip_edges()
	if nick.is_empty():
		nick = "玩家"
		
	status_label.add_theme_color_override("font_color", Color(0.9, 0.95, 1))
	status_label.text = "正在連線至 %s:%d..." % [target_ip, target_port]
	btn_join.disabled = true
	
	NetworkManager.join_room(target_ip, target_port, nick)

func _on_manual_join_pressed() -> void:
	var ip = ip_input.text.strip_edges()
	var port_str = port_input.text.strip_edges()
	var port = int(port_str) if port_str.is_valid_int() else NetworkManager.DEFAULT_PORT
	if ip.is_empty():
		ip = "127.0.0.1"
	_connect_to_room(ip, port)

func _on_join_succeeded() -> void:
	AudioManager.play_correct()
	if NetworkManager.lan_discovery:
		NetworkManager.lan_discovery.stop_all()
	$VBox/Card.visible = false
	waiting_panel.visible = true
	waiting_label.text = "🟢 連線成功！等待房主開啟比賽..."

func _on_join_failed(reason: String) -> void:
	AudioManager.play_gentle_try_again()
	btn_join.disabled = false
	status_label.add_theme_color_override("font_color", Color(1, 0.45, 0.3))
	status_label.text = reason

func _on_server_disconnected() -> void:
	AudioManager.play_gentle_try_again()
	$VBox/Card.visible = true
	waiting_panel.visible = false
	btn_join.disabled = false
	status_label.add_theme_color_override("font_color", Color(1, 0.45, 0.3))
	status_label.text = "與主機的連線已中斷"
	if NetworkManager.lan_discovery:
		NetworkManager.lan_discovery.start_listening()

func _on_player_list_updated(players: Dictionary) -> void:
	for c in player_list_box.get_children():
		c.queue_free()
		
	for pid in players:
		var p_info = players[pid]
		var p_name = p_info.get("name", "玩家")
		var is_h = p_info.get("is_host", false)
		var is_mob = p_info.get("is_mobile", false)
		
		var lbl = Label.new()
		if is_h:
			lbl.text = "👑 %s (房主)" % p_name
			lbl.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
		elif is_mob:
			lbl.text = "📱 %s (手機)" % p_name
			lbl.add_theme_color_override("font_color", Color(0.4, 0.9, 0.7))
		else:
			lbl.text = "💻 %s (電腦)" % p_name
			lbl.add_theme_color_override("font_color", Color(0.6, 0.8, 1))
			
		lbl.add_theme_font_size_override("font_size", 14)
		player_list_box.add_child(lbl)

func _on_match_started(lesson_id: String, mode: String) -> void:
	GameManager.game_type = "multiplayer"
	GameManager.selected_lesson_id = lesson_id
	GameManager.selected_mode = mode
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_back_pressed() -> void:
	AudioManager.play_click()
	NetworkManager.close_connection()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
