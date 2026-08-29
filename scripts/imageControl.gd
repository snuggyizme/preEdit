class_name ImageContainer extends Control

const GODOT_BORB: Texture2D = preload("res://icon.svg")
const NOTHING: Texture2D = preload("res://assets/sprites/assorted/nothing.png")

@export var textureRect: TextureRect
@export var minZoom: float = 0.1
@export var maxZoom: float = 10.0
@export var zoomStep: float = 1.1
@export var colourLabel: Label
@export var colourLabelPetRect: ColorRect
@export var sizeLabel: Label

var zoom: float = 1.0
var imgOffset := Vector2.ZERO
var panning := false
var currentImage: Image
var rotationDegrees: float = 0.0:
	set(x):
		textureRect.rotation_degrees = x
		rotationDegrees = x

func _ready() -> void:
	setImage.call_deferred(NOTHING)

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
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	
	if event.is_action_pressed("resetPos"):
		fitImage()
	elif event.is_action_pressed("rotate"):
		rotateImage()

func _physics_process(_delta: float) -> void:
	if currentImage == null:
		return
	
	if textureRect.get_rect().has_point(get_global_mouse_position()):
		var mousePos: Vector2 = textureRect.get_local_mouse_position()
		
		var imgSize := Vector2(currentImage.get_width(), currentImage.get_height())
		var rectScale: Vector2 = imgSize / textureRect.size
		var rectPixel := Vector2i(rectScale * mousePos)
		rectPixel = rectPixel.clamp(Vector2.ZERO, imgSize - Vector2.ONE)
		
		var colour: Color = currentImage.get_pixelv(rectPixel)
		
		colourLabel.text = colour.to_html(false)
		
		colourLabel.add_theme_color_override("font_color", colour)
		colourLabelPetRect.color = colour

func zoomAtMouse(newZoom: float) -> void:
	newZoom = clampf(newZoom, minZoom, maxZoom)
	
	var mousePos := get_local_mouse_position()
	var imgPos := (mousePos - imgOffset) / zoom
	
	zoom = newZoom
	imgOffset = mousePos - imgPos * zoom
	
	updateImageTransform()

func updateImageTransform() -> void:
	var displayedSize := textureRect.texture.get_size() * zoom
	
	textureRect.size = displayedSize
	textureRect.pivot_offset = displayedSize / 2.0
	
	textureRect.position = imgOffset
	textureRect.rotation_degrees = rotationDegrees

func setImage(texture: Texture2D) -> void:
	textureRect.texture = texture
	currentImage =  texture.get_image()
	fitImage()
	
	var texSize = texture.get_size()
	sizeLabel.text = (
		si(int(texSize.x)) + ":" +
		si(int(texSize.y)) + "   ( " +
		si(int(texSize.x * texSize.y)) + " )"
	)

func si(i: int) -> String: # si = stringInt
	return str(i).rstrip(".0")

func fitImage() -> void:
	if textureRect.texture == null:
		return
	
	var imageSize: Vector2 = textureRect.texture.get_size()
	var rotatedSize := imageSize
	
	if rotationDegrees != 0.0:
		rotatedSize = Vector2(imageSize.y, imageSize.x)
	
	var containerSize := size
	
	zoom = minf(
		containerSize.x / rotatedSize.x,
		containerSize.y / rotatedSize.y
	)
	
	var displayedSize := imageSize * zoom
	var displayedRotatedSize := rotatedSize * zoom
	
	textureRect.pivot_offset = displayedSize / 2.0
	
	imgOffset = (containerSize - displayedRotatedSize) / 2.0
	
	textureRect.position = imgOffset + (displayedRotatedSize - displayedSize) / 2.0
	
	updateImageTransform()

func rotateImage() -> void:
	rotationDegrees = -90.0 if rotationDegrees == 0.0 else 0.0
	textureRect.rotation = rotationDegrees
	fitImage()
