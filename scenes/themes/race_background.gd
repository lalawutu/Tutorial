extends Node2D

## RaceBackground
## 繪製賽跑橫向捲動層次：大武山山巒遠景、白雲、運動場跑道紅土與白色跑道線

@export var layer_type: String = "track" # "mountains", "clouds", "track"

func _draw() -> void:
	match layer_type:
		"sky":
			# 天空漸層底色
			draw_rect(Rect2(0, 0, 1400, 648), Color(0.45, 0.72, 0.95))
			
		"mountains":
			# 遠方大武山巒層次 (青綠漸變)
			var pts1 = PackedVector2Array([
				Vector2(0, 360), Vector2(180, 220), Vector2(360, 310),
				Vector2(550, 190), Vector2(760, 290), Vector2(980, 180),
				Vector2(1180, 280), Vector2(1400, 220), Vector2(1400, 520),
				Vector2(0, 520)
			])
			draw_colored_polygon(pts1, Color(0.32, 0.52, 0.46))
			
			# 近山 (翠綠)
			var pts2 = PackedVector2Array([
				Vector2(0, 380), Vector2(240, 290), Vector2(460, 360),
				Vector2(700, 270), Vector2(920, 350), Vector2(1200, 280),
				Vector2(1400, 340), Vector2(1400, 520), Vector2(0, 520)
			])
			draw_colored_polygon(pts2, Color(0.24, 0.44, 0.36))
			
		"clouds":
			# 蓬鬆漂浮白雲
			_draw_cloud(Vector2(200, 120), 45)
			_draw_cloud(Vector2(620, 90), 55)
			_draw_cloud(Vector2(1050, 140), 40)
			
		"track":
			# 運動場草皮邊緣
			draw_rect(Rect2(0, 420, 1400, 40), Color(0.35, 0.65, 0.3))
			# PU 跑道紅磚色
			draw_rect(Rect2(0, 460, 1400, 188), Color(0.78, 0.32, 0.25))
			# 白色跑道分隔線
			for i in range(0, 1400, 100):
				draw_rect(Rect2(i, 510, 55, 6), Color(1, 1, 1, 0.9))
				draw_rect(Rect2(i + 30, 560, 55, 6), Color(1, 1, 1, 0.9))
				draw_rect(Rect2(i, 610, 55, 6), Color(1, 1, 1, 0.9))
			# 跑道頂部白邊
			draw_rect(Rect2(0, 458, 1400, 4), Color(1, 1, 1, 0.95))

func _draw_cloud(center: Vector2, r: float) -> void:
	var col = Color(1, 1, 1, 0.85)
	draw_circle(center, r, col)
	draw_circle(center + Vector2(r * 0.7, 0), r * 0.8, col)
	draw_circle(center - Vector2(r * 0.7, 0), r * 0.75, col)
	draw_circle(center + Vector2(r * 0.3, -r * 0.4), r * 0.7, col)
