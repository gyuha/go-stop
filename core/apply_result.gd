class_name ApplyResult
extends RefCounted

var events: Array = []
var error: String = ""


func ok() -> bool:
	return error == ""
