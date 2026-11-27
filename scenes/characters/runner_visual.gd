extends Node2D

## RunnerVisual
## 程式化繪製幾何跑者：排灣族幾何菱形頭帶、運動背心、動態擺動四肢
## 隨時可由美術直接替換為 Sprite2D

var runner: Node2D

func _ready() -> void:
	runner = get_parent().get_parent()

func _draw() -> void:
	var t = 0.0
	if runner and "run_time" in runner:
		t = runner.run_time
		
	var leg_swing = sin(t) * 28.0
	var arm_swing = sin(t + PI) * 24.0
	
	# 影子
	draw_ellipse(Vector2(0, 52), 28, 8, Color(0, 0, 0, 0.25))
	
	# 後腳 (深色)
	draw_line(Vector2(4, 20), Vector2(4 + leg_swing * 0.8, 38), Color(0.2, 0.2, 0.25), 6.0)
	draw_line(Vector2(4 + leg_swing * 0.8, 38), Vector2(4 + leg_swing * 0.9 + 6, 50), Color(0.15, 0.15, 0.18), 5.0)
	
	# 後手
	draw_line(Vector2(0, 4), Vector2(-arm_swing * 0.8, 14), Color(0.85, 0.65, 0.5), 5.0)
	
	# 身體 / 運動背心
	var v_col = runner.vest_color if (runner and "vest_color" in runner) else Color(0.9, 0.22, 0.22)
	var a_col = runner.accent_color if (runner and "accent_color" in runner) else Color(0.9, 0.2, 0.2)
	var s_col = runner.shoe_color if (runner and "shoe_color" in runner) else Color(0.9, 0.9, 0.2)
	
	draw_circle(Vector2(0, 10), 16, v_col)
	draw_rect(Rect2(-12, 10, 24, 16), Color(0.15, 0.15, 0.18)) # 短褲
	
	# 前腳
	draw_line(Vector2(-4, 20), Vector2(-4 - leg_swing * 0.8, 38), Color(0.85, 0.65, 0.5), 6.0)
	draw_line(Vector2(-4 - leg_swing * 0.8, 38), Vector2(-4 - leg_swing * 0.9 + 8, 50), s_col, 5.0) # 跑鞋
	
	# 前手
	draw_line(Vector2(0, 4), Vector2(arm_swing * 0.8, 14), Color(0.95, 0.75, 0.58), 5.0)
	
	# 頭部 (膚色圓形)
	draw_circle(Vector2(0, -14), 14, Color(0.95, 0.75, 0.58))
	
	# 排灣族百步蛇紋幾何頭帶
	draw_rect(Rect2(-14, -20, 28, 7), Color(0.12, 0.12, 0.15))
	# 菱形小飾點
	draw_circle(Vector2(-7, -17), 2.0, Color(0.95, 0.95, 0.95))
	draw_circle(Vector2(0, -17), 2.5, a_col)
	draw_circle(Vector2(7, -17), 2.0, Color(0.95, 0.95, 0.95))
	
	# 堅毅眼神 (朝右奔跑)
	draw_circle(Vector2(5, -14), 2.5, Color(0.1, 0.1, 0.1))
	draw_circle(Vector2(6, -15), 0.8, Color(1, 1, 1))
