extends Node

## LanDiscovery
## 負責區域網路房間自動探索（廣播房號與自動偵測房間，達成零手動輸入 IP）

signal room_found(room_info: Dictionary)
signal rooms_updated(rooms: Array)

const BROADCAST_PORT = 8912
const BEACON_INTERVAL = 1.0 # 每 1 秒廣播一次

var udp_peer: PacketPeerUDP = null
var is_broadcasting: bool = false
var is_listening: bool = false

var broadcast_timer: float = 0.0
var beacon_data: Dictionary = {}

# 發現的房間列表：key = "ip:port", value = room_info { "ip", "port", "name", "player_count", "last_seen" }
var discovered_rooms: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if is_broadcasting:
		broadcast_timer -= delta
		if broadcast_timer <= 0.0:
			broadcast_timer = BEACON_INTERVAL
			_send_broadcast()
			
	if is_listening:
		_poll_listener()

## 房主端：開始廣播房間
func start_broadcasting(host_ip: String, enet_port: int, web_port: int, room_name: String) -> Error:
	stop_all()
	
	udp_peer = PacketPeerUDP.new()
	var err = udp_peer.bind(0)
	if err != OK:
		push_error("Failed to bind UDP for broadcasting: %d" % err)
		return err
		
	udp_peer.set_broadcast_enabled(true)
	udp_peer.set_dest_address("255.255.255.255", BROADCAST_PORT)
	
	beacon_data = {
		"type": "paiwan_arcade_room",
		"name": room_name,
		"ip": host_ip,
		"enet_port": enet_port,
		"web_port": web_port,
		"room_code": str(enet_port),
		"player_count": 1
	}
	
	is_broadcasting = true
	broadcast_timer = 0.0 # 立即廣播第一封
	print("[LanDiscovery] 開始廣播房間資訊至 Port %d" % BROADCAST_PORT)
	return OK

## 更新廣播中的玩家人數
func update_player_count(count: int) -> void:
	if beacon_data.has("player_count"):
		beacon_data["player_count"] = count

func _send_broadcast() -> void:
	if not udp_peer:
		return
	var msg = JSON.stringify(beacon_data).to_utf8_buffer()
	udp_peer.put_packet(msg)

## 客戶端：開始自動搜尋房間
func start_listening() -> Error:
	stop_all()
	
	udp_peer = PacketPeerUDP.new()
	var err = udp_peer.bind(BROADCAST_PORT)
	if err != OK:
		push_error("Failed to bind UDP for listening on port %d: %d" % [BROADCAST_PORT, err])
		return err
		
	is_listening = true
	discovered_rooms.clear()
	print("[LanDiscovery] 開始監聽區網廣播房間 (Port %d)" % BROADCAST_PORT)
	return OK

func _poll_listener() -> void:
	if not udp_peer:
		return
		
	var updated = false
	while udp_peer.get_available_packet_count() > 0:
		var packet = udp_peer.get_packet()
		var packet_str = packet.get_string_from_utf8()
		var json = JSON.new()
		if json.parse(packet_str) == OK and typeof(json.data) == TYPE_DICTIONARY:
			var data = json.data
			if data.get("type", "") == "paiwan_arcade_room":
				var room_key = "%s:%d" % [data.get("ip", ""), data.get("enet_port", 0)]
				data["last_seen"] = Time.get_ticks_msec()
				if not discovered_rooms.has(room_key):
					room_found.emit(data)
				discovered_rooms[room_key] = data
				updated = true
				
	# 清理超過 3.5 秒未回報的心跳
	var now = Time.get_ticks_msec()
	var to_erase = []
	for k in discovered_rooms:
		if now - discovered_rooms[k].get("last_seen", 0) > 3500:
			to_erase.append(k)
			updated = true
			
	for k in to_erase:
		discovered_rooms.erase(k)
		
	if updated:
		rooms_updated.emit(discovered_rooms.values())

## 停止所有廣播與監聽
func stop_all() -> void:
	is_broadcasting = false
	is_listening = false
	if udp_peer:
		udp_peer.close()
		udp_peer = null
	discovered_rooms.clear()
