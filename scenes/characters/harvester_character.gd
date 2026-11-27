extends Node2D

## HarvesterCharacter
## 獨立農夫角色節點：支援自訂服飾、頭頂名稱與即時收割分數、竹籃彈跳與金光特效

@export var character_name: String = "你"
@export var robe_color: Color = Color(0.18, 0.28, 0.42)
@export var sash_color: Color = Color(0.88, 0.45, 0.15)

@onready var body_root: Node2D = $BodyRoot
@onready var basket: Node2D = $Basket
@onready var sparkle_particles: GPUParticles2D = $Basket/SparkleParticles
@onready var name_label: Label = $NameTag/HBox/Label
@onready var score_label: Label = $NameTag/HBox/ScoreLabel

var current_score: int = 0

func _ready() -> void:
	if name_label:
		name_label.text = character_name
	_update_tag()

func set_character_profile(c_name: String, r_col: Color, s_col: Color) -> void:
	character_name = c_name
	robe_color = r_col
	sash_color = s_col
	if name_label:
		name_label.text = character_name
	_update_tag()
	$BodyRoot/VisualArt.queue_redraw()

func update_score(new_score: int) -> void:
	current_score = new_score
	_update_tag()
	
	# 分數更新微縮放
	if score_label:
		var tween = create_tween()
		tween.tween_property(score_label, "scale", Vector2(1.2, 1.2), 0.1)
		tween.tween_property(score_label, "scale", Vector2.ONE, 0.1)

func _update_tag() -> void:
	if name_label:
		name_label.text = character_name
	if score_label:
		score_label.text = "%d分" % current_score

## 當稻穗飛入竹籃時觸發彈跳與金光特效
func receive_harvest() -> void:
	# 竹籃彈力形變 (Squash & Stretch)
	var tween = create_tween()
	tween.tween_property(basket, "scale", Vector2(1.4, 0.65), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(basket, "scale", Vector2(0.85, 1.25), 0.15).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(basket, "scale", Vector2(1.0, 1.0), 0.25).set_trans(Tween.TRANS_SINE)
	
	# 人物歡欣微跳
	var char_tween = create_tween()
	char_tween.tween_property(body_root, "position:y", -14.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	char_tween.tween_property(body_root, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	
	# 金光粒子爆散
	sparkle_particles.restart()
	sparkle_particles.emitting = true

## 答錯時溫和抓頭疑惑回饋
func trigger_stumble() -> void:
	var tween = create_tween()
	tween.tween_property(body_root, "rotation", 0.12, 0.15)
	tween.tween_property(body_root, "rotation", -0.08, 0.15)
	tween.tween_property(body_root, "rotation", 0.0, 0.2)
