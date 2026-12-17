extends RefCounted
## Stable outfit numbers for both the promenade and the studio. The original
## detective, men and gowns retain their slots, followed by coats and dinner jackets.
const Wardrobe = preload("res://scripts/actors/wardrobe.gd")
const Evening = preload("res://scripts/actors/evening_rig.gd")
const Daywear = preload("res://scripts/actors/daywear.gd")
const BlackTie = preload("res://scripts/actors/black_tie.gd")
const LEAD := Wardrobe.LEAD
const GOWNS := len(Wardrobe.SUITS)
const COATS := GOWNS + len(Evening.LOOKS)
const DINNER := COATS + len(Daywear.OUTFITS)
const LOOKS := Wardrobe.SUITS + Evening.LOOKS + Daywear.OUTFITS + BlackTie.JACKETS


static func make(p_world, settings: Dictionary, index: int):
	if index >= DINNER:
		var formal := BlackTie.new()
		formal.setup_dinner(p_world, settings, index - DINNER)
		return formal
	if index >= COATS:
		var town := Daywear.new()
		town.setup_day(p_world, settings, index - COATS)
		return town
	if index >= GOWNS:
		var evening := Evening.new()
		evening.setup_guest(p_world, settings, index - GOWNS)
		return evening
	var suit := Wardrobe.new()
	if index == LEAD:
		suit.setup_detective(p_world, settings)
	else:
		suit.setup_suit(p_world, settings, index)
	return suit
