class_name BoutonPro
extends Button
# Bouton premium : relief, contour sombre, reflet brillant, eclat qui balaie, enfoncement au toucher

var fond: Color
var fond_bas: Color
var brillance = true
var reflet: ColorRect
var sous_titre = ""


func preparer(t: String, c_fond: Color, c_bas: Color, c_texte: Color, taille := 22, eclat := true, sous := "") -> BoutonPro:
	text = t
	sous_titre = sous
	fond = c_fond
	fond_bas = c_bas
	brillance = eclat
	clip_contents = true
	add_theme_font_size_override("font_size", taille)
	for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		add_theme_color_override(etat, c_texte)
	add_theme_constant_override("outline_size", 3)
	add_theme_color_override("font_outline_color", Color(c_bas.darkened(0.55), 0.85) if c_texte.v < 0.5 else Color(0, 0, 0, 0.6))
	var normal = _style(fond, 7)
	var appuye = _style(fond.darkened(0.08), 2)
	appuye.content_margin_top = 9
	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("hover", normal)
	add_theme_stylebox_override("focus", normal)
	add_theme_stylebox_override("pressed", appuye)
	add_theme_stylebox_override("disabled", _style(Color("2A3366"), 4))
	button_down.connect(_appui)
	button_up.connect(_relache)
	return self


func _style(c: Color, relief: int) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(14)
	s.set_border_width_all(2)
	s.border_width_top = 2
	s.border_width_bottom = relief
	s.border_color = fond_bas
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 4)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 4
	s.content_margin_bottom = 6
	return s


func _ready() -> void:
	# Reflet brillant sur la moitie haute
	var haut = Panel.new()
	var s = StyleBoxFlat.new()
	s.bg_color = Color(1, 1, 1, 0.22)
	s.corner_radius_top_left = 12
	s.corner_radius_top_right = 12
	haut.add_theme_stylebox_override("panel", s)
	haut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	haut.set_anchors_preset(Control.PRESET_TOP_WIDE)
	haut.offset_left = 3
	haut.offset_right = -3
	haut.offset_top = 3
	add_child(haut)
	resized.connect(func(): haut.size.y = size.y * 0.42)
	if sous_titre != "":
		var st: StyleBoxFlat = get_theme_stylebox("normal")
		st.content_margin_bottom = 26
		var l = Label.new()
		l.text = sous_titre
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
		l.add_theme_constant_override("outline_size", 2)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.45))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		l.offset_top = -30
		l.offset_bottom = -10
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
	if brillance:
		reflet = ColorRect.new()
		reflet.color = Color(1, 1, 1, 0.35)
		reflet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		reflet.size = Vector2(26, 220)
		reflet.rotation_degrees = 20
		add_child(reflet)
		_balayer()


func _balayer() -> void:
	await create_tween().tween_interval(randf_range(1.0, 2.5)).finished
	if not is_inside_tree():
		return
	reflet.position = Vector2(-80, -60)
	var t = create_tween()
	t.tween_property(reflet, "position:x", size.x + 80, 0.55).set_trans(Tween.TRANS_SINE)
	t.tween_interval(2.6)
	t.tween_callback(_balayer)


func _appui() -> void:
	Son.jouer("clic")
	pivot_offset = size / 2
	create_tween().tween_property(self, "scale", Vector2(0.94, 0.94), 0.06)


func _relache() -> void:
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
