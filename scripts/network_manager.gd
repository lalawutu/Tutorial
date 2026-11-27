extends Node

## NetworkManager
## 負責 ENet 區網多人連線、Web 手機掃碼作答服務、UDP 自動搜尋廣播與跨平台資料同步

signal player_list_updated(players_dict: Dictionary)
signal room_created(ip_address: String, port: int, web_port: int)
signal join_succeeded()
signal join_failed(reason: String)
signal server_disconnected_signal()
signal match_started_signal(lesson_id: String, mode: String)
signal match_finished_signal(rankings: Array)

const DEFAULT_PORT: int = 8910
const DEFAULT_WEB_HTTP_PORT: int = 8911
const DEFAULT_WEB_WS_PORT: int = 8913

var peer: ENetMultiplayerPeer = null
var is_multiplayer_mode: bool = false
var is_host: bool = false

var my_name: String = "玩家"
var players: Dictionary = {} # { peer_id: { "name": String, "score": int, "is_host": bool, "is_mobile": bool } }

var web_server: Node = null
var lan_discovery: Node = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	web_server = preload("res://scripts/web_controller_server.gd").new()
	add_child(web_server)
	web_server.mobile_player_joined.connect(_on_mobile_player_joined)
	web_server.mobile_player_left.connect(_on_mobile_player_left)
	web_server.mobile_player_submitted_answer.connect(_on_mobile_player_submitted_answer)
	
	lan_discovery = preload("res://scripts/lan_discovery.gd").new()
	add_child(lan_discovery)
	
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

## 取得本機區域網路 IP 地址
func get_local_ip() -> String:
	var ips = IP.get_local_addresses()
	for ip in ips:
		if ip.begins_with("192.168.") or ip.begins_with("10.") or (ip.begins_with("172.") and not ip.contains(":")):
			return ip
	return "127.0.0.1"

## 建立房間 (Host)
func host_room(port: int = DEFAULT_PORT) -> Error:
	close_connection()
	
	peer = ENetMultiplayerPeer.new()
	var err = peer.create_server(port, 16)
	if err != OK:
		push_error("無法在 Port %d 建立伺服器: %d" % [port, err])
		return err
		
	multiplayer.multiplayer_peer = peer
	is_multiplayer_mode = true
	is_host = true
	
	var ip = get_local_ip()
	
	players.clear()
	players[1] = {
		"name": "管理者 (房主)",
		"score": 0,
		"is_host": true,
		"is_mobile": false
	}
	
	# 啟動 Web 手機掃碼作答伺服器 (HTTP: 8911, WS: 8913)
	if web_server:
		web_server.start_server(DEFAULT_WEB_HTTP_PORT, DEFAULT_WEB_WS_PORT)
		
	# 啟動 UDP 區網廣播
	if lan_discovery:
		lan_discovery.start_broadcasting(ip, port, DEFAULT_WEB_HTTP_PORT, "南排灣語大廳")
		
	room_created.emit(ip, port, DEFAULT_WEB_HTTP_PORT)
	player_list_updated.emit(players)
	return OK

## 加入房間 (Client)
func join_room(ip: String, port: int = DEFAULT_PORT, nickname: String = "玩家") -> Error:
	close_connection()
	
	my_name = nickname.strip_edges()
	if my_name.is_empty():
		my_name = "玩家"
		
	peer = ENetMultiplayerPeer.new()
	var err = peer.create_client(ip, port)
	if err != OK:
		push_error("無法連線至 %s:%d: %d" % [ip, port, err])
		join_failed.emit("連線失敗 (錯誤碼: %d)" % err)
		return err
		
	multiplayer.multiplayer_peer = peer
	is_multiplayer_mode = true
	is_host = false
	return OK

## 關閉連線並釋放資源
func close_connection() -> void:
	if peer:
		peer.close()
		peer = null
	multiplayer.multiplayer_peer = null
	is_multiplayer_mode = false
	is_host = false
	players.clear()
	
	if web_server:
		web_server.stop_server()
	if lan_discovery:
		lan_discovery.stop_all()

# --- 手機 Web 玩家事件處理 ---

func _on_mobile_player_joined(peer_id: int, player_name: String) -> void:
	if not is_host:
		return
	players[peer_id] = {
		"name": player_name,
		"score": 0,
		"is_host": false,
		"is_mobile": true
	}
	if lan_discovery:
		lan_discovery.update_player_count(players.size())
	player_list_updated.emit(players)
	_sync_players_to_clients.rpc(players)

