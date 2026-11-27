extends Node2D

## Main
## 主遊戲場景：掛載所選主題背景（賽跑/豐收）、HUD 與答題卡，橋接玩家與 AI 對手動作信號

@onready var theme_container: Node2D = $ThemeContainer
@onready var hud: Control = $CanvasLayer/HUD
@onready var question_card: Control = $CanvasLayer/QuestionCard

var current_theme_node: Node2D = null

func _ready() -> void:
	GameManager.question_answered_correct.connect(_on_correct_answer)
	GameManager.question_first_try_failed.connect(_on_wrong_answer)
	GameManager.game_finished.connect(_on_game_finished)
	
	GameManager.ai_opponent_answered.connect(_on_ai_answered)
	GameManager.ai_opponent_scores_updated.connect(_on_ai_scores_updated)
	
	# 在所有 UI 元件掛載完成後啟動遊戲
	GameManager.start_game(GameManager.selected_lesson_id, GameManager.selected_mode)
	
	_mount_theme()

func _mount_theme() -> void:
	for c in theme_container.get_children():
		c.queue_free()
		
	var theme_path = ""
	if GameManager.current_lesson_id == "lesson_2":
		theme_path = "res://scenes/themes/race_theme.tscn"
	else:
		theme_path = "res://scenes/themes/harvest_theme.tscn"
		
	var scene = load(theme_path) as PackedScene
	if scene:
		current_theme_node = scene.instantiate()
		theme_container.add_child(current_theme_node)

func _on_correct_answer(_earned: int, _combo: int, _first_try: bool) -> void:
	if not current_theme_node:
		return
		
	if current_theme_node.has_method("trigger_turbo"):
		current_theme_node.trigger_turbo()
	elif current_theme_node.has_method("trigger_harvest"):
		current_theme_node.trigger_harvest()
		
	_sync_theme_scores()

func _on_wrong_answer() -> void:
	if current_theme_node and current_theme_node.has_method("trigger_stumble"):
		current_theme_node.trigger_stumble()

func _on_ai_answered(ai_name: String, is_correct: bool, _earned: int, _total: int) -> void:
	if not current_theme_node:
		return
		
	if is_correct:
		if current_theme_node.has_method("trigger_ai_turbo"):
			current_theme_node.trigger_ai_turbo(ai_name)
		elif current_theme_node.has_method("trigger_ai_harvest"):
			current_theme_node.trigger_ai_harvest(ai_name)
	else:
		if current_theme_node.has_method("trigger_ai_stumble"):
			current_theme_node.trigger_ai_stumble(ai_name)
			
	_sync_theme_scores()

func _on_ai_scores_updated(_k_score: int, _ku_score: int) -> void:
	_sync_theme_scores()

func _sync_theme_scores() -> void:
	if not current_theme_node:
		return
	var k_score = GameManager.ai_manager.kapi_score if GameManager.ai_manager else 0
	var ku_score = GameManager.ai_manager.kuliu_score if GameManager.ai_manager else 0
	
	if current_theme_node.has_method("update_positions"):
		current_theme_node.update_positions(GameManager.score, k_score, ku_score)
	elif current_theme_node.has_method("update_scores"):
		current_theme_node.update_scores(GameManager.score, k_score, ku_score)

func _on_game_finished(_summary: Dictionary) -> void:
	# 平順切換到結算畫面
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file("res://scenes/settlement.tscn")
