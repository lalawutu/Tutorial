extends Control

## HUD
## 頂部計時條、動態 Combo 連擊計數器（隨連擊提高華麗特效）、分數與進度顯示

@onready var timer_bar: ProgressBar = $TopBar/TimerBar
@onready var progress_label: Label = $TopBar/ProgressLabel
@onready var score_label: Label = $TopBar/ScoreLabel
@onready var combo_container: Control = $TopBar/ComboContainer
@onready var combo_label: Label = $TopBar/ComboContainer/ComboLabel
@onready var combo_badge: Label = $TopBar/ComboContainer/ComboBadge
@onready var lesson_tag: Label = $TopBar/LessonTag

var display_score: int = 0
var target_score: int = 0

func _ready() -> void:
	GameManager.question_started.connect(_on_question_started)
	GameManager.question_answered_correct.connect(_on_question_answered_correct)
	GameManager.combo_updated.connect(_on_combo_updated)
	GameManager.timer_updated.connect(_on_timer_updated)
	
	combo_container.modulate.a = 0.0
	combo_container.scale = Vector2.ONE
	
	var lesson_name = "第2課〈賽跑〉" if GameManager.current_lesson_id == "lesson_2" else "第3課〈豐收〉"
	lesson_tag.text = lesson_name

func _process(delta: float) -> void:
	if display_score < target_score:
		var step = maxi(1, int((target_score - display_score) * delta * 12.0))
		display_score = mini(target_score, display_score + step)
		score_label.text = "分數: %d" % display_score

func _on_question_started(_q_data: Dictionary, current_idx: int, total_count: int) -> void:
	progress_label.text = "題目 %d / %d" % [current_idx, total_count]
	var lesson_name = "第2課〈賽跑〉" if GameManager.current_lesson_id == "lesson_2" else "第3課〈豐收〉"
	lesson_tag.text = lesson_name

func _on_question_answered_correct(earned: int, _combo: int, _first_try: bool) -> void:
	target_score = GameManager.score
	
	# 分數微震效果
	var tween = create_tween()
	tween.tween_property(score_label, "scale", Vector2(1.2, 1.2), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(score_label, "scale", Vector2(1.0, 1.0), 0.15).set_trans(Tween.TRANS_SINE)

func _on_combo_updated(new_combo: int) -> void:
	if new_combo >= 2:
		combo_container.modulate.a = 1.0
		combo_label.text = "%d COMBO!" % new_combo
		
		# 隨 Combo 提升調整稱號與視覺震撼度
		if new_combo >= 8:
			combo_badge.text = "🔥 無可阻擋！"
			combo_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.15))
		elif new_combo >= 5:
			combo_badge.text = "⚡ 極速神準！"
			combo_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		else:
			combo_badge.text = "連擊發動！"
			combo_label.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
			
		# 動態彈跳縮放 (Punch Scale)
		combo_container.pivot_offset = combo_container.size * 0.5
		var tween = create_tween()
		tween.tween_property(combo_container, "scale", Vector2(1.35, 1.35), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(combo_container, "scale", Vector2(1.0, 1.0), 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	else:
		# Combo 中斷淡出
		var fade = create_tween()
		fade.tween_property(combo_container, "modulate:a", 0.0, 0.25)

func _on_timer_updated(remaining: float, max_time: float) -> void:
	var ratio = remaining / max_time
	timer_bar.value = ratio * 100.0
	
	# 計時條漸層色 (綠 -> 黃 -> 橘紅)
	var fill_style = timer_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill_style:
		if ratio > 0.5:
			fill_style.bg_color = Color(0.3, 0.85, 0.45)
		elif ratio > 0.25:
			fill_style.bg_color = Color(0.95, 0.8, 0.25)
		else:
			fill_style.bg_color = Color(0.95, 0.35, 0.25)
