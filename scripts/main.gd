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
@export var tagButtonDelete: Button
@export var tagButtonDeleteHard: Button
@export var tagButtonKeep: Button
@export var tagButtonExport: Button
@export var tagButtonExportHard: Button
@export var projectNameField: LineEdit
@export var groupField: LineEdit

var photos: Array[PhotoData] = []
var index: int = 0
var images: Array[Image] = []
var projectName: String = String.num_uint64(
	int(Time.get_unix_time_from_system()), 16, true
)
var projectOpen: bool = false
var lastProjectOpen: bool = false
var neverSetNameBefore: bool = true
var groups: Array[String] = []

func _ready() -> void:
	disableControlFocus(self)

func _input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed:
		return
	
	if photos.size() < 1:
		return
	
	if not projectOpen:
		return
	
	if event.keycode == KEY_TAB:
		if event.shift_pressed:
			index = posmod(index - 1, photos.size())
		else:
			index = posmod(index + 1, photos.size())
		
		get_viewport().set_input_as_handled()
		showCurrentImage()
	
func _unhandled_key_input(event: InputEvent) -> void:
	if photos.size() < 1:
		return
	
	if not projectOpen:
		return
	
	# Keybinds for tags
	if event.is_action_pressed("setDelete"):
		_onSetTagDelete()
	elif event.is_action_pressed("setHardDelete"):
		_onSetTagDeleteSrc()
	elif event.is_action_pressed("setKeep"):
		_onSetTagKeep()
	elif event.is_action_pressed("setExport"):
		_onSetTagExport()
	elif event.is_action_pressed("setHardExport"):
		_onSetTagExportDeleteSrc()
	
	# Keybinds for groups
	elif event.is_action_pressed("groupNew"):
		groupField.grab_focus()
	elif event.is_action_pressed("groupBack"):
		groupBack()
	elif event.is_action_pressed("groupForward"):
		groupForward()

func _process(_delta: float) -> void:
	for i in images:
		threadReturnImage(i)
		images.erase(i)
	
	if not projectOpen:
		blockTagButtons()
		
	elif not lastProjectOpen:
		await get_tree().physics_frame
		_onSetTagKeep()
	
	groupField.editable = projectOpen
	projectNameField.editable = projectOpen
	
	lastProjectOpen = projectOpen

func _onNewSessionPressed() -> void:
	fileDialog.popup_centered_ratio()

func _onFileDialogDirSelected(dir: String) -> void:
	loadFolder(dir)
	projectOpen = true

func _onProjectNameFieldTextChanged(newText: String) -> void:
	projectName = newText

func _onSetTagDelete() -> void:
	resetTagButtons()
	tagButtonDelete.disabled = true
	photos[index].deposition = PhotoData.Deposition.DELETE_MEM

func _onSetTagDeleteSrc() -> void:
	resetTagButtons()
	tagButtonDeleteHard.disabled = true
	photos[index].deposition = PhotoData.Deposition.DELETE_SRC

func _onSetTagKeep() -> void:
	resetTagButtons()
	tagButtonKeep.disabled = true
	photos[index].deposition = PhotoData.Deposition.NONE

func _onSetTagExport() -> void:
	resetTagButtons()
	tagButtonExport.disabled = true
	photos[index].deposition = PhotoData.Deposition.DELETE_MEM_EXPORT

func _onSetTagExportDeleteSrc() -> void:
	resetTagButtons()
	tagButtonExportHard.disabled = true
	photos[index].deposition = PhotoData.Deposition.DELETE_SRC_EXPORT

func _onProjectNameFieldEditingToggled(toggledOn: bool) -> void:
	if toggledOn and neverSetNameBefore:
		neverSetNameBefore = false
		projectNameField.text = projectName

func _onGroupSubmitted(newText: String) -> void:
	if newText.is_empty():
		return
	
	if newText not in groups:
		groups.append(newText)
	
	photos[index].group = newText

func resetTagButtons() -> void:
	tagButtonDelete.disabled = false
	tagButtonDeleteHard.disabled = false
	tagButtonKeep.disabled = false
	tagButtonExport.disabled = false
	tagButtonExportHard.disabled = false

func blockTagButtons() -> void:
	tagButtonDelete.disabled = true
	tagButtonDeleteHard.disabled = true
	tagButtonKeep.disabled = true
	tagButtonExport.disabled = true
	tagButtonExportHard.disabled = true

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
	
	correctDisabling()
	groupField.text = photos[index].group

func correctDisabling() -> void:
	resetTagButtons()
	match photos[index].deposition:
		PhotoData.Deposition.NONE:
			tagButtonKeep.disabled = true
		PhotoData.Deposition.DELETE_MEM:
			tagButtonDelete.disabled = true
		PhotoData.Deposition.DELETE_SRC:
			tagButtonDeleteHard.disabled = true
		PhotoData.Deposition.DELETE_MEM_EXPORT:
			tagButtonExport.disabled = true
		PhotoData.Deposition.DELETE_SRC_EXPORT:
			tagButtonExportHard.disabled = true

func disableControlFocus(node: Node) -> void:
	if node is Control:
		if node.has_meta("ignoreDisableControlFocus"):
			if not node.get_meta("ignoreDisableControlFocus"):
				node.focus_mode = Control.FOCUS_NONE
		else:
			node.focus_mode = Control.FOCUS_NONE
	
	for child in node.get_children():
		disableControlFocus(child)

func groupBack() -> void:
	var currentGroupIndex := groups.find(photos[index].group)
	var nextGroupIndex := currentGroupIndex - 1
	
	if currentGroupIndex == -1:
		nextGroupIndex = groups.size() - 1
	
	if nextGroupIndex < 0:
		photos[index].group = ""
	else:
		photos[index].group = groups[nextGroupIndex]
	
	groupField.text = photos[index].group


func groupForward() -> void:
	var currentGroupIndex := groups.find(photos[index].group)
	var nextGroupIndex := currentGroupIndex + 1
	
	if currentGroupIndex == -1:
		nextGroupIndex = 0
	
	if nextGroupIndex >= groups.size():
		photos[index].group = ""
	else:
		photos[index].group = groups[nextGroupIndex]
	
	groupField.text = photos[index].group

func _onGroupCullingTimerTimeout() -> void:
	var actualGroups: Array[String] = []
	for i in photos:
		actualGroups.append(i.group)
	
	for i in groups:
		if i not in actualGroups:
			groups.erase(i)
