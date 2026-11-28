extends Node2D

## HarvestTheme (第 3 課 豐收動態場景)
## 管理三農夫（Kapi、你、Kuliu）、各自即時收割數/分數、採收光弧與拋物線飛米

@onready var harvester_kapi: Node2D = $HarvesterKapi
@onready var harvester_player: Node2D = $HarvesterPlayer
@onready var harvester_kuliu: Node2D = $HarvesterKuliu

@onready var slash_line: Line2D = $SickleSlash
@onready var flying_container: Node2D = $FlyingRiceContainer

func _ready() -> void:
	slash_line.modulate.a = 0.0
	
	# 設定三農夫配色與名稱
	harvester_kapi.set_character_profile(
		"Kapi",
		Color(0.15, 0.45, 0.55), # 藍綠布袍
		Color(0.95, 0.8, 0.2)
	)
	
	harvester_player.set_character_profile(
		"你",
		Color(0.18, 0.28, 0.42), # 經典深藍布袍
		Color(0.88, 0.45, 0.15)
	)
	
	harvester_kuliu.set_character_profile(
		"Kuliu",
		Color(0.2, 0.45, 0.25),  # 翠綠布袍
		Color(0.85, 0.25, 0.25)
	)

## 玩家答對時觸發揮刀收割與稻穗入籃
func trigger_harvest() -> void:
	AudioManager.play_harvest()
	_play_slash_animation()
	_spawn_flying_rice_to(harvester_player)

## 玩家答錯時停頓
func trigger_stumble() -> void:
	harvester_player.trigger_stumble()

## 電腦對手答對時觸發稻穗飛入其竹籃
func trigger_ai_harvest(ai_name: String) -> void:
	var target_harvester: Node2D = null
	if ai_name == "Kapi":
		target_harvester = harvester_kapi
	elif ai_name == "Kuliu":
		target_harvester = harvester_kuliu
		
	if target_harvester:
		_spawn_flying_rice_to(target_harvester)

## 電腦對手答錯時停頓
func trigger_ai_stumble(ai_name: String) -> void:
	if ai_name == "Kapi":
		harvester_kapi.trigger_stumble()
	elif ai_name == "Kuliu":
		harvester_kuliu.trigger_stumble()

## 更新三位農夫頭頂的即時收割分數
func update_scores(player_score: int, kapi_score: int, kuliu_score: int) -> void:
	harvester_player.update_score(player_score)
	harvester_kapi.update_score(kapi_score)
	harvester_kuliu.update_score(kuliu_score)

func _play_slash_animation() -> void:
	slash_line.clear_points()
	var center_x = harvester_player.position.x
	for i in range(16):
		var t = float(i) / 15.0
		var x = lerpf(center_x + 180.0, center_x - 180.0, t)
		var y = 470.0 + sin(t * PI) * -80.0
		slash_line.add_point(Vector2(x, y))
		
	slash_line.modulate = Color(1.3, 1.2, 0.6, 1.0)
	var tween = create_tween()
	tween.tween_property(slash_line, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _spawn_flying_rice_to(target_char: Node2D) -> void:
	var rice = Node2D.new()
	flying_container.add_child(rice)
	
	var rice_art = Node2D.new()
	rice.add_child(rice_art)
	rice_art.draw.connect(func():
		for k in range(5):
			rice_art.draw_circle(Vector2(k * 5 - 10, sin(k) * 4), 4.5, Color(0.98, 0.88, 0.28))
	)
	rice_art.queue_redraw()
	
	var target_pos = target_char.global_position
	var p0 = Vector2(target_pos.x + randf_range(-60.0, 60.0), randf_range(520.0, 560.0))
	var p2 = target_pos + Vector2(0, 10)
	var p1 = Vector2((p0.x + p2.x) * 0.5, 340.0) # 拋物線頂點
	
	rice.global_position = p0
	
	var duration = 0.5
	var tween = create_tween()
	tween.tween_method(func(progress: float):
		var t = progress
		var pos = (1.0 - t) * (1.0 - t) * p0 + 2.0 * (1.0 - t) * t * p1 + t * t * p2
		rice.global_position = pos
		rice.rotation = t * TAU * 1.5
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	await tween.finished
	rice.queue_free()
	target_char.receive_harvest()
