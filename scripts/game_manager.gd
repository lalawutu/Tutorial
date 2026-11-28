extends Node

## GameManager
## 負責遊戲主迴圈、題庫載入、回合生命週期、單人 AI 對手聯動、多人分數同步與結算

signal question_started(question_data: Dictionary, question_index: int, total_questions: int)
signal question_answered_correct(score_earned: int, current_combo: int, is_first_try: bool)
signal question_first_try_failed()
signal question_second_try_failed(correct_answer: String)
signal combo_updated(new_combo: int)
signal timer_updated(time_remaining: float, max_time: float)
signal game_finished(summary: Dictionary)

signal ai_opponent_answered(ai_name: String, is_correct: bool, earned_score: int, total_score: int)
signal ai_opponent_scores_updated(kapi_score: int, kuliu_score: int)

const QUESTIONS_PATH = "res://data/questions.json"
const QUESTION_TIME_LIMIT = 15.0 # 每題時間（秒）

var all_questions_data: Dictionary = {}

# 目前局次狀態
var selected_lesson_id: String = "lesson_2"
var selected_mode: String = "listen_and_select"
var difficulty: String = "medium" # "easy", "medium", "hard"
var game_type: String = "single"   # "single", "multiplayer"

var current_lesson_id: String = "lesson_2"
var current_mode: String = "listen_and_select"
var active_questions: Array = []
var current_question_idx: int = 0
var current_question: Dictionary = {}

var score: int = 0
var combo: int = 0
var max_combo: int = 0
var total_answered: int = 0
var first_try_correct_count: int = 0
var second_try_correct_count: int = 0
var attempts_on_current_question: int = 0

var time_remaining: float = 0.0
var is_game_active: bool = false
var is_question_waiting_input: bool = false
var last_summary: Dictionary = {}

var ai_manager: Node = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_questions_file()
	
	ai_manager = preload("res://scripts/ai_opponent_manager.gd").new()
	add_child(ai_manager)
	ai_manager.ai_answered.connect(func(ai_name, is_c, earned, total):
		ai_opponent_answered.emit(ai_name, is_c, earned, total)
	)
	ai_manager.ai_scores_updated.connect(func(k_score, ku_score):
		ai_opponent_scores_updated.emit(k_score, ku_score)
	)

func _process(delta: float) -> void:
	if not is_game_active or not is_question_waiting_input:
		return
		
	time_remaining -= delta
	if time_remaining <= 0.0:
		time_remaining = 0.0
		_handle_timeout()
	
	timer_updated.emit(time_remaining, QUESTION_TIME_LIMIT)

func _load_questions_file() -> void:
	if not FileAccess.file_exists(QUESTIONS_PATH):
		push_error("Question file does not exist: " + QUESTIONS_PATH)
		return
		
	var file = FileAccess.open(QUESTIONS_PATH, FileAccess.READ)
	var content = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var error = json.parse(content)
	if error == OK:
		all_questions_data = json.data
	else:
		push_error("Failed to parse JSON: " + json.get_error_message())

## 開始新的一局遊戲
func start_game(lesson_id: String, mode: String) -> void:
	current_lesson_id = lesson_id
	current_mode = mode
	
	score = 0
	combo = 0
	max_combo = 0
	total_answered = 0
	first_try_correct_count = 0
	second_try_correct_count = 0
	current_question_idx = 0
	
	if game_type == "single" and ai_manager:
		ai_manager.reset()
		
	_prepare_question_pool()
	
	if active_questions.is_empty():
		push_error("No questions found for lesson: " + lesson_id + " and mode: " + mode)
		return
		
	is_game_active = true
	_present_question(0)

func _prepare_question_pool() -> void:
	active_questions.clear()
	if not all_questions_data.has(current_lesson_id):
		return
		
	var lesson_data = all_questions_data[current_lesson_id]
	var pool = []
	
	if current_mode == "listen_and_select":
		pool = lesson_data.get("listen_and_select", []).duplicate(true)
	elif current_mode == "speed_cloze":
		pool = lesson_data.get("speed_cloze", []).duplicate(true)
	else: # "all"
		pool = lesson_data.get("listen_and_select", []).duplicate(true)
		pool.append_array(lesson_data.get("speed_cloze", []).duplicate(true))
		
	pool.shuffle()
	active_questions = pool

func _present_question(idx: int) -> void:
	if idx >= active_questions.size():
		_finish_game()
		return
		
	current_question_idx = idx
	current_question = active_questions[idx]
	attempts_on_current_question = 0
	time_remaining = QUESTION_TIME_LIMIT
	is_question_waiting_input = true
	
	question_started.emit(current_question, current_question_idx + 1, active_questions.size())
	
	# 多人房主同步題目給手機 Web 玩家
	if NetworkManager.is_multiplayer_mode and NetworkManager.is_host:
		NetworkManager.on_question_started(current_question, current_question_idx + 1, active_questions.size())
	
	# 單人模式排定 AI 作答
	if game_type == "single" and ai_manager:
		ai_manager.start_question_for_ai(difficulty)
		
	# 自動播放發音
	if current_question.has("audio"):
		AudioManager.play_voice(current_question["audio"])

