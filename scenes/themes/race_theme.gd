extends Node2D

## RaceTheme (第 2 課 賽跑動態場景)
## 管理三跑道（Kapi、你、Kuliu）、橫向視差滾動、各自 Turbo 衝刺加速與即時超車動態

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var layer_mountains: ParallaxLayer = $ParallaxBackground/MountainsLayer
@onready var layer_clouds: ParallaxLayer = $ParallaxBackground/CloudsLayer
@onready var layer_track: ParallaxLayer = $ParallaxBackground/TrackLayer

@onready var runner_kapi: Node2D = $RunnerKapi
@onready var runner_player: Node2D = $RunnerPlayer
@onready var runner_kuliu: Node2D = $RunnerKuliu
@onready var speed_lines_particles: GPUParticles2D = $SpeedLinesParticles

var base_scroll_speed: float = 200.0
var current_scroll_speed: float = 200.0
var is_active: bool = true

func _ready() -> void:
	parallax_bg.scroll_offset = Vector2.ZERO
	
	# 設定三跑道選手配色與名稱
	runner_kapi.set_character_profile(
		"Kapi",
		Color(0.18, 0.65, 0.78), # 青藍背心
		Color(0.25, 0.9, 0.95),  # 亮藍頭帶飾點
		Color(0.9, 0.95, 1.0)
	)
	
	runner_player.set_character_profile(
		"你",
		Color(0.9, 0.22, 0.22),  # 熱血紅背心
		Color(0.95, 0.85, 0.2),  # 金黃頭帶飾點
		Color(0.9, 0.9, 0.2)
	)
	
	runner_kuliu.set_character_profile(
		"Kuliu",
		Color(0.55, 0.25, 0.75), # 深紫背心
		Color(0.95, 0.8, 0.2),   # 尊爵金頭帶飾點
		Color(0.95, 0.55, 0.2)
	)

func _process(delta: float) -> void:
	if not is_active:
		return
	parallax_bg.scroll_offset.x -= current_scroll_speed * delta

## 玩家答對時觸發強烈 Turbo 衝刺
func trigger_turbo() -> void:
	AudioManager.play_turbo()
	runner_player.trigger_turbo()
	
	speed_lines_particles.emitting = true
	speed_lines_particles.restart()
	
	var tween = create_tween()
	tween.tween_property(self, "current_scroll_speed", 1100.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "current_scroll_speed", base_scroll_speed, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## 玩家答錯時停頓
func trigger_stumble() -> void:
	runner_player.trigger_stumble()
	var tween = create_tween()
	tween.tween_property(self, "current_scroll_speed", 60.0, 0.15)
	tween.tween_property(self, "current_scroll_speed", base_scroll_speed, 0.3)

## 電腦對手答對時觸發衝刺
func trigger_ai_turbo(ai_name: String) -> void:
	if ai_name == "Kapi":
		runner_kapi.trigger_turbo()
	elif ai_name == "Kuliu":
		runner_kuliu.trigger_turbo()

## 電腦對手答錯時停頓
func trigger_ai_stumble(ai_name: String) -> void:
	if ai_name == "Kapi":
		runner_kapi.trigger_stumble()
	elif ai_name == "Kuliu":
		runner_kuliu.trigger_stumble()

## 根據即時總分更新三名選手的相對領先／落後動態位置
func update_positions(player_score: int, kapi_score: int, kuliu_score: int) -> void:
	var avg = float(player_score + kapi_score + kuliu_score) / 3.0
	runner_player.set_relative_lead((player_score - avg) * 0.12)
	runner_kapi.set_relative_lead((kapi_score - avg) * 0.12)
	runner_kuliu.set_relative_lead((kuliu_score - avg) * 0.12)
