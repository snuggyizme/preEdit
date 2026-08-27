class_name ImageContainer extends Control

const godotBorb: Texture2D = preload("res://icon.svg")

@export var textureRect: TextureRect
@export var minZoom: float = 0.1
@export var maxZoom: float = 10.0
@export var zoomStep: float = 1.1

var zoom: float = 1.0
var imgOffset := Vector2.ZERO
var panning := false

func _ready() -> void:
	setImage.call_deferred(godotBorb)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				zoomAtMouse(zoom * zoomStep)
		
			MOUSE_BUTTON_WHEEL_DOWN:
				zoomAtMouse(zoom / zoomStep)
		
			MOUSE_BUTTON_MIDDLE:
				panning = event.pressed
				accept_event()

	elif event is InputEventMouseMotion and panning:
		imgOffset += event.relative
		updateImageTransform()
		accept_event()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("resetPos"):
		fitImage()

func zoomAtMouse(newZoom: float) -> void:
	newZoom = clampf(newZoom, minZoom, maxZoom)
	
	var mousePos := get_local_mouse_position()
	var imgPos := (mousePos - imgOffset) / zoom
	
	zoom = newZoom
	imgOffset = mousePos - imgPos * zoom
	
	updateImageTransform()

func updateImageTransform() -> void:
	textureRect.position = imgOffset
	textureRect.size = textureRect.texture.get_size() * zoom

func setImage(texture: Texture2D) -> void:
	textureRect.texture = texture
	fitImage()

func fitImage() -> void:
	if textureRect.texture == null:
		return
	
	var imageSize: Vector2 = textureRect.texture.get_size()
	var containerSize: Vector2 = size
	
	zoom = minf(
		containerSize.x / imageSize.x,
		containerSize.y / imageSize.y,
	)
	
	imgOffset = (containerSize - imageSize * zoom) / 2.0
	updateImageTransform()
