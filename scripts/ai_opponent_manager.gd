extends Node

## AIOpponentManager
## 管理單人模式下 Kapi 與 Kuliu 兩位電腦對手的差異化實力與作答時延

signal ai_answered(ai_name: String, is_correct: bool, earned_score: int, total_score: int)
signal ai_scores_updated(kapi_score: int, kuliu_score: int)

var kapi_score: int = 0
var kuliu_score: int = 0
var kapi_combo: int = 0
var kuliu_combo: int = 0

var is_round_active: bool = false
var _active_tweens: Array[Tween] = []

func reset() -> void:
	kapi_score = 0
	kuliu_score = 0
	kapi_combo = 0
	kuliu_combo = 0
	stop_current_question()
	ai_scores_updated.emit(0, 0)

func stop_current_question() -> void:
	is_round_active = false
	for tw in _active_tweens:
		if tw and tw.is_valid():
			tw.kill()
	_active_tweens.clear()

## 題目開始，根據難度為 Kapi 與 Kuliu 排定作答計時
func start_question_for_ai(difficulty: String) -> void:
	stop_current_question()
	is_round_active = true
	
	var kapi_time: float = 0.0
	var kapi_acc: float = 0.0
	var kuliu_time: float = 0.0
	var kuliu_acc: float = 0.0
	
	match difficulty:
		"easy":
			# 簡單：Kapi（6.5~8.5 秒、70%）；Kuliu（8.0~10.5 秒、50%）
			kapi_time = randf_range(6.5, 8.5)
			kapi_acc = 0.70
			kuliu_time = randf_range(8.0, 10.5)
			kuliu_acc = 0.50
		"hard":
			# 困難：Kapi（3.0~4.5 秒、92%）；Kuliu（4.2~6.0 秒、78%）
			kapi_time = randf_range(3.0, 4.5)
			kapi_acc = 0.92
			kuliu_time = randf_range(4.2, 6.0)
			kuliu_acc = 0.78
		_: # "medium"
			# 中等：Kapi（4.5~6.5 秒、82%）；Kuliu（6.0~8.0 秒、65%）
			kapi_time = randf_range(4.5, 6.5)
			kapi_acc = 0.82
			kuliu_time = randf_range(6.0, 8.0)
			kuliu_acc = 0.65
			
	_schedule_ai_answer("Kapi", kapi_time, kapi_acc)
	_schedule_ai_answer("Kuliu", kuliu_time, kuliu_acc)

func _schedule_ai_answer(ai_name: String, delay_sec: float, accuracy: float) -> void:
	var tw = create_tween()
	_active_tweens.append(tw)
	tw.tween_interval(delay_sec)
	tw.tween_callback(func():
		if not is_round_active:
			return
		var is_correct = (randf() <= accuracy)
		_handle_ai_decision(ai_name, is_correct)
	)

func _handle_ai_decision(ai_name: String, is_correct: bool) -> void:
	var earned = 0
	if is_correct:
		if ai_name == "Kapi":
			kapi_combo += 1
			earned = 100 + (kapi_combo - 1) * 20
			kapi_score += earned
		else:
			kuliu_combo += 1
			earned = 100 + (kuliu_combo - 1) * 20
			kuliu_score += earned
	else:
		if ai_name == "Kapi":
			kapi_combo = 0
		else:
			kuliu_combo = 0
			
	var current_total = kapi_score if ai_name == "Kapi" else kuliu_score
	ai_answered.emit(ai_name, is_correct, earned, current_total)
	ai_scores_updated.emit(kapi_score, kuliu_score)

## 取得本場排行榜排名清單（由高至低排序）
func get_rankings(player_score: int) -> Array:
	var list: Array = [
		{"name": "你 (玩家)", "score": player_score, "is_player": true},
		{"name": "Kapi", "score": kapi_score, "is_player": false},
		{"name": "Kuliu", "score": kuliu_score, "is_player": false}
	]
	list.sort_custom(func(a, b): return a["score"] > b["score"])
	return list
