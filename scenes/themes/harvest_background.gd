extends Node2D

## HarvestBackground
## 繪製第 3 課〈豐收〉金黃色稻浪田野、暖陽天際與隨風搖曳的稻穗

var wind_time: float = 0.0

func _process(delta: float) -> void:
	wind_time += delta * 3.0
	queue_redraw()

func _draw() -> void:
	# 暖色朝霞/夕陽漸層天空
	draw_rect(Rect2(0, 0, 1152, 648), Color(0.98, 0.82, 0.58))
	
	# 溫煦大太陽
	draw_circle(Vector2(950, 150), 75, Color(1, 0.92, 0.65, 0.75))
	draw_circle(Vector2(950, 150), 95, Color(1, 0.95, 0.75, 0.35))
	
	# 遠山 (淡紫褐相間)
	var pts_mountain = PackedVector2Array([
		Vector2(0, 380), Vector2(200, 260), Vector2(450, 340),
		Vector2(750, 240), Vector2(1000, 320), Vector2(1152, 280),
		Vector2(1152, 500), Vector2(0, 500)
	])
	draw_colored_polygon(pts_mountain, Color(0.55, 0.48, 0.42))
	
	# 丘陵 (溫潤金綠)
	var pts_hills = PackedVector2Array([
		Vector2(0, 410), Vector2(300, 330), Vector2(650, 390),
		Vector2(920, 320), Vector2(1152, 380), Vector2(1152, 550),
		Vector2(0, 550)
	])
	draw_colored_polygon(pts_hills, Color(0.68, 0.62, 0.28))
	
	# 稻田基底 (肥沃棕黃土與金黃底)
	draw_rect(Rect2(0, 420, 1152, 228), Color(0.85, 0.68, 0.22))
	
	# 金黃稻浪：大量繪製隨風擺動的飽滿稻穗
	for x in range(0, 1160, 24):
		var sway = sin(wind_time + float(x) * 0.04) * 12.0
		var base_y = 480 + (x % 3) * 35
		var tip = Vector2(x + sway, base_y - 45)
		
		# 稻稈
		draw_line(Vector2(x, base_y), tip, Color(0.72, 0.58, 0.16), 2.5)
		# 飽滿低垂金黃稻穗 (3 顆金珠)
		draw_circle(tip, 5.0, Color(0.96, 0.85, 0.25))
		draw_circle(tip + Vector2(sway * 0.3, 5), 4.2, Color(0.92, 0.78, 0.2))
		draw_circle(tip + Vector2(sway * 0.6, 10), 3.5, Color(0.88, 0.72, 0.18))
