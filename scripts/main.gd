class_name Main extends Control

const IMG_EXTENSIONS = [
	"png",
	"jpg",
	"jpeg",
	"webp",
	"bmp",
]
const MAX_SIZE: int = 4096 * 2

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
@export var autoAdvanceCheckBox: CheckBox
@export var popup: WarningPopup

var photos: Array[PhotoData] = []
var index: int = 0
var projectName: String = String.num_uint64(
	int(Time.get_unix_time_from_system()), 16, true
)
var projectOpen: bool = false
var lastProjectOpen: bool = false
var neverSetNameBefore: bool = true
var groups: Array[String] = []
var imageTaskId: int = -1
var imageTaskRequest: int = 0
var completedImageRequest: int = -1
var pendingImage: Image
var pendingImageMutex := Mutex.new()
var requestedImagePath: String = ""
var autoAdvance: bool = true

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
			decIndex()
		else:
			incIndex()
		
		get_viewport().set_input_as_handled()
		showCurrentImage()
	elif event.is_action_pressed("groupNew"):
		if get_viewport().gui_get_focus_owner() is LineEdit:
			return
		groupField.grab_focus()
		get_viewport().set_input_as_handled()
	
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
	elif event.is_action_pressed("groupBack"):
		groupBack()
	elif event.is_action_pressed("groupForward"):
		groupForward()

func _process(_delta: float) -> void:
	if imageTaskId != -1 and WorkerThreadPool.is_task_completed(imageTaskId):
		WorkerThreadPool.wait_for_task_completion(imageTaskId)
		imageTaskId = -1
		
		pendingImageMutex.lock()
		var image := pendingImage
		var requestId := completedImageRequest
		pendingImage = null
		pendingImageMutex.unlock()
		
		if requestId == imageTaskRequest:
			threadReturnImage(image)
		else:
			# Override
			startImageLoad()
	
	if not projectOpen:
		blockTagButtons()
		
	elif not lastProjectOpen:
		await get_tree().physics_frame
		_onSetTagKeep(true)
	
	groupField.editable = projectOpen
	projectNameField.editable = projectOpen
	
	lastProjectOpen = projectOpen

func _onNewSessionPressed() -> void:
	fileDialog.popup_centered_ratio()

func _onEndSessionPressed() -> void:
	loadEmptyProject()

func _onExportAndReduceButtonPressed() -> void:
	exportAndReduce()

func _onFileDialogDirSelected(dir: String) -> void:
	loadFolder(dir)
	index = 0
	projectOpen = true

func _onProjectNameFieldTextChanged(newText: String) -> void:
	projectName = newText

func _onSetTagDelete() -> void:
	resetTagButtons()
	tagButtonDelete.disabled = true
	photos[index].deposition = PhotoData.Deposition.DELETE_MEM
	if autoAdvance:
		incIndex()
		showCurrentImage()

func _onSetTagDeleteSrc() -> void:
	resetTagButtons()
	tagButtonDeleteHard.disabled = true
	photos[index].deposition = PhotoData.Deposition.DELETE_SRC
	if autoAdvance:
		incIndex()
		showCurrentImage()

func _onSetTagKeep(notUser: bool = false) -> void:
	resetTagButtons()
	tagButtonKeep.disabled = true
	photos[index].deposition = PhotoData.Deposition.NONE
	if autoAdvance and not notUser:
		incIndex()
		showCurrentImage()

func _onSetTagExport() -> void:
	resetTagButtons()
	tagButtonExport.disabled = true
	photos[index].deposition = PhotoData.Deposition.DELETE_MEM_EXPORT
	if autoAdvance:
		incIndex()
		showCurrentImage()

func _onSetTagExportDeleteSrc() -> void:
	resetTagButtons()
	tagButtonExportHard.disabled = true
	photos[index].deposition = PhotoData.Deposition.DELETE_SRC_EXPORT
	if autoAdvance:
		incIndex()
		showCurrentImage()

func _onProjectNameSubmitted(_newText: String) -> void:
	projectNameField.release_focus()

func _onProjectNameFieldEditingToggled(toggledOn: bool) -> void:
	if toggledOn and neverSetNameBefore and projectOpen:
		neverSetNameBefore = false
		projectNameField.text = projectName

func _onGroupSubmitted(newText: String) -> void:
	if newText.is_empty():
		return
	
	if newText not in groups:
		groups.append(newText)
	
	photos[index].group = newText
	
	groupField.release_focus()

func _onGroupCullingTimerTimeout() -> void:
	var actualGroups: Array[String] = []
	for i in photos:
		actualGroups.append(i.group)
	
	for i in groups:
		if i not in actualGroups:
			groups.erase(i)

