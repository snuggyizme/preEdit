class_name FPSCounter extends Label

func _process(_delta: float) -> void:
	text = "FPS: " + str(Engine.get_frames_per_second())
	text += "   Mem: "
	text += str(
		snappedf(Performance.get_monitor(
			Performance.MEMORY_STATIC_MAX) / 1048576, 0.5
		)
	).rstrip(".0")
	text += "MB"
