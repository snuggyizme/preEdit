@icon("res://assets/sprites/assorted/warning.png")
class_name WarningPopup extends PanelContainer

@export var time: float
@export var label: Label

func warn(warning: String):
	label.text = warning
	
	show()
	modulate.a = 1.0
	
	await get_tree().create_timer(time).timeout
	
	var tween := create_tween()
	tween.tween_property(
		self, "modulate:a", 0.0, 1.1
	)
	tween.tween_callback(
		hide
	)
