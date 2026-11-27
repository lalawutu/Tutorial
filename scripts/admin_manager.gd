extends Node

## AdminManager
## 負責管理者密碼驗證、SHA-256 雜湊儲存與設定檔讀寫

const CONFIG_PATH = "user://admin_config.cfg"
const DEFAULT_PASSWORD = "12345678"

var is_authenticated: bool = false
var _current_hash: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_or_init_config()

func _load_or_init_config() -> void:
	var config = ConfigFile.new()
	var err = config.load(CONFIG_PATH)
	if err == OK and config.has_section_key("admin", "password_hash"):
		_current_hash = config.get_value("admin", "password_hash", "")
	else:
		# 初始化預設密碼 12345678
		_current_hash = DEFAULT_PASSWORD.sha256_text()
		config.set_value("admin", "password_hash", _current_hash)
		config.save(CONFIG_PATH)

## 驗證密碼
func verify_password(input_password: String) -> bool:
	if input_password.is_empty():
		return false
	var input_hash = input_password.sha256_text()
	var success = (input_hash == _current_hash)
	if success:
		is_authenticated = true
	return success

## 更改管理者密碼
func change_password(current_password: String, new_password: String, confirm_password: String) -> Dictionary:
	if not verify_password(current_password):
		return {"success": false, "message": "目前密碼輸入錯誤"}
		
	if new_password.length() < 4:
		return {"success": false, "message": "新密碼長度至少需要 4 碼"}
		
	if new_password != confirm_password:
		return {"success": false, "message": "新密碼與確認密碼不一致"}
		
	# 儲存新密碼雜湊
	_current_hash = new_password.sha256_text()
	var config = ConfigFile.new()
	config.load(CONFIG_PATH)
	config.set_value("admin", "password_hash", _current_hash)
	var err = config.save(CONFIG_PATH)
	
	if err != OK:
		return {"success": false, "message": "儲存設定檔失敗"}
		
	is_authenticated = true
	return {"success": true, "message": "密碼修改成功！已立即生效"}

func logout() -> void:
	is_authenticated = false
