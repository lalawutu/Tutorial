extends Node

## WebControllerServer
## 輕量本機 HTTP + WebSocket 伺服器，讓手機瀏覽器透過掃描 QR Code 成為零安裝行動作答器

signal mobile_player_joined(peer_id: int, player_name: String)
signal mobile_player_left(peer_id: int)
signal mobile_player_submitted_answer(peer_id: int, option: String)

const CONTROLLER_HTML_PATH = "res://assets/web/controller.html"

var http_server: TCPServer = null
var ws_server: TCPServer = null

var http_port: int = 8911
var ws_port: int = 8913

var html_content_bytes: PackedByteArray = []
var pending_http_clients: Array[StreamPeerTCP] = []

# peer_id -> WebSocketPeer
var ws_clients: Dictionary = {}
# peer_id -> player_info { "name": String, "score": int, "combo": int, "attempts": int }
var mobile_players: Dictionary = {}

var next_mobile_peer_id: int = 2001
var is_running: bool = false

func _ready() -> void:
	_load_html_asset()

func _load_html_asset() -> void:
	if FileAccess.file_exists(CONTROLLER_HTML_PATH):
		var file = FileAccess.open(CONTROLLER_HTML_PATH, FileAccess.READ)
		var text = file.get_as_text()
		file.close()
		html_content_bytes = text.to_utf8_buffer()
	else:
		html_content_bytes = "<h1>Controller HTML not found</h1>".to_utf8_buffer()

## 啟動 HTTP 與 WebSocket 雙服務
func start_server(p_http_port: int = 8911, p_ws_port: int = 8913) -> Error:
	stop_server()
	
	http_port = p_http_port
	ws_port = p_ws_port
	
	http_server = TCPServer.new()
	var err_http = http_server.listen(http_port)
	if err_http != OK:
		push_error("HTTP Server listen failed on port: %d, err: %d" % [http_port, err_http])
		return err_http
		
	ws_server = TCPServer.new()
	var err_ws = ws_server.listen(ws_port)
	if err_ws != OK:
		push_error("WebSocket Server listen failed on port: %d, err: %d" % [ws_port, err_ws])
		http_server.stop()
		return err_ws
		
	is_running = true
	print("[WebControllerServer] 服務啟動成功！HTTP Port: %d, WS Port: %d" % [http_port, ws_port])
	return OK

## 停止伺服器
func stop_server() -> void:
	is_running = false
	if http_server and http_server.is_listening():
		http_server.stop()
	if ws_server and ws_server.is_listening():
		ws_server.stop()
		
	for p in pending_http_clients:
		p.disconnect_from_host()
	pending_http_clients.clear()
	
	for peer_id in ws_clients:
		var ws: WebSocketPeer = ws_clients[peer_id]
		ws.close()
	ws_clients.clear()
	mobile_players.clear()

func _process(_delta: float) -> void:
	if not is_running:
		return
		
	_poll_http_server()
	_poll_ws_server()

func _poll_http_server() -> void:
	if not http_server or not http_server.is_listening():
		return
		
	while http_server.is_connection_available():
		var peer = http_server.take_connection()
		if peer:
			pending_http_clients.append(peer)
			
	var i = pending_http_clients.size() - 1
	while i >= 0:
		var client = pending_http_clients[i]
		client.poll()
		var status = client.get_status()
		
		if status == StreamPeerTCP.STATUS_CONNECTED:
			var avail = client.get_available_bytes()
			if avail > 0:
				var data = client.get_partial_data(avail)
				var req_text = data[1].get_string_from_utf8()
				
				# 僅處理 GET 請求並回傳 HTML
				if req_text.begins_with("GET"):
					var header = "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % html_content_bytes.size()
					client.put_data(header.to_utf8_buffer())
					client.put_data(html_content_bytes)
				
				client.disconnect_from_host()
				pending_http_clients.remove_at(i)
		elif status == StreamPeerTCP.STATUS_ERROR or status == StreamPeerTCP.STATUS_NONE:
			pending_http_clients.remove_at(i)
		i -= 1

