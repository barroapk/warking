extends Control
# Warking v0.3 : ouverture WARKING + galerie des 4 Heros

const HEROS = [
	{"id": "loup_blanc", "nom": "Loup Blanc", "nature": "Forêt", "couleur": Color("2e7d32")},
	{"id": "sirocco", "nom": "Sirocco", "nature": "Désert", "couleur": Color("c77800")},
	{"id": "nerea", "nom": "Néréa", "nature": "Aquatique", "couleur": Color("1565c0")},
	{"id": "zenith", "nom": "Zénith", "nature": "Céleste", "couleur": Color("b8860b")},
]

var index_heros := 0
var stade := 1
var fond: ColorRect
var image: TextureRect
var titre: Label
var info: Label
var respiration: Tween


func _ready() -> void:
	await _ecran_ouverture(Color("7a0d0d"), load("res://assets/logo/warking_logo.webp"), "")
	_galerie()


# Ecran d'ouverture : fond uni + logo qui apparait avec un rebond
func _ecran_ouverture(couleur: Color, texture: Texture2D, texte: String) -> void:
	var bg := ColorRect.new()
	bg.color = couleur
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var logo: Control
	if texture:
		var t := TextureRect.new()
		t.texture = texture
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo = t
	else:
		var l := Label.new()
		l.text = texte
		l.add_theme_font_size_override("font_size", 90)
		l.add_theme_color_override("font_color", Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		logo = l
	logo.set_anchors_preset(Control.PRESET_FULL_RECT)
	logo.offset_left = 50
	logo.offset_right = -50
	bg.add_child(logo)

	await get_tree().process_frame
	logo.pivot_offset = logo.size / 2
	logo.scale = Vector2(0.3, 0.3)
	logo.modulate.a = 0.0

	var tw := create_tween()
	tw.tween_property(logo, "modulate:a", 1.0, 0.35)
	tw.parallel().tween_property(logo, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.4)
	tw.tween_property(bg, "modulate:a", 0.0, 0.4)
	await tw.finished
	bg.queue_free()


# Galerie : un Heros a la fois, bouton pour voir ses 4 stades
func _galerie() -> void:
	fond = ColorRect.new()
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)

	var boite := VBoxContainer.new()
	boite.set_anchors_preset(Control.PRESET_FULL_RECT)
	boite.offset_left = 30
	boite.offset_right = -30
	boite.offset_top = 40
	boite.offset_bottom = -40
	boite.add_theme_constant_override("separation", 16)
	add_child(boite)

	titre = Label.new()
	titre.add_theme_font_size_override("font_size", 56)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boite.add_child(titre)

	info = Label.new()
	info.add_theme_font_size_override("font_size", 32)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boite.add_child(info)

	var carte := PanelContainer.new()
	carte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.08)
	style.set_corner_radius_all(28)
	style.set_content_margin_all(16)
	carte.add_theme_stylebox_override("panel", style)
	boite.add_child(carte)

	image = TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	carte.add_child(image)

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 16)
	boite.add_child(ligne)
	ligne.add_child(_bouton("<", func(): _changer_heros(-1)))
	ligne.add_child(_bouton("Évoluer", _evoluer))
	ligne.add_child(_bouton(">", func(): _changer_heros(1)))

	_afficher()


func _bouton(texte: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(0, 110)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 40)
	b.pressed.connect(action)
	return b


func _changer_heros(sens: int) -> void:
	index_heros = wrapi(index_heros + sens, 0, HEROS.size())
	stade = 1
	_afficher()


func _evoluer() -> void:
	if respiration:
		respiration.kill()
	# Eclat de lumiere, puis le nouveau stade apparait avec un rebond
	var tw := create_tween()
	tw.tween_property(image, "modulate", Color(3, 3, 3, 1), 0.25)
	tw.tween_callback(func():
		stade = stade % 4 + 1
		_afficher())
	tw.tween_property(image, "modulate", Color.WHITE, 0.35)


# Respiration au repos : le guerrier gonfle doucement, appuye sur ses pieds
func _respirer() -> void:
	if respiration:
		respiration.kill()
	image.pivot_offset = Vector2(image.size.x / 2, image.size.y)
	image.scale = Vector2(0.9, 0.9)
	respiration = create_tween()
	respiration.tween_property(image, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	respiration.tween_callback(func():
		respiration = create_tween().set_loops()
		respiration.tween_property(image, "scale", Vector2(1.0, 1.03), 1.2).set_trans(Tween.TRANS_SINE)
		respiration.tween_property(image, "scale", Vector2.ONE, 1.2).set_trans(Tween.TRANS_SINE))


func _afficher() -> void:
	var h: Dictionary = HEROS[index_heros]
	fond.color = h.couleur.darkened(0.35)
	titre.text = h.nom
	info.text = "Héros %s  -  Stade %d / 4" % [h.nature, stade]
	image.texture = load("res://assets/heros/%s_%d.webp" % [h.id, stade])
	_respirer.call_deferred()
