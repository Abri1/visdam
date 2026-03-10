extends Node

## Premium aquarium curator UI — Inter font, teal/blue palette, glass panels.

# ── Fonts ──
var font_regular: Font = null
var font_medium: Font = null
var font_semibold: Font = null
var font_bold: Font = null

# ── Color Palette — serene ocean ──
const BG_BASE := Color(0.012, 0.025, 0.05)
const BG_SURFACE := Color(0.025, 0.045, 0.08)
const BG_ELEVATED := Color(0.04, 0.065, 0.11)
const BG_HOVER := Color(0.055, 0.09, 0.15)
const BG_ACTIVE := Color(0.065, 0.11, 0.18)

# Glass / water edges
const GLASS_EDGE := Color(0.2, 0.45, 0.65, 0.18)
const GLASS_EDGE_HOVER := Color(0.3, 0.55, 0.8, 0.3)
const GLASS_HIGHLIGHT := Color(0.35, 0.65, 0.9, 0.1)
const GLASS_SHADOW := Color(0.0, 0.02, 0.06, 0.35)

# Borders
const BORDER_SUBTLE := Color(0.1, 0.2, 0.3, 0.2)
const BORDER_DEFAULT := Color(0.14, 0.26, 0.4, 0.25)
const BORDER_ACTIVE := Color(0.25, 0.5, 0.8, 0.5)
const BORDER_SUCCESS := Color(0.2, 0.5, 0.35, 0.35)

# Text
const TEXT_PRIMARY := Color(0.87, 0.92, 0.97)
const TEXT_SECONDARY := Color(0.5, 0.6, 0.72)
const TEXT_MUTED := Color(0.32, 0.42, 0.53)
const TEXT_HEADING := Color(0.7, 0.84, 0.96)
const TEXT_GOLD := Color(1.0, 0.82, 0.28)
const TEXT_SUCCESS := Color(0.35, 0.78, 0.48)

# Accents
const ACCENT_PRIMARY := Color(0.1, 0.28, 0.48)
const ACCENT_SUCCESS := Color(0.1, 0.32, 0.2)
const ACCENT_DANGER := Color(0.42, 0.12, 0.12)
const ACCENT_PURPLE := Color(0.25, 0.18, 0.42)
const ACCENT_MUTED := Color(0.06, 0.1, 0.18)
const ACCENT_TEAL := Color(0.08, 0.3, 0.35)

# Legacy aliases
const BG_PRIMARY := BG_BASE
const BG_PANEL := BG_SURFACE
const BG_CARD := BG_ELEVATED
const BG_CARD_HOVER := BG_HOVER
const BG_NAV := BG_BASE
const BORDER := BORDER_DEFAULT
const BTN_PRIMARY := ACCENT_PRIMARY
const BTN_SUCCESS := ACCENT_SUCCESS
const BTN_DANGER := ACCENT_DANGER
const BTN_PURPLE := ACCENT_PURPLE
const BTN_SECONDARY := ACCENT_MUTED

func _ready() -> void:
	_load_fonts()

func _load_fonts() -> void:
	font_regular = _load_font("res://assets/fonts/Inter-Regular.ttf")
	font_medium = _load_font("res://assets/fonts/Inter-Medium.ttf")
	font_semibold = _load_font("res://assets/fonts/Inter-SemiBold.ttf")
	font_bold = _load_font("res://assets/fonts/Inter-Bold.ttf")

func _load_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		return load(path)
	return null

# ═══════════════════════════════════════════
#  GLASS PANELS — fishtank edges
# ═══════════════════════════════════════════

func make_glass_panel(bg: Color = BG_ELEVATED, radius: int = 10) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = GLASS_EDGE
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 2
	style.border_width_bottom = 1
	style.set_corner_radius_all(radius)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	style.shadow_color = GLASS_SHADOW
	style.shadow_size = 3
	style.shadow_offset = Vector2(0, 2)
	return style

func make_glass_panel_hover(bg: Color = BG_HOVER, radius: int = 10) -> StyleBoxFlat:
	var style = make_glass_panel(bg, radius)
	style.border_color = GLASS_EDGE_HOVER
	style.shadow_color = Color(0.12, 0.3, 0.5, 0.18)
	style.shadow_size = 6
	return style

# ═══════════════════════════════════════════
#  FACTORY METHODS
# ═══════════════════════════════════════════

func make_panel_style(bg: Color = BG_SURFACE, border_clr: Color = BORDER_SUBTLE, radius: int = 10) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border_clr
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	return style