func _on_mobile_player_left(peer_id: int) -> void:
	if players.has(peer_id):
		players.erase(peer_id)
		if lan_discovery:
			lan_discovery.update_player_count(players.size())
		player_list_updated.emit(players)
		if is_host:
			_sync_players_to_clients.rpc(players)

func _on_mobile_player_submitted_answer(peer_id: int, option: String) -> void:
	if not is_host or not players.has(peer_id):
		return
		
	var cur_q = GameManager.current_question
	var correct = cur_q.get("correct_answer", "")
	var is_correct = (option == correct)
	
	var p_data = players[peer_id]
	if is_correct:
		var earned = 100
		p_data["score"] += earned
		var combo = p_data.get("combo", 0) + 1
		p_data["combo"] = combo
		web_server.send_answer_feedback(peer_id, true, false, correct, earned, p_data["score"], combo)
	else:
		p_data["combo"] = 0
		var att = p_data.get("attempts", 0) + 1
		p_data["attempts"] = att
		var is_second = (att >= 2)
		web_server.send_answer_feedback(peer_id, false, is_second, correct, 0, p_data["score"], 0)
		
	player_list_updated.emit(players)
	_sync_players_to_clients.rpc(players)

## 題目推進時同步推播給手機玩家
func on_question_started(q_data: Dictionary, idx: int, total: int) -> void:
	if is_host and web_server:
		for pid in players:
			if players[pid].get("is_mobile", false):
				players[pid]["attempts"] = 0
		web_server.broadcast_question(q_data, idx, total)

# --- 連線事件回呼 ---

func _on_peer_connected(id: int) -> void:
	if is_host and lan_discovery:
		lan_discovery.update_player_count(players.size())

func _on_peer_disconnected(id: int) -> void:
	if players.has(id):
		players.erase(id)
		if is_host and lan_discovery:
			lan_discovery.update_player_count(players.size())
		player_list_updated.emit(players)
		if is_host:
			_sync_players_to_clients.rpc(players)

func _on_connected_to_server() -> void:
	join_succeeded.emit()
	_register_player.rpc_id(1, my_name)

func _on_connection_failed() -> void:
	join_failed.emit("無法連線至主機，請確認 IP 與 Port 是否正確")
	close_connection()

func _on_server_disconnected() -> void:
	server_disconnected_signal.emit()
	close_connection()

# --- RPC 通訊 ---

@rpc("any_peer", "reliable")
func _register_player(player_name: String) -> void:
	if not is_host:
		return
	var sender_id = multiplayer.get_remote_sender_id()
	players[sender_id] = {
		"name": player_name,
		"score": 0,
		"is_host": false,
		"is_mobile": false
	}
	if lan_discovery:
		lan_discovery.update_player_count(players.size())
	player_list_updated.emit(players)
	_sync_players_to_clients.rpc(players)

@rpc("authority", "reliable")
func _sync_players_to_clients(synced_players: Dictionary) -> void:
	players = synced_players
	player_list_updated.emit(players)

func start_multiplayer_match(lesson_id: String, mode: String) -> void:
	if not is_host:
		return
	_start_match_rpc.rpc(lesson_id, mode)

@rpc("authority", "call_local", "reliable")
func _start_match_rpc(lesson_id: String, mode: String) -> void:
	match_started_signal.emit(lesson_id, mode)

func report_my_score(new_score: int) -> void:
	if not is_multiplayer_mode:
		return
	var my_id = multiplayer.get_unique_id()
	_update_score_rpc.rpc(my_id, new_score)

@rpc("any_peer", "call_local", "reliable")
func _update_score_rpc(peer_id: int, score: int) -> void:
	if players.has(peer_id):
		players[peer_id]["score"] = score
		player_list_updated.emit(players)

func finish_multiplayer_match(title_chinese: String = "努力不懈的族語好選手") -> void:
	if not is_host:
		return
	var ranking_list: Array = []
	for p_id in players:
		ranking_list.append({
			"peer_id": p_id,
			"name": players[p_id]["name"],
			"score": players[p_id]["score"],
			"is_mobile": players[p_id].get("is_mobile", false),
			"is_me": (p_id == multiplayer.get_unique_id())
		})
	ranking_list.sort_custom(func(a, b): return a["score"] > b["score"])
	
	if web_server:
		web_server.broadcast_game_finished(ranking_list, title_chinese)
		
	_sync_finish_rpc.rpc(ranking_list)

@rpc("authority", "call_local", "reliable")
func _sync_finish_rpc(rankings: Array) -> void:
	match_finished_signal.emit(rankings)
