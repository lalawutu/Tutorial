extends Node2D

## HarvestBackground
## 繪製第 3 課〈豐收〉金黃色稻浪田野、暖陽天際與隨風搖曳的稻穗
## 自適應寬螢幕與不同視窗解析度，保證全畫面無黑邊、無未繪製色塊

var wind_time: float = 0.0

func _process(delta: float) -> void:
	wind_time += delta * 3.0
	queue_redraw()

func _draw() -> void:
	var view_size = get_viewport_rect().size
	var width = maxf(1600.0, view_size.x + 300.0)
	var height = maxf(720.0, view_size.y)
	var start_x = -150.0
	var end_x = width

	# 暖色朝霞/夕陽漸層天空 (填滿全螢幕與邊界延伸區)
	draw_rect(Rect2(start_x, 0, end_x - start_x, height), Color(0.98, 0.82, 0.58))
	
	# 溫煦大太陽 (依視窗比例置於右上偏中)
	var sun_x = clampf(end_x - 450.0, 950.0, end_x - 150.0)
	var sun_pos = Vector2(sun_x, 140.0)
	draw_circle(sun_pos, 75, Color(1, 0.92, 0.65, 0.75))
	draw_circle(sun_pos, 95, Color(1, 0.95, 0.75, 0.35))
	draw_circle(sun_pos, 120, Color(1, 0.96, 0.8, 0.18))
	
	# 遠山 (淡紫褐相間，動態跨越整片視野)
	var pts_mountain = PackedVector2Array([
		Vector2(start_x, 380),
		Vector2(start_x + 300, 260),
		Vector2(start_x + 600, 340),
		Vector2(start_x + 950, 230),
		Vector2(start_x + 1250, 320),
		Vector2(start_x + 1550, 250),
		Vector2(end_x, 290),
		Vector2(end_x, 520),
		Vector2(start_x, 520)
	])
	draw_colored_polygon(pts_mountain, Color(0.55, 0.48, 0.42))
	
	# 丘陵 (溫潤金綠，柔和起伏)
	var pts_hills = PackedVector2Array([
		Vector2(start_x, 410),
		Vector2(start_x + 350, 330),
		Vector2(start_x + 750, 390),
		Vector2(start_x + 1100, 310),
		Vector2(start_x + 1450, 380),
		Vector2(end_x, 330),
		Vector2(end_x, 560),
		Vector2(start_x, 560)
	])
	draw_colored_polygon(pts_hills, Color(0.68, 0.62, 0.28))
	
	# 稻田基底 (肥沃棕黃土與金黃底)
	draw_rect(Rect2(start_x, 420, end_x - start_x, height - 420), Color(0.85, 0.68, 0.22))
	
	# 金黃稻浪：隨風擺動的飽滿稻穗（跨越整個視野）
	for x in range(int(start_x), int(end_x) + 24, 22):
		var sway = sin(wind_time + float(x) * 0.04) * 12.0
		var base_y = 480 + (abs(x) % 3) * 35
		var tip = Vector2(x + sway, base_y - 45)
		
		# 稻稈
		draw_line(Vector2(x, base_y), tip, Color(0.72, 0.58, 0.16), 2.5)
		# 飽滿低垂金黃稻穗 (3 顆金珠)
		draw_circle(tip, 5.0, Color(0.96, 0.85, 0.25))
		draw_circle(tip + Vector2(sway * 0.3, 5), 4.2, Color(0.92, 0.78, 0.2))
		draw_circle(tip + Vector2(sway * 0.6, 10), 3.5, Color(0.88, 0.72, 0.18))
