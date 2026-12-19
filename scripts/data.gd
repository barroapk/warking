extends Node
# Donnees fixes de Warking : natures, raretes, guerriers.
# Pour ajouter un guerrier : une entree dans GUERRIERS + ses images dans assets/heros/<id>_<stade>.webp

# La boucle : Celeste bat Aquatique, Aquatique bat Desert, Desert bat Foret, Foret bat Celeste
const NATURES := {
	"foret": {"nom": "Forêt", "couleur": Color("3FAE4A"), "bat": "celeste"},
	"desert": {"nom": "Désert", "couleur": Color("E8932C"), "bat": "foret"},
	"aquatique": {"nom": "Aquatique", "couleur": Color("2E8BE6"), "bat": "desert"},
	"celeste": {"nom": "Céleste", "couleur": Color("E8B820"), "bat": "aquatique"},
}

const RARETES := {
	"simple": {"nom": "Simple", "stades": 2, "cadre": "res://assets/ui/cadre_simple.webp"},
	"rare": {"nom": "Rare", "stades": 3, "cadre": "res://assets/ui/cadre_rare.webp"},
	"ultime": {"nom": "Ultime", "stades": 3, "cadre": "res://assets/ui/cadre_ultime.webp"},
	"heros": {"nom": "Héros", "stades": 4, "cadre": "res://assets/ui/cadre_heros.webp"},
}

# Niveau requis pour chaque stade (stade 2 au niveau 15, etc.)
const NIVEAU_EVOLUTION := [0, 0, 15, 30, 45]

const GUERRIERS := {
	"loup_blanc": {
		"nom": "Loup Blanc", "nature": "foret", "rarete": "heros", "pv": 520, "puissance": 60,
		"attaques": [
			{"nom": "Coup de lance", "force": 0.8, "recharge": 0},
			{"nom": "Morsure", "force": 1.2, "recharge": 2},
			{"nom": "Lianes", "force": 1.0, "recharge": 4, "effet": "ralentir"},
			{"nom": "Hurlement sauvage", "force": 1.8, "recharge": 8},
		],
		"specialite": {"nom": "Sève de vie", "texte": "Soigne toute l'équipe de 25 % de ses PV."},
		"description": "Gardien de la forêt sacrée. Solide et protecteur.",
	},
	"sirocco": {
		"nom": "Sirocco", "nature": "desert", "rarete": "heros", "pv": 460, "puissance": 70,
		"attaques": [
			{"nom": "Coup de pince", "force": 0.8, "recharge": 0},
			{"nom": "Dard brûlant", "force": 1.2, "recharge": 2},
			{"nom": "Tempête de sable", "force": 1.5, "recharge": 6, "effet": "ralentir"},
			{"nom": "Sabre royal", "force": 2.0, "recharge": 10},
		],
		"specialite": {"nom": "Mirage", "texte": "Esquive la prochaine attaque ennemie."},
		"description": "Roi des sables. Frappe très fort.",
	},
	"nerea": {
		"nom": "Néréa", "nature": "aquatique", "rarete": "heros", "pv": 500, "puissance": 62,
		"attaques": [
			{"nom": "Coup de trident", "force": 0.8, "recharge": 0},
			{"nom": "Jet d'eau", "force": 1.1, "recharge": 2},
			{"nom": "Raz-de-marée", "force": 1.4, "recharge": 5, "effet": "ralentir"},
			{"nom": "Vague géante", "force": 1.9, "recharge": 9},
		],
		"specialite": {"nom": "Bouclier d'écume", "texte": "Protège un allié de la prochaine attaque."},
		"description": "Reine des marées. Ralentit l'ennemi.",
	},
	"zenith": {
		"nom": "Zénith", "nature": "celeste", "rarete": "heros", "pv": 440, "puissance": 66,
		"attaques": [
			{"nom": "Coup de lance", "force": 0.8, "recharge": 0},
			{"nom": "Plume tranchante", "force": 1.2, "recharge": 1},
			{"nom": "Éclair", "force": 1.5, "recharge": 4},
			{"nom": "Foudre divine", "force": 2.0, "recharge": 9},
		],
		"specialite": {"nom": "Vol rapide", "texte": "Rejoue immédiatement après cette attaque."},
		"description": "Aigle du tonnerre. Rapide, attaques courtes.",
	},
}

const HEROS := ["loup_blanc", "sirocco", "nerea", "zenith"]


func fiche(id: String) -> Dictionary:
	return GUERRIERS[id]


func image(id: String, stade: int) -> String:
	return "res://assets/heros/%s_%d.webp" % [id, stade]


func socle(nature: String) -> String:
	return "res://assets/bataille/socle_%s.webp" % nature


func couleur(nature: String) -> Color:
	return NATURES[nature].couleur


# Bonus de nature : x1.5 si l'attaquant bat la cible, x0.75 dans l'autre sens
func bonus_nature(attaquant: String, cible: String) -> float:
	if NATURES[attaquant].bat == cible:
		return 1.5
	if NATURES[cible].bat == attaquant:
		return 0.75
	return 1.0


# Valeurs d'un guerrier possede (niveau, stade, PS investis)
func pv_max(g: Dictionary) -> int:
	var f: Dictionary = GUERRIERS[g.id]
	return int(f.pv * (1.0 + 0.08 * (g.niveau - 1)) * (1.0 + 0.15 * (g.stade - 1)))


func puissance_limite(g: Dictionary) -> int:
	var f: Dictionary = GUERRIERS[g.id]
	return int(f.puissance * (1.0 + 0.1 * (g.stade - 1))) + 5 * int(g.niveau)


func puissance(g: Dictionary) -> int:
	var f: Dictionary = GUERRIERS[g.id]
	return mini(int(f.puissance * (1.0 + 0.1 * (g.stade - 1))) + int(g.ps), puissance_limite(g))
