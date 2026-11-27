extends Node2D

## BasketVisual
## 竹編提籃，支援彈性壓縮與回彈 (Squash & Stretch)

func _draw() -> void:
	# 提籃主體 (深棕竹編梯形)
	var pts = PackedVector2Array([
		Vector2(-24, -14),
		Vector2(24, -14),
		Vector2(18, 18),
		Vector2(-18, 18)
	])
	draw_colored_polygon(pts, Color(0.76, 0.52, 0.26))
	draw_polyline(pts, Color(0.52, 0.34, 0.14), 2.5)
	
	# 竹編經緯格紋
	draw_line(Vector2(-14, -14), Vector2(-10, 18), Color(0.58, 0.38, 0.16), 1.5)
	draw_line(Vector2(0, -14), Vector2(0, 18), Color(0.58, 0.38, 0.16), 1.5)
	draw_line(Vector2(14, -14), Vector2(10, 18), Color(0.58, 0.38, 0.16), 1.5)
	draw_line(Vector2(-20, 2), Vector2(20, 2), Color(0.58, 0.38, 0.16), 1.5)
	
	# 籃口稻米沉甸感 (金黃光澤)
	draw_circle(Vector2(0, -14), 16, Color(0.96, 0.82, 0.28, 0.6))
