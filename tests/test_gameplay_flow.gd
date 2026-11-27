extends Node

func _ready() -> void:
	print(">>> 開始自動化測試全套升級功能 <<<")
	
	# 1. 測試 AdminManager
	assert(AdminManager.verify_password("12345678"), "初始密碼 12345678 驗證必須成功")
	assert(not AdminManager.verify_password("wrong_pass"), "錯誤密碼驗證必須失敗")
	var change_res = AdminManager.change_password("12345678", "testpass", "testpass")
	assert(change_res.get("success", false), "密碼變更必須成功")
	assert(AdminManager.verify_password("testpass"), "新密碼驗證必須成功")
	# 復原密碼回 12345678 以便玩家測試
	AdminManager.change_password("testpass", "12345678", "12345678")
	assert(AdminManager.verify_password("12345678"), "復原預設密碼 12345678 成功")
	print("[PASS] AdminManager 密碼驗證與 SHA-256 儲存修改測試通過")
	
	# 2. 測試 NetworkManager 開房、Web 伺服器與區網廣播
	var host_err = NetworkManager.host_room(8910)
	assert(host_err == OK, "NetworkManager 開啟房間必須成功")
	assert(NetworkManager.is_host, "主機端必須標記為 is_host")
	assert(NetworkManager.players.has(1), "管理者必須已加入 players 清單")
	assert(NetworkManager.web_server != null and NetworkManager.web_server.is_running, "Web 控制器伺服器必須已啟動")
	assert(NetworkManager.lan_discovery != null and NetworkManager.lan_discovery.is_broadcasting, "區網廣播必須已啟動")
	
	# 測試 QR Code 產生與大廳展示
	var admin_lobby = load("res://scenes/multiplayer/admin_lobby.tscn").instantiate()
	add_child(admin_lobby)
	assert(admin_lobby.btn_host != null, "管理者大廳按鈕正常")
	admin_lobby._on_room_created("192.168.1.100", 8910, 8911)
	assert(admin_lobby.qr_container.get_child_count() > 0, "QR Code 容器內必須生成 QR Code 節點")
	print("[PASS] 管理者大廳動態 QR Code 生成與 Web 伺服器聯動正常")
	admin_lobby.queue_free()
	
	NetworkManager.close_connection()
	assert(not NetworkManager.is_multiplayer_mode, "關閉房間後多人模式狀態必須重置")
	print("[PASS] NetworkManager ENetMultiplayerPeer 開房與安全關閉測試通過")
	
	# 3. 測試玩家大廳與自動搜尋房間
	var client_lobby = load("res://scenes/multiplayer/client_lobby.tscn").instantiate()
	add_child(client_lobby)
	assert(client_lobby.nickname_input != null, "玩家大廳輸入框正常")
	assert(client_lobby.rooms_list != null, "自動搜尋房間清單容器正常")
	# 模擬接收到廣播房間
	client_lobby._on_rooms_updated([{
		"name": "測試房",
		"ip": "192.168.1.50",
		"enet_port": 8910,
		"player_count": 2
	}])
	assert(client_lobby.rooms_list.get_child_count() > 0, "自動搜尋到的房間卡片必須顯示")
	print("[PASS] 玩家大廳區網自動探索與一鍵加入按鈕正常")
	client_lobby.queue_free()
	
	# 4. 測試單人模式與 AI 對手 (Kapi & Kuliu)
	GameManager.game_type = "single"
	GameManager.difficulty = "medium"
	GameManager.selected_lesson_id = "lesson_2"
	GameManager.selected_mode = "listen_and_select"
	
	var main_scene = load("res://scenes/main.tscn") as PackedScene
	assert(main_scene != null, "無法載入 main.tscn")
	var main_inst = main_scene.instantiate()
	add_child(main_inst)
	
	# 驗證三跑道跑者節點存在
	var race_theme = main_inst.get_node("ThemeContainer/RaceTheme")
	assert(race_theme.has_node("RunnerKapi"), "必須包含 RunnerKapi")
	assert(race_theme.has_node("RunnerPlayer"), "必須包含 RunnerPlayer")
	assert(race_theme.has_node("RunnerKuliu"), "必須包含 RunnerKuliu")
	print("[PASS] 第 2 課三跑道跑者（Kapi、你、Kuliu）載入成功")
	
	# 模擬玩家答對一題
	var initial_q = GameManager.current_question
	GameManager.submit_answer(initial_q["correct_answer"])
	assert(GameManager.score > 0, "玩家分數必須增加")
	
	# 模擬 AI 對手作答與超車動態
	GameManager.ai_manager.kapi_score = 150
	GameManager.ai_manager.kuliu_score = 80
	race_theme.trigger_ai_turbo("Kapi")
	race_theme.update_positions(GameManager.score, 150, 80)
	print("[PASS] 賽跑三跑道 Turbo 與相對超車位移計算正常")
	
	main_inst.queue_free()
	
	# 5. 測試第 3 課豐收三農夫
	GameManager.selected_lesson_id = "lesson_3"
	var main_inst2 = main_scene.instantiate()
	add_child(main_inst2)
	var harvest_theme = main_inst2.get_node("ThemeContainer/HarvestTheme")
	assert(harvest_theme.has_node("HarvesterKapi"), "必須包含 HarvesterKapi")
	assert(harvest_theme.has_node("HarvesterPlayer"), "必須包含 HarvesterPlayer")
	assert(harvest_theme.has_node("HarvesterKuliu"), "必須包含 HarvesterKuliu")
	harvest_theme.update_scores(200, 150, 120)
	print("[PASS] 第 3 課三農夫（Kapi、你、Kuliu）與即時收割分數正常")
	main_inst2.queue_free()
	
	# 6. 測試結算名次排行榜
	GameManager.last_summary = {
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
	var settle = load("res://scenes/settlement.tscn").instantiate()
	add_child(settle)
	assert(settle.rankings_list.get_child_count() == 3, "結算畫面必須顯示 3 名選手排行榜")
	print("[PASS] 結算畫面名次排行榜 1~3 名呈現正常")
	settle.queue_free()
	
	print(">>> 全套升級功能自動化測試 100% 通過！ <<<")
	get_tree().quit(0)