func _onAutoAdvanceCheckBoxPressed() -> void:
	autoAdvance = autoAdvanceCheckBox.button_pressed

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

func _workerImageTask(path: String, requestId: int) -> void:
	var image := Image.load_from_file(path)
	
	if image != null:
		if image.get_width() > MAX_SIZE or image.get_height() > MAX_SIZE:
			var imgScale := float(MAX_SIZE) / maxf(
				image.get_width(),
				image.get_height()
			)
			
			var newSize := Vector2i(
				Vector2(image.get_size()) * imgScale
			)
			
			image.resize(newSize.x, newSize.y)
	
	pendingImageMutex.lock()
	pendingImage = image
	completedImageRequest = requestId
	pendingImageMutex.unlock()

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
	imageTaskRequest += 1
	
	if imageTaskId == -1:
		startImageLoad()

func startImageLoad() -> void:
	if photos.is_empty():
		return
	
	requestedImagePath = photos[index].path
	
	imageTaskId = WorkerThreadPool.add_task(
		_workerImageTask.bind(
			requestedImagePath,
			imageTaskRequest
		)
	)
	
func threadReturnImage(image: Image) -> void:
	if image == null:
		return
	
	var texture: Texture2D = ImageTexture.create_from_image(image)
	imageContainer.setImage(texture)
	
	var fileName: String = photos[index].path.get_file()
	if fileName.length() > 35:
		fileName = fileName.left(32) + "..."
	fileNameLabel.text = fileName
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











func exportAndReduce() -> void:
	if imageTaskId != -1:
		WorkerThreadPool.wait_for_task_completion(imageTaskId)
		imageTaskId = -1
	
	var appPath: String = (
		OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join(
			"PreEdit"
		)
	)
	
	if not DirAccess.dir_exists_absolute(appPath):
		DirAccess.make_dir_recursive_absolute(appPath)
	
	var exportPath: String = (
		appPath.path_join(
			"export"
		).path_join(
			projectName
		)
	)
	
	if not DirAccess.dir_exists_absolute(exportPath):
		DirAccess.make_dir_recursive_absolute(exportPath)
	
	for group: String in groups:
		var groupDir: String = exportPath.path_join(group)
		if not DirAccess.dir_exists_absolute(groupDir):
			DirAccess.make_dir_absolute(groupDir)
	
	var destinedIndicies: Array[int] = []
	var destinedPaths: Array[String] = []
	
	for photo: PhotoData in photos:
		var groupDir = exportPath.path_join(photo.group)
		var exportFilePath := groupDir.path_join(photo.path.get_file())
		
		match photo.deposition:
			PhotoData.Deposition.NONE:
				pass
			
			PhotoData.Deposition.DELETE_MEM:
				destinedIndicies.append(photos.find(photo))
			
			PhotoData.Deposition.DELETE_SRC:
				destinedIndicies.append(photos.find(photo))
				destinedPaths.append(photo.path)
			
			PhotoData.Deposition.DELETE_MEM_EXPORT:
				destinedIndicies.append(photos.find(photo))
				
				export(photo, exportFilePath)
			
			PhotoData.Deposition.DELETE_SRC_EXPORT:
				destinedIndicies.append(photos.find(photo))
				destinedPaths.append(photo.path)
				
				export(photo, exportFilePath)
	
	destinedIndicies.reverse()
	for i in destinedIndicies:
		photos.remove_at(i)
	
	for path in destinedPaths:
		DirAccess.remove_absolute(path)
	
	if photos.size() > 0:
		index = 0
		showCurrentImage()
	else:
		loadEmptyProject()

func export(photo: PhotoData, path: String):
	var image := Image.load_from_file(photo.path)
	
	match photo.path.to_lower().get_extension():
		"png":
			image.save_png(path)
		"jpg":
			image.save_jpg(path, 1.0)
		"jpeg":
			image.save_jpg(path, 1.0)
		"webp":
			image.save_webp(path)
		"bmp":
			popup.warn("Can't export .BMP files! All .BMPs are exported as .PNG")
			image.save_png(path)

func loadEmptyProject() -> void:
	projectOpen = false
	photos.clear()
	index = 0
	groups.clear()
	
	imageContainer.setImage(ImageContainer.NOTHING)
	
	fileNameLabel.text = ""
	indexLabel.text = ""
	groupField.text = ""
	projectNameField.text = ""
	
	groupField.editable = false
	projectNameField.editable = false
	
	blockTagButtons()



func incIndex() -> void:
	index = posmod(index + 1, photos.size())

func decIndex() -> void:
	index = posmod(index - 1, photos.size())
