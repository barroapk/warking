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
static func bouton(t: String, fond: Color, fond_bas: Color, couleur_texte: Color, taille := 22, eclat := true, sous := "") -> BoutonPro:
	return BoutonPro.new().preparer(t, fond, fond_bas, couleur_texte, taille, eclat, sous)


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


# Fond des ecrans de gestion : le camp assombri
static func fond_sombre(parent: Control) -> void:
	var f := fond_plein("res://assets/decors/decor_camp.webp")
	f.modulate = Color(0.28, 0.3, 0.42)
	parent.add_child(f)
	var voile := ColorRect.new()
	voile.color = Color(0.05, 0.06, 0.15, 0.55)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(voile)


# En-tete : bouton retour + titre + sous-titre
static func entete(principal, titre: String, sous: String, retour := "accueil") -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var b := bouton("<", Color("1B2148"), Color("3A4680"), Color.WHITE, 24, false)
	b.custom_minimum_size = Vector2(52, 52)
	b.pressed.connect(func(): principal.aller(retour))
	h.add_child(b)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.add_child(texte(titre, 26, Color.WHITE, 6))
	v.add_child(texte(sous, 13, TEXTE_DOUX))
	h.add_child(v)
	return h


static func badge_nature(nature: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", boite(Data.couleur(nature), 10))
	var t := texte(Data.NATURES[nature].nom, 12, Color("1A1000") if nature in ["desert", "celeste"] else Color.WHITE)
	p.add_child(t)
	return p


static func barre(valeur: float, maximum: float, couleur: Color, hauteur := 12.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = maxf(1.0, maximum)
	b.value = valeur
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, hauteur)
	var fond := boite(Color("0B1028"), 6)
	fond.content_margin_top = 0
	fond.content_margin_bottom = 0
	var plein := boite(couleur, 6)
	b.add_theme_stylebox_override("background", fond)
	b.add_theme_stylebox_override("fill", plein)
	return b


# Carte d'un guerrier : cadre de rarete, fond de nature, image, pastille de nature, niveau
static func carte(g: Dictionary, largeur: float) -> TextureButton:
	var f: Dictionary = Data.fiche(g.id)
	var h := largeur * 1.333
	var c := TextureButton.new()
	c.custom_minimum_size = Vector2(largeur, h)
	c.size = Vector2(largeur, h)
	var fond := ColorRect.new()
	fond.color = Color(Data.couleur(f.nature), 0.35)
	fond.position = Vector2(largeur * 0.11, h * 0.09)
	fond.size = Vector2(largeur * 0.78, h * 0.70)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(fond)
	var img := image(Data.image(g.id, int(g.stade)), Vector2(largeur * 0.76, h * 0.68))
	img.position = Vector2(largeur * 0.12, h * 0.10)
	c.add_child(img)
	var cadre := image(Data.RARETES[f.rarete].cadre, Vector2(largeur, h))
	cadre.stretch_mode = TextureRect.STRETCH_SCALE
	c.add_child(cadre)
	var rond := Panel.new()
	var sr := boite(Data.couleur(f.nature), int(largeur * 0.1))
	rond.add_theme_stylebox_override("panel", sr)
	rond.size = Vector2(largeur * 0.2, largeur * 0.2)
	rond.position = Vector2(largeur * 0.06, h * 0.035)
	rond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(rond)
	var niv := texte("Niv %d" % int(g.niveau), maxi(10, int(largeur * 0.12)), Color.WHITE if f.rarete == "ultime" else Color("2A1600"))
	niv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	niv.position = Vector2(0, h * 0.82)
	niv.size = Vector2(largeur, h * 0.1)
	c.add_child(niv)
	return c
