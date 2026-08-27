class_name PhotoData extends RefCounted

enum Deposition {
	NONE,
	DELETE_MEM, DELETE_SRC,
	DELETE_MEM_EXPORT, DELETE_SRC_EXPORT,
}

var path: String
var deposition: Deposition = Deposition.NONE
var group: String = "other"

func _init(photoPath: String) -> void:
	path = photoPath
