extends SceneTree

func _init() -> void:
	print("--- 開始 Godot 4 整合測試 ---")
	
	# 1. 驗證題庫 JSON
	assert(FileAccess.file_exists("res://data/questions.json"), "questions.json 必須存在")
	var file = FileAccess.open("res://data/questions.json", FileAccess.READ)
	var json = JSON.new()
	var err = json.parse(file.get_as_text())
	file.close()
	assert(err == OK, "questions.json 格式必須合法")
	var data = json.data
	assert(data.has("lesson_2") and data.has("lesson_3"), "必須包含 lesson_2 與 lesson_3")
	
	print("[PASS] 題庫資料驗證通過：第 2 課與第 3 課結構完整")
	
	# 2. 驗證音檔全部存在
	var checked_audio = 0
	for l_key in ["lesson_2", "lesson_3"]:
		for q_type in ["listen_and_select", "speed_cloze"]:
			for q in data[l_key][q_type]:
				var audio_path = q.get("audio", "")
				assert(FileAccess.file_exists(audio_path), "音檔必須存在: " + audio_path)
				checked_audio += 1
	print("[PASS] 音檔本機路徑檢測通過（共檢查 %d 題音檔，零遺漏）" % checked_audio)
	
	# 3. 測試場景載入
	var scenes_to_test = [
		"res://scenes/menu.tscn",
		"res://scenes/main.tscn",
		"res://scenes/settlement.tscn",
		"res://scenes/themes/race_theme.tscn",
		"res://scenes/themes/harvest_theme.tscn",
		"res://scenes/characters/runner_character.tscn",
		"res://scenes/characters/harvester_character.tscn",
		"res://scenes/ui/hud.tscn",
		"res://scenes/ui/question_card.tscn"
	]
	
	for s_path in scenes_to_test:
		var packed = load(s_path) as PackedScene
		assert(packed != null, "無法載入場景: " + s_path)
		var inst = packed.instantiate()
		assert(inst != null, "無法實體化場景: " + s_path)
		inst.free()
		print("[PASS] 場景載入成功: " + s_path)
		
	print("=== 所有 Godot 4 整合測試全部通過！ ===")
	quit(0)
