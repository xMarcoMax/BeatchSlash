class_name EnemyPalette
extends RefCounted

#Colour variants of the enemies: each entry is a name and three tones (dark, medium, light) that replace the
#purple hair or the green costume of the atlas in enemy_body.gdshader. Any enemy class drawn with the same
#atlas tones gets the same variants; the first entry of each list is the colour painted in the atlas.
const HAIR = [
	{"name": "viola", "tones": [Color("4b2a78"), Color("7043a1"), Color("a97fd9")]},
	{"name": "nero", "tones": [Color("1a1620"), Color("2f2a3d"), Color("5a5370")]},
	{"name": "castano", "tones": [Color("59402d"), Color("98704c"), Color("d0a97c")]},
	{"name": "biondo", "tones": [Color("b8863a"), Color("e0b44f"), Color("f7dc8a")]},
	{"name": "ramato", "tones": [Color("6a2a14"), Color("a8481f"), Color("d9783e")]},
	{"name": "rosa", "tones": [Color("a02d6a"), Color("d95a98"), Color("f7a1c8")]},
	{"name": "azzurro", "tones": [Color("1f5f8a"), Color("2f90c0"), Color("7fd0ea")]},
	{"name": "acqua", "tones": [Color("1d6a62"), Color("2fa093"), Color("7fd9c6")]},
	{"name": "rosso", "tones": [Color("68131c"), Color("bc2630"), Color("f26850")]},
]
#Costume colours stay distinct from skin; wetsuit and lifeguard variants are class-specific.
const COSTUME = [
	{"name": "verde", "tones": [Color("25805a"), Color("3db57d"), Color("8de0b4")]},
	{"name": "blu", "tones": [Color("2a4fa0"), Color("3f7fd9"), Color("8fbff5")]},
	{"name": "nero", "tones": [Color("2a2630"), Color("4a4658"), Color("7a7690")]},
	{"name": "bianco", "tones": [Color("a9a4b8"), Color("e0dce8"), Color("fffaf0")]},
	{"name": "rosso", "tones": [Color("7a1424"), Color("b8202f"), Color("e8493f")]},
	{"name": "viola", "tones": [Color("4a2a8a"), Color("7a50c8"), Color("b090f0")]},
	{"name": "blu_muta", "tones": [Color("123e73"), Color("226cb1"), Color("73b7e5")]},
	{"name": "grigio_muta", "tones": [Color("444e58"), Color("81909b"), Color("c4d2d7")]},
]

const BASE_HAIR = ["viola", "nero", "biondo", "rosa"]
const BASE_COSTUME = ["verde", "blu"]
const SURFER_SUIT = [Color("1c1c24"), Color("33333d"), Color("5a5a66")]

#The colours painted in the atlas: purple hair and green bikini
static func original() -> Dictionary:
	return {"hair": HAIR[0], "costume": COSTUME[0]}


#Random hair and costume for one enemy; never the same colour name on both (violet on violet, black on black)
static func pick() -> Dictionary:
	return base_variants().pick_random()


static func base_variants() -> Array:
	return _pairs(HAIR.filter(func(entry): return entry.name in BASE_HAIR), COSTUME.filter(func(entry): return entry.name in BASE_COSTUME))


#Variant of a class with its own sprites, using its original colours and named alternatives.
static func pick_variant(own: Dictionary, hair_names: Array, costume_names: Array) -> Dictionary:
	return variants(own, hair_names, costume_names).pick_random()


static func variants(own: Dictionary, hair_names: Array, costume_names: Array) -> Array:
	var hairs = [own.hair] + HAIR.filter(func(entry): return entry.name in hair_names)
	var costumes = [own.costume] + COSTUME.filter(func(entry): return entry.name in costume_names)
	return _pairs(hairs, costumes, own)


static func _pairs(hairs: Array, costumes: Array, own: Dictionary = {}) -> Array:
	var result = []
	for hair in hairs:
		for costume in costumes:
			# Atlas names identify the class, not the colours of the original look.
			if hair.name != costume.name or (not own.is_empty() and hair == own.hair and costume == own.costume):
				result.append({"hair": hair, "costume": costume})
	return result


static func boss_variants(own: Dictionary) -> Array:
	return [own, {"hair": HAIR[3], "costume": COSTUME[1]}, {"hair": HAIR[8], "costume": COSTUME[0]}, {"hair": HAIR[2], "costume": COSTUME[3]}]


static func pick_boss(own: Dictionary) -> Dictionary:
	return boss_variants(own).pick_random()


#`look` replaces the tones painted in the sprite sheet (`atlas`): the base atlas, or the tones of an enemy class with its own sprites
static func apply(material: ShaderMaterial, look: Dictionary, atlas: Dictionary = {}) -> void:
	if atlas.is_empty():
		atlas = original()
	material.set_shader_parameter("hair_from", PackedColorArray(atlas.hair.tones))
	material.set_shader_parameter("costume_from", PackedColorArray(atlas.costume.tones))
	material.set_shader_parameter("hair_to", PackedColorArray(look.hair.tones))
	var surfer: bool = atlas.hair.name == "surfer"
	material.set_shader_parameter("costume_to", PackedColorArray(atlas.costume.tones if surfer else look.costume.tones))
	material.set_shader_parameter("wetsuit_enabled", surfer)
	if surfer:
		material.set_shader_parameter("wetsuit_from", PackedColorArray(SURFER_SUIT))
		material.set_shader_parameter("wetsuit_to", PackedColorArray(SURFER_SUIT if look.costume.name == "surfer" else look.costume.tones))