## 重新播放目前題目的語音
func replay_audio() -> void:
	if current_question.has("audio"):
		AudioManager.play_voice(current_question["audio"])

## 放棄當前遊戲並返回首頁
func quit_to_menu() -> void:
	is_game_active = false
	is_question_waiting_input = false
	if ai_manager and ai_manager.has_method("stop_current_question"):
		ai_manager.stop_current_question()
	AudioManager.stop_all()

## 提交答案判定
func submit_answer(selected_option: String) -> void:
	if not is_game_active or not is_question_waiting_input:
		return
		
	var correct = current_question.get("correct_answer", "")
	
	if selected_option == correct:
		# 答對！
		is_question_waiting_input = false
		total_answered += 1
		combo += 1
		if combo > max_combo:
			max_combo = combo
			
		var is_first_try = (attempts_on_current_question == 0)
		var base_score = 100 if is_first_try else 50
		var time_bonus = int(time_remaining * 5)
		var combo_bonus = (combo - 1) * 20
		var earned = base_score + time_bonus + combo_bonus
		score += earned
		
		if is_first_try:
			first_try_correct_count += 1
		else:
			second_try_correct_count += 1
			
		if game_type == "single" and ai_manager:
			ai_manager.stop_current_question()
		elif NetworkManager.is_multiplayer_mode:
			NetworkManager.report_my_score(score)
			
		AudioManager.play_correct(combo)
		combo_updated.emit(combo)
		question_answered_correct.emit(earned, combo, is_first_try)
		
		await get_tree().create_timer(1.2).timeout
		_present_question(current_question_idx + 1)
	else:
		# 答錯（正向非懲罰設計）
		attempts_on_current_question += 1
		
		if attempts_on_current_question == 1:
			combo = 0
			combo_updated.emit(combo)
			AudioManager.play_gentle_try_again()
			question_first_try_failed.emit()
			
			await get_tree().create_timer(0.4).timeout
			replay_audio()
		else:
			is_question_waiting_input = false
			total_answered += 1
			combo = 0
			combo_updated.emit(combo)
			
			if game_type == "single" and ai_manager:
				ai_manager.stop_current_question()
			elif NetworkManager.is_multiplayer_mode:
				NetworkManager.report_my_score(score)
				
			question_second_try_failed.emit(correct)
			
			await get_tree().create_timer(1.8).timeout
			_present_question(current_question_idx + 1)

func _handle_timeout() -> void:
	submit_answer("__TIMEOUT__")

func _finish_game() -> void:
	is_game_active = false
	is_question_waiting_input = false
	if ai_manager:
		ai_manager.stop_current_question()
	
	var total_q = active_questions.size()
	var accuracy = float(first_try_correct_count + second_try_correct_count * 0.5) / float(maxi(total_q, 1))
	
	# 生態鼓勵稱號判定（純中文呈現）
	var title_chinese = ""
	var stars = 1
	
	if accuracy >= 0.85:
		title_chinese = "如台灣黑熊般勇猛／百合花之最高榮耀"
		stars = 3
	elif accuracy >= 0.65:
		title_chinese = "如山羌般敏捷輕快"
		stars = 2
	elif accuracy >= 0.45:
		title_chinese = "如梔子花綻放／豐收累累"
		stars = 1
	else:
		title_chinese = "努力不懈的族語好選手"
		stars = 1
		
	# 計算排行榜
	var rankings: Array = []
	if game_type == "single" and ai_manager:
		rankings = ai_manager.get_rankings(score)
	elif NetworkManager.is_multiplayer_mode:
		for p_id in NetworkManager.players:
			rankings.append({
				"name": NetworkManager.players[p_id]["name"],
				"score": NetworkManager.players[p_id]["score"],
				"is_player": (p_id == multiplayer.get_unique_id())
			})
		rankings.sort_custom(func(a, b): return a["score"] > b["score"])
	else:
		rankings = [{"name": "你 (玩家)", "score": score, "is_player": true}]
		
	var summary = {
		"lesson_id": current_lesson_id,
		"mode": current_mode,
		"difficulty": difficulty,
		"game_type": game_type,
		"score": score,
		"combo": combo,
		"max_combo": max_combo,
		"total_questions": total_q,
		"first_try_correct": first_try_correct_count,
		"second_try_correct": second_try_correct_count,
		"accuracy": accuracy,
		"stars": stars,
		"title_chinese": title_chinese,
		"rankings": rankings
	}
	
	last_summary = summary
	AudioManager.play_fanfare()
	if NetworkManager.is_multiplayer_mode and NetworkManager.is_host:
		NetworkManager.finish_multiplayer_match(title_chinese)
	game_finished.emit(summary)
