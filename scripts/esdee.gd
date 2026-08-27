class_name Esdee extends TextureButton

@export var scaleBoost: Vector2

func _onPressed() -> void:
	offset_transform_scale = scaleBoost * randf_range(0.8, 1.2)
	
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(
		self, "offset_transform_scale", Vector2.ONE, 0.07
	)
