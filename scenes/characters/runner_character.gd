extends Node2D

## RunnerCharacter
## 獨立角色節點：程式繪製幾何跑者，支援自訂配色、名稱標籤、步頻動畫、衝刺（Turbo）突進與答錯停頓

@export var character_name: String = "你"
@export var vest_color: Color = Color(0.9, 0.22, 0.22)
@export var accent_color: Color = Color(0.9, 0.2, 0.2)
@export var shoe_color: Color = Color(0.9, 0.9, 0.2)

@onready var dust_particles: GPUParticles2D = $DustParticles
@onready var body_root: Node2D = $BodyRoot
@onready var visual_art: Node2D = $BodyRoot/VisualArt
@onready var name_label: Label = $NameTag/Label
@onready var name_tag: Node2D = $NameTag

var is_running: bool = true
var run_time: float = 0.0
var base_run_frequency: float = 8.0
var current_frequency_multiplier: float = 1.0

var original_position: Vector2 = Vector2.ZERO
var lead_offset_x: float = 0.0
var is_in_turbo: bool = false

func _ready() -> void:
	original_position = position
	if name_label:
		name_label.text = character_name
	visual_art.queue_redraw()

func set_character_profile(c_name: String, v_col: Color, a_col: Color, s_col: Color) -> void:
	character_name = c_name
	vest_color = v_col
	accent_color = a_col
	shoe_color = s_col
	if name_label:
		name_label.text = character_name
	visual_art.queue_redraw()

func _process(delta: float) -> void:
	if not is_running:
		return
		
	run_time += delta * base_run_frequency * current_frequency_multiplier
	
	# 奔跑彈跳與擺動手感
	var bounce = -abs(sin(run_time)) * 10.0
	var lean = sin(run_time * 0.5) * 0.08
	
	if is_in_turbo:
		lean += 0.25 # 衝刺時強烈前傾
		bounce *= 0.6
		
	body_root.position.y = bounce
	body_root.rotation = lean
	
	# 名稱標籤隨跑步輕微起伏
	if name_tag:
		name_tag.position.y = -36.0 + bounce * 0.4
	
	visual_art.queue_redraw()

## 即時調整領先/落後相對位置（±50px）
func set_relative_lead(offset_x: float) -> void:
	lead_offset_x = clampf(offset_x, -50.0, 60.0)
	var target_base_x = original_position.x + lead_offset_x
	var tween = create_tween()
	tween.tween_property(self, "position:x", target_base_x, 0.4).set_trans(Tween.TRANS_SINE)

## 觸發衝刺 Turbo 突進
func trigger_turbo() -> void:
	is_in_turbo = true
	current_frequency_multiplier = 2.2
	dust_particles.emitting = true
	dust_particles.amount_ratio = 1.0
	
	var current_base = original_position.x + lead_offset_x
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "position:x", current_base + 180.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2(1.15, 0.9), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	await tween.finished
	
	var return_tween = create_tween().set_parallel(true)
	return_tween.tween_property(self, "position:x", current_base, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return_tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.35)
	
	await return_tween.finished
	is_in_turbo = false
	current_frequency_multiplier = 1.0

## 答錯時溫和停頓與猶豫回饋
func trigger_stumble() -> void:
	var current_base = original_position.x + lead_offset_x
	var tween = create_tween()
	tween.tween_property(body_root, "rotation", -0.15, 0.15).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position:x", current_base - 20.0, 0.15)
	current_frequency_multiplier = 0.3
	
	await tween.finished
	
	var recover_tween = create_tween().set_parallel(true)
	recover_tween.tween_property(body_root, "rotation", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	recover_tween.tween_property(self, "position:x", current_base, 0.3)
	await recover_tween.finished
	current_frequency_multiplier = 1.0
