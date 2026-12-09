extends Node3D
## The small part of scripts/world.gd that the foot's figures and lift use (mats, registry,
## new_builder), so they can be built from inside a region (foot/foot.gd), in a design scene and in
## the open world alike (the same idea as openworld/lots/kreuzung/world_shim.gd).

const Builder = preload("res://scripts/builder.gd")

var mats: Dictionary = {}
var registry: Dictionary = {"paths": {}, "anchors": {}}


func new_builder(node: Node3D, region_name: String) -> Builder:
	return Builder.new(node, region_name, mats, registry)