func make_button(text: String, color: Color = ACCENT_PRIMARY, min_height: float = 38.0) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, min_height)
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var normal = StyleBoxFlat.new()
	normal.bg_color = color
	normal.set_corner_radius_all(8)
	normal.content_margin_left = 16.0
	normal.content_margin_right = 16.0
	normal.content_margin_top = 4.0
	normal.content_margin_bottom = 4.0
	normal.border_color = Color(color.r + 0.12, color.g + 0.12, color.b + 0.12, 0.15)
	normal.border_width_top = 1
	btn.add_theme_stylebox_override("normal", normal)

	var hover = normal.duplicate()
	hover.bg_color = color.lightened(0.12)
	btn.add_theme_stylebox_override("hover", hover)

	var pressed_s = normal.duplicate()
	pressed_s.bg_color = color.darkened(0.08)
	pressed_s.border_width_top = 0
	btn.add_theme_stylebox_override("pressed", pressed_s)

	var focus = normal.duplicate()
	focus.border_color = BORDER_ACTIVE
	focus.set_border_width_all(2)
	btn.add_theme_stylebox_override("focus", focus)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_font_size_override("font_size", 13)
	if font_medium:
		btn.add_theme_font_override("font", font_medium)
	return btn

func make_heading(text: String, size: int = 22) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", TEXT_HEADING)
	if font_semibold:
		label.add_theme_font_override("font", font_semibold)
	return label

func make_label(text: String, size: int = 14, color: Color = TEXT_PRIMARY) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if font_regular:
		label.add_theme_font_override("font", font_regular)
	return label

func make_separator() -> HSeparator:
	var sep = HSeparator.new()
	sep.add_theme_constant_override("separation", 8)
	var style = StyleBoxFlat.new()
	style.bg_color = GLASS_EDGE
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	sep.add_theme_stylebox_override("separator", style)
	return sep

func make_card(min_size: Vector2 = Vector2(220, 160), border_clr: Color = BORDER_SUBTLE) -> PanelContainer:
	var card = PanelContainer.new()
	card.custom_minimum_size = min_size
	card.add_theme_stylebox_override("panel", make_glass_panel(BG_ELEVATED, 10))
	return card

func make_nav_button(text: String, is_active: bool) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(80, 36)
	btn.add_theme_font_size_override("font_size", 13)
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if font_medium:
		btn.add_theme_font_override("font", font_medium)
	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(8)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	if is_active:
		style.bg_color = Color(0.08, 0.15, 0.25, 0.8)
		style.border_width_bottom = 2
		style.border_color = Color(0.3, 0.55, 0.85)
	else:
		style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	btn.add_theme_stylebox_override("normal", style)
	var hover = style.duplicate()
	if not is_active:
		hover.bg_color = Color(0.04, 0.08, 0.14, 0.5)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_color_override("font_color", TEXT_PRIMARY if is_active else TEXT_SECONDARY)
	return btn

func make_tab_button(text: String, is_active: bool, accent: Color = Color(0.3, 0.6, 0.85)) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 32)
	btn.add_theme_font_size_override("font_size", 12)
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if font_medium:
		btn.add_theme_font_override("font", font_medium)
	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(6)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	if is_active:
		style.bg_color = accent.darkened(0.5)
		style.bg_color.a = 0.35
		style.border_width_bottom = 2
		style.border_color = accent
	else:
		style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	btn.add_theme_stylebox_override("normal", style)
	var hover = style.duplicate()
	if not is_active:
		hover.bg_color = Color(0.04, 0.07, 0.12, 0.4)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_color_override("font_color", TEXT_PRIMARY if is_active else TEXT_MUTED)
	return btn

func make_side_nav_button(text: String, is_active: bool) -> Button:
	## Side navigation item — left accent bar when active.
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 42)
	btn.add_theme_font_size_override("font_size", 13)
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if font_medium:
		btn.add_theme_font_override("font", font_medium)

	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(6)
	style.content_margin_left = 18.0
	style.content_margin_right = 14.0
	if is_active:
		style.bg_color = Color(0.06, 0.12, 0.2, 0.8)
		style.border_width_left = 3
		style.border_color = Color(0.3, 0.6, 0.85)
	else:
		style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	btn.add_theme_stylebox_override("normal", style)

	var hover = style.duplicate()
	if not is_active:
		hover.bg_color = Color(0.04, 0.07, 0.13, 0.5)
	else:
		hover.bg_color = style.bg_color.lightened(0.04)
	btn.add_theme_stylebox_override("hover", hover)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY if is_active else TEXT_SECONDARY)
	return btn

func apply_font_to_control(control: Control) -> void:
	if font_regular and control is Label:
		control.add_theme_font_override("font", font_regular)
	elif font_medium and control is Button:
		control.add_theme_font_override("font", font_medium)
