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
var images: Array[Image] = []
var projectName: String = String.num_uint64(
	int(Time.get_unix_time_from_system()), 16, true
)

func _ready() -> void:
	disableControlFocus(self)

func _input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed:
		return
	
	if photos.size() < 1:
		return
	
	if event.keycode == KEY_TAB:
		if event.shift_pressed:
			index = (index - 1) % photos.size()
		else:
			index = (index + 1) % photos.size()
		
		get_viewport().set_input_as_handled()
		showCurrentImage()

func _process(_delta: float) -> void:
	for i in images:
		threadReturnImage(i)
		images.erase(i)

func _onNewSessionPressed() -> void:
	fileDialog.popup_centered_ratio()

func _onFileDialogDirSelected(dir: String) -> void:
	loadFolder(dir)

func _workerImageTask() -> void:
	if photos.is_empty():
		return
	
	var photo: PhotoData = photos[index]
	var image: Image = Image.load_from_file(photo.path)
	
	images.append(image)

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
	WorkerThreadPool.add_task(_workerImageTask)
	
func threadReturnImage(image: Image) -> void:
	if image == null:
		return
	
	var texture: Texture2D = ImageTexture.create_from_image(image)
	imageContainer.setImage(texture)
	
	fileNameLabel.text = photos[index].path.get_file()
	indexLabel.text = str(index + 1) + "/" + str(photos.size())

func disableControlFocus(node: Node) -> void:
	if node is Control:
		if node.has_meta("ignoreDisableControlFocus"):
			if not node.get_meta("ignoreDisableControlFocus"):
				node.focus_mode = Control.FOCUS_NONE
		else:
			node.focus_mode = Control.FOCUS_NONE
	
	for child in node.get_children():
		disableControlFocus(child)


func _onProjectNameFieldTextChanged(newText: String) -> void:
	projectName = newText
