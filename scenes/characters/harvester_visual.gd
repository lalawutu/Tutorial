extends Node2D

## HarvesterVisual
## 程式化繪製幾何農夫：草帽/頭巾、工作服裝、雙手捧持竹編背簍
## 隨時可由美術直接替換為自製 Sprite2D 插畫

var time_elapsed: float = 0.0
var harvester: Node2D

func _ready() -> void:
	harvester = get_parent().get_parent()

func _process(delta: float) -> void:
	time_elapsed += delta * 2.5
	queue_redraw()

func _draw() -> void:
	var breath = sin(time_elapsed) * 2.0
	var r_col = harvester.robe_color if (harvester and "robe_color" in harvester) else Color(0.18, 0.28, 0.42)
	var s_col = harvester.sash_color if (harvester and "sash_color" in harvester) else Color(0.88, 0.45, 0.15)
	
	# 影子
	draw_ellipse(Vector2(0, 52), 32, 9, Color(0, 0, 0, 0.22))
	
	# 雙腿
	draw_line(Vector2(-8, 22), Vector2(-10, 50), Color(0.2, 0.25, 0.3), 7.0)
	draw_line(Vector2(8, 22), Vector2(10, 50), Color(0.2, 0.25, 0.3), 7.0)
	# 工作鞋
	draw_circle(Vector2(-11, 51), 4.5, Color(0.15, 0.15, 0.15))
	draw_circle(Vector2(11, 51), 4.5, Color(0.15, 0.15, 0.15))
	
	# 身體 / 傳統農耕服
	draw_rect(Rect2(-16, 2 + breath * 0.5, 32, 24), r_col)
	# 肚前繫帶
	draw_rect(Rect2(-16, 16 + breath * 0.5, 32, 4), s_col)
	
	# 手臂 (捧著竹籃)
	draw_line(Vector2(-14, 8 + breath), Vector2(-22, 20 + breath), Color(0.95, 0.75, 0.58), 5.5)
	draw_line(Vector2(14, 8 + breath), Vector2(22, 20 + breath), Color(0.95, 0.75, 0.58), 5.5)
	
	# 頭部 (圓形膚色)
	draw_circle(Vector2(0, -14 + breath * 0.7), 15, Color(0.95, 0.75, 0.58))
	
	# 臉部 (親切笑容、瞇瞇眼)
	draw_arc(Vector2(-5, -14 + breath * 0.7), 3.0, PI, TAU, 8, Color(0.1, 0.1, 0.1), 1.8)
	draw_arc(Vector2(5, -14 + breath * 0.7), 3.0, PI, TAU, 8, Color(0.1, 0.1, 0.1), 1.8)
	draw_arc(Vector2(0, -9 + breath * 0.7), 4.0, 0, PI, 8, Color(0.8, 0.2, 0.2), 2.0)
	
	# 排灣族編織草帽 (金色竹編斗笠)
	var hat_pts = PackedVector2Array([
		Vector2(0, -38 + breath * 0.7),
		Vector2(32, -18 + breath * 0.7),
		Vector2(-32, -18 + breath * 0.7)
	])
	draw_colored_polygon(hat_pts, Color(0.88, 0.72, 0.38))
	draw_polyline(hat_pts, Color(0.72, 0.55, 0.22), 2.0)
