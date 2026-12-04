extends HSlider

var rest_knob: Texture2D
var active_knob: Texture2D
var highlighted := false

func set_highlight(active: bool) -> void:
	if highlighted == active: return
	highlighted = active
	var knob := active_knob if active else rest_knob
	add_theme_icon_override("grabber",knob)
	add_theme_icon_override("grabber_highlight",knob)
