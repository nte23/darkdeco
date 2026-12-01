extends RefCounted
## Arrival rotunda, collection-library wings and private suites. The family
## seal and its chevron repeat the structural transfer in the foundations.
const P = preload("res://vale/plan.gd")
const Kit = preload("res://vale/stonework.gd")

func build(b) -> void:
	var k := Kit.new(b)
	var lobby := P.lobby()
	var library := P.library_floor()
	var loggia := P.loggia()
	k.tier(50,41,7,lobby,lobby+8,k.trim)
	k.tier(46,38,7,lobby+8,library,k.wall)
	k.tier(42,34,6,library,loggia,k.wall)
	k.tier(36,30,4,loggia,P.ballroom(),k.wall)
	for side in P.FACES.size():
		var n: Vector3 = P.FACES[side]
		var front := side%2==0
		var s := 38.0 if front else 46.0
		var half := 39.0 if front else 30.0
		k.arch(n,0,lobby+8,half*1.45,library-lobby-18,s,1.3,k.pier)
		k.arch(n,0,lobby+8,half*1.45-5,library-lobby-25,s+1.3,0.2,Kit.Palette.DEEP)
		k.bay(n,0,lobby+9,12,44,s+1.5,side==0,0.85)
		# A faceted cartouche and incised family initial over the porte-cochere.
		var seal := Vector2(0,lobby+77)
		var medallion := PackedVector2Array()
		for j in 16:
			medallion.append(Vector2(cos(TAU*j/16),sin(TAU*j/16))*10)
		k.profile(n,seal,medallion,s+1.45,s+2.0,k.pier)
		k.v_inlay(n,0,seal.y-5,12,11,1.4,s+2.12,k.trim)
		for sign_value: float in [-1,1]:
			k.blade(n,sign_value*half*0.87,lobby+8,6,library-lobby-8,s,3.5)
		s = 34.0 if front else 42.0
		# The long library has broad fluted end wings with staggered heads.
		for sign_value: float in [-1,1]:
			for i in 3:
				var u := sign_value*((32.0 if front else 24.0)-i*4.8)
				k.blade(n,u,library,4.2,loggia-library-9-i*9,s,2.8-i*0.55)
		for j: int in [-1,0,1]:
			k.bay(n,j*9.5,library+18,4.1,loggia-library-52-absf(j)*15,s,
				j==(1 if side%2==0 else -1),0.72)
		s = 30.0 if front else 36.0
		for sign_value: float in [-1,1]:
			k.blade(n,sign_value*(26.0 if front else 21.0),loggia,6,P.ballroom()-loggia,s,2.6)
			k.bay(n,sign_value*10,loggia+22,3.8,P.ballroom()-loggia-61,s,side==3 and sign_value>0,0.67)
		k.v_inlay(n,0,P.ballroom()-38,37,19,1.8,s+0.3,k.trim)
	# The fan-shaped arrival canopy springs from the south portal. Its soffit
	# carries three lines of light reflected from the glazing below.
	var canopy := PackedVector2Array([Vector2(-13,-38),Vector2(13,-38),Vector2(15,-43),
		Vector2(11,-48),Vector2(-11,-48),Vector2(-15,-43)])
	b.prism_y(canopy,lobby+19,lobby+21.4,k.pier)
	for dx in [-9,0,9]:
		b.beam(Vector3(float(dx)*0.5,lobby+18.96,38.2),Vector3(dx,lobby+18.96,47.5),
			0.18,0.10,Kit.Palette.LIT)
