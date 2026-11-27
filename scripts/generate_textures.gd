extends SceneTree

func _init():
	DirAccess.make_dir_recursive_absolute("res://assets/textures")
	
	# 1. Circle particle
	var img = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var dist = Vector2(x - 15.5, y - 15.5).length()
			var a = clampf(1.0 - (dist / 15.5), 0.0, 1.0)
			a = a * a
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.save_png("res://assets/textures/circle_particle.png")
	
	# 2. Spark particle
	var spark = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var nx = absf((x - 15.5) / 15.5)
			var ny = absf((y - 15.5) / 15.5)
			var val = clampf(1.0 - (pow(nx, 0.5) + pow(ny, 0.5)), 0.0, 1.0)
			spark.set_pixel(x, y, Color(1, 1, 1, val))
	spark.save_png("res://assets/textures/spark_particle.png")
	
	print("Particles generated successfully!")
	quit()
