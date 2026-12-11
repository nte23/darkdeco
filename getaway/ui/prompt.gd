extends CanvasLayer
## THE PROMPT LINE of the getaway (getaway/DESIGN.md section 11): the speeder HUD's own prompt
## (speeder/hud.gd, _panel / _label, the prompt panel) rebuilt here, same layer, same place, same
## panel and font, so that when the speeder's HUD takes over at the hand-over the line stays where
## it was. Nothing else is drawn, apart from variant B's hairline (set_bar).
##
## show_line(text, alpha, flash, bar): alpha 0..1 fades the whole line; flash 0..1 brightens the
## text toward the over-exposed amber (the key was pressed); bar < 0 hides the hairline, 0..1 is
## the share of it that is still left.

const AMBER := Color("#f6c27a")
const HOT := Color("#ffd08a")
const RIM := Color("#526b72")
const BG := Color(0.025, 0.04, 0.05, 0.88)
const LAYER := 105
const MAX_W := 740.0

var _root: Control
var _panel: PanelContainer
var _label: Label
var _box: StyleBoxFlat
var _bar: ColorRect


func _init() -> void:
	name = "GetawayPrompt"
	layer = LAYER
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = StyleBoxFlat.new()
	_box.bg_color = BG
	_box.content_margin_left = 15
	_box.content_margin_right = 15
	_box.content_margin_top = 10
	_box.content_margin_bottom = 10
	_box.border_width_left = 2
	_box.border_color = RIM
	_panel.add_theme_stylebox_override("panel", _box)
	_root.add_child(_panel)
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.offset_left = -MAX_W * 0.5
	_panel.offset_right = MAX_W * 0.5
	_panel.offset_top = -188.0
	_panel.offset_bottom = -144.0
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Avenir Next", "Arial", "DejaVu Sans", "sans-serif"])
	_label.add_theme_font_override("font", font)
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", AMBER)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(_label)
	# variant B: a 1 px hairline in the panel's bottom margin, shrinking toward the centre
	_bar = ColorRect.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.color = Color(AMBER, 0.55)
	_bar.visible = false
	_label.add_child(_bar)
	visible = false


func hide_line() -> void:
	visible = false


func show_line(text: String, alpha: float, flash := 0.0, bar := -1.0) -> void:
	if alpha <= 0.002 or text.is_empty():
		visible = false
		return
	visible = true
	# width as the HUD does it: at most 740, never wider than the screen less 44
	var width := minf(MAX_W, _root.get_viewport_rect().size.x - 44.0)
	_panel.offset_left = -width * 0.5
	_panel.offset_right = width * 0.5
	_label.text = text
	_label.add_theme_color_override("font_color", AMBER.lerp(HOT, clampf(flash, 0.0, 1.0)))
	_root.modulate = Color(1, 1, 1, clampf(alpha, 0.0, 1.0))
	if bar < 0.0:
		_bar.visible = false
	else:
		var full := width - 30.0   # the label's width: the panel less its 15 + 15 margins
		var w := roundf(full * clampf(bar, 0.0, 1.0))
		_bar.visible = w >= 1.0
		_bar.size = Vector2(w, 1.0)
		_bar.position = Vector2(roundf((full - w) * 0.5), roundf(_label.size.y + 5.0))
