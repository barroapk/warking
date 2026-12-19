class_name UI
# Petites briques d'interface reutilisees par tous les ecrans

const OR := Color("FFC83D")
const OR_FONCE := Color("B37A00")
const TURQUOISE := Color("27C2B0")
const TURQUOISE_FONCE := Color("12786C")
const NUIT := Color("141A33")
const PANNEAU := Color(0.04, 0.055, 0.14, 0.85)
const TEXTE_DOUX := Color("C9D0F0")


static func texte(t: String, taille := 16, couleur := Color.WHITE, contour := 0) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	if contour > 0:
		l.add_theme_constant_override("outline_size", contour)
		l.add_theme_color_override("font_outline_color", Color("3A1A00"))
	return l


static func image(chemin: String, taille := Vector2.ZERO) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(chemin)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if taille != Vector2.ZERO:
		t.custom_minimum_size = taille
		t.size = taille
	return t


static func fond_plein(chemin: String) -> TextureRect:
	var t := image(chemin)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	return t


static func boite(fond: Color, rayon := 16, bordure := 0, couleur_bordure := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.set_corner_radius_all(rayon)
	if bordure > 0:
		s.set_border_width_all(bordure)
		s.border_color = couleur_bordure
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


# Bouton premium (voir bouton_pro.gd)
static func bouton(t: String, fond: Color, fond_bas: Color, couleur_texte: Color, taille := 22, eclat := true) -> BoutonPro:
	return BoutonPro.new().preparer(t, fond, fond_bas, couleur_texte, taille, eclat)


# Halo lumineux rond (sous les socles, autour du Heros)
static func aura(couleur: Color, taille: Vector2) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(couleur, 0.85))
	g.set_color(1, Color(couleur, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.size = taille
	r.pivot_offset = taille / 2
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


# Pastille de la barre du haut : icone + valeur
static func pastille(icone: String, valeur: String) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", boite(PANNEAU, 20, 2, Color("3A4680")))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)
	h.add_child(image(icone, Vector2(24, 24)))
	var l := texte(valeur, 15)
	h.add_child(l)
	return [p, l]


# Particules dorees (etincelles, braises)
static func particules(nb: int, couleur: Color, unique := true) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = nb
	p.one_shot = unique
	p.emitting = false
	p.lifetime = 1.2
	p.explosiveness = 1.0 if unique else 0.0
	p.direction = Vector2(0, -1)
	p.spread = 180.0 if unique else 25.0
	p.initial_velocity_min = 140.0 if unique else 12.0
	p.initial_velocity_max = 340.0 if unique else 40.0
	p.gravity = Vector2(0, 420) if unique else Vector2(0, -18)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	p.color = couleur
	var fondu := Gradient.new()
	fondu.set_color(0, couleur)
	fondu.set_color(1, Color(couleur, 0.0))
	p.color_ramp = fondu
	return p
