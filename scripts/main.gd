class_name Main extends Control

const IMG_EXTENSIONS = [
	"png",
	"jpg",
	"jpeg",
	"webp",
	"bmp",
]

@export var imageContainer: ImageContainer
@export var fileNameLabel: Label
@export var indexLabel: Label
@export var fileDialog: FileDialog

var photos: Array[PhotoData] = []
var index: int = 0

func _ready() -> void:
	disableControlFocus(self)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed:
		return
	
	if photos.size() < 1:
		return
	
	if event.keycode == KEY_TAB:
		if event.shift_pressed:
			index = (index - 1) % photos.size()
		else:
			index = (index + 1) % photos.size()
		
		showCurrentImage()

func _onNewSessionPressed() -> void:
	fileDialog.popup_centered_ratio()

func _onFileDialogDirSelected(dir: String) -> void:
	loadFolder(dir)

func loadFolder(folderPath: String) -> void:
	photos.clear()
	index = 0
	
	var dir := DirAccess.open(folderPath)
	
	if dir == null:
		return
	
	dir.list_dir_begin()
	
	var fileName: String = dir.get_next()
	
	while fileName != "":
		if not dir.current_is_dir() and isImage(fileName):
			photos.append(
				PhotoData.new(
					folderPath.path_join(fileName)
				)
			)
		
		fileName = dir.get_next()
	
	dir.list_dir_end()
	
	photos.sort_custom(func(a: PhotoData, b: PhotoData) -> bool:
		return a.path.naturalnocasecmp_to(b.path) < 0
	)
	
	showCurrentImage()

func isImage(fileName: String) -> bool:
	var extension: String = fileName.get_extension().to_lower()
	
	return ( extension in IMG_EXTENSIONS )

func showCurrentImage() -> void:
	if photos.is_empty():
		return
	
	var photo: PhotoData = photos[index]
	var image: Image = Image.load_from_file(photo.path)
	
	if image == null:
		return
	
	var texture: Texture2D = ImageTexture.create_from_image(image)
	imageContainer.setImage(texture)
	
	fileNameLabel.text = photo.path.get_file()
	indexLabel.text = str(index + 1) + "/" + str(photos.size())

func disableControlFocus(node: Node) -> void:
	if node is Control:
		node.focus_mode = Control.FOCUS_NONE
	
	for child in node.get_children():
		disableControlFocus(child)