func _poll_ws_server() -> void:
	if not ws_server or not ws_server.is_listening():
		return
		
	while ws_server.is_connection_available():
		var tcp_peer = ws_server.take_connection()
		if tcp_peer:
			var ws = WebSocketPeer.new()
			var err = ws.accept_stream(tcp_peer)
			if err == OK:
				var pid = next_mobile_peer_id
				next_mobile_peer_id += 1
				ws_clients[pid] = ws
				
	var to_remove = []
	for pid in ws_clients:
		var ws: WebSocketPeer = ws_clients[pid]
		ws.poll()
		var state = ws.get_ready_state()
		
		if state == WebSocketPeer.STATE_OPEN:
			while ws.get_available_packet_count() > 0:
				var packet = ws.get_packet()
				var text = packet.get_string_from_utf8()
				_handle_ws_message(pid, text)
		elif state == WebSocketPeer.STATE_CLOSED or state == WebSocketPeer.STATE_CLOSING:
			to_remove.append(pid)
			
	for pid in to_remove:
		ws_clients.erase(pid)
		if mobile_players.has(pid):
			mobile_players.erase(pid)
			mobile_player_left.emit(pid)

func _handle_ws_message(peer_id: int, json_str: String) -> void:
	var json = JSON.new()
	if json.parse(json_str) != OK:
		return
		
	var data = json.data
	if typeof(data) != TYPE_DICTIONARY:
		return
		
	var type = data.get("type", "")
	if type == "join":
		var p_name = data.get("name", "手機玩家").strip_edges()
		if p_name.is_empty():
			p_name = "手機玩家 %d" % peer_id
		mobile_players[peer_id] = {
			"name": p_name,
			"score": 0,
			"combo": 0,
			"attempts": 0,
			"is_mobile": true
		}
		mobile_player_joined.emit(peer_id, p_name)
	elif type == "submit_answer":
		var option = data.get("option", "")
		mobile_player_submitted_answer.emit(peer_id, option)

## 廣播題目給所有手機玩家
func broadcast_question(q_data: Dictionary, idx: int, total: int) -> void:
	var prompt = ""
	var hint = ""
	if q_data.get("type", "") == "speed_cloze":
		prompt = q_data.get("cloze_sentence", "")
		hint = q_data.get("chinese", "")
	else:
		prompt = q_data.get("paiwan", "")
		hint = "聽語音選出相應的中文語意"
		
	var payload = {
		"type": "question_started",
		"index": idx,
		"total": total,
		"q_type": q_data.get("type", ""),
		"prompt": prompt,
		"hint": hint,
		"options": q_data.get("options", [])
	}
	_broadcast_json(payload)

## 發送單一玩家的作答結果
func send_answer_feedback(peer_id: int, is_correct: bool, is_second_try: bool, correct_ans: String, earned: int, total_score: int, combo: int) -> void:
	if not ws_clients.has(peer_id):
		return
		
	var payload = {
		"type": "answer_result",
		"is_correct": is_correct,
		"is_second_try": is_second_try,
		"correct_answer": correct_ans,
		"earned": earned,
		"total_score": total_score,
		"combo": combo
	}
	var ws: WebSocketPeer = ws_clients[peer_id]
	ws.send_text(JSON.stringify(payload))

## 結算時推播個人排行榜給所有手機玩家
func broadcast_game_finished(rankings: Array, title_chinese: String) -> void:
	for rank_idx in range(rankings.size()):
		var r = rankings[rank_idx]
		var pid = r.get("peer_id", -1)
		if ws_clients.has(pid):
			var payload = {
				"type": "game_finished",
				"rank": rank_idx + 1,
				"score": r.get("score", 0),
				"title_chinese": title_chinese
			}
			var ws: WebSocketPeer = ws_clients[pid]
			ws.send_text(JSON.stringify(payload))

func _broadcast_json(dict: Dictionary) -> void:
	var msg = JSON.stringify(dict)
	for pid in ws_clients:
		var ws: WebSocketPeer = ws_clients[pid]
		if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			ws.send_text(msg)
