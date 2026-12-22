extends Node2D
signal marker(label: String)

func emit_marker(label: String) -> void:
	marker.emit(label)

