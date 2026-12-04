extends Button

signal highlight_changed(active: bool)
var highlighted := false

func set_highlight(active: bool) -> void:
	if highlighted != active:
		highlighted = active
		highlight_changed.emit(active)
		queue_redraw()
