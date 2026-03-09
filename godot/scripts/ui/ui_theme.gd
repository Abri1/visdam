extends Node

## Shared UI style factory — consistent look across all pages.

# ── Colors ──
const BG_PRIMARY := Color(0.04, 0.06, 0.12, 1.0)
const BG_PANEL := Color(0.06, 0.1, 0.18, 0.95)
const BG_CARD := Color(0.08, 0.14, 0.22, 0.9)
const BG_CARD_HOVER := Color(0.1, 0.18, 0.28, 0.95)
const BG_NAV := Color(0.03, 0.05, 0.1, 0.98)
const BORDER := Color(0.2, 0.4, 0.65, 0.4)
const BORDER_ACTIVE := Color(0.3, 0.6, 0.9, 0.7)
const BORDER_SUCCESS := Color(0.2, 0.5, 0.3, 0.5)
const TEXT_PRIMARY := Color(0.85, 0.92, 1.0)
const TEXT_SECONDARY := Color(0.5, 0.65, 0.75)
const TEXT_HEADING := Color(0.75, 0.88, 1.0)
const TEXT_GOLD := Color(1.0, 0.85, 0.3)
const TEXT_MUTED := Color(0.4, 0.5, 0.6)
const BTN_PRIMARY := Color(0.15, 0.3, 0.5)
const BTN_SUCCESS := Color(0.15, 0.4, 0.25)
const BTN_DANGER := Color(0.5, 0.15, 0.15)
const BTN_PURPLE := Color(0.35, 0.25, 0.5)
const BTN_SECONDARY := Color(0.12, 0.18, 0.28)

func make_panel_style(bg: Color = BG_PANEL, border_clr: Color = BORDER, radius: int = 8) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border_clr
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	return style

func make_button(text: String, color: Color = BTN_PRIMARY, min_height: float = 38.0) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, min_height)
	btn.mouse_filter = Control.MOUSE_FILTER_STOP

	var normal = StyleBoxFlat.new()
	normal.bg_color = color
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6
	normal.content_margin_left = 14.0
	normal.content_margin_right = 14.0
	btn.add_theme_stylebox_override("normal", normal)

	var hover = normal.duplicate()
	hover.bg_color = color.lightened(0.2)
	btn.add_theme_stylebox_override("hover", hover)

	var pressed_s = normal.duplicate()
	pressed_s.bg_color = color.darkened(0.15)
	btn.add_theme_stylebox_override("pressed", pressed_s)

	var focus = normal.duplicate()
	focus.border_color = BORDER_ACTIVE
	focus.border_width_left = 2
	focus.border_width_right = 2
	focus.border_width_top = 2
	focus.border_width_bottom = 2
	btn.add_theme_stylebox_override("focus", focus)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_font_size_override("font_size", 14)
	return btn

func make_heading(text: String, size: int = 22) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", TEXT_HEADING)
	return label

func make_label(text: String, size: int = 14, color: Color = TEXT_PRIMARY) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func make_separator() -> HSeparator:
	var sep = HSeparator.new()
	sep.add_theme_constant_override("separation", 4)
	var style = StyleBoxFlat.new()
	style.bg_color = BORDER
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	sep.add_theme_stylebox_override("separator", style)
	return sep

func make_card(min_size: Vector2 = Vector2(220, 160), border_clr: Color = BORDER) -> PanelContainer:
	var card = PanelContainer.new()
	card.custom_minimum_size = min_size
	card.add_theme_stylebox_override("panel", make_panel_style(BG_CARD, border_clr, 10))
	return card

func make_nav_button(text: String, is_active: bool) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(90, 40)
	btn.add_theme_font_size_override("font_size", 14)
	btn.mouse_filter = Control.MOUSE_FILTER_STOP

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.2, 0.35) if is_active else Color(0.05, 0.08, 0.14, 0.0)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	if is_active:
		style.border_width_bottom = 3
		style.border_color = Color(0.4, 0.7, 1.0)
	btn.add_theme_stylebox_override("normal", style)

	var hover = style.duplicate()
	hover.bg_color = Color(0.1, 0.16, 0.28) if not is_active else style.bg_color.lightened(0.1)
	btn.add_theme_stylebox_override("hover", hover)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY if is_active else TEXT_SECONDARY)
	return btn
