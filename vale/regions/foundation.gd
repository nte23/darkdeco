extends RefCounted
## Three inhabited bands below the arrival hall. The private gallery occupies
## the central bay, flanked by monumental battered buttresses on all four faces.
const P = preload("res://vale/plan.gd")
const Kit = preload("res://vale/stonework.gd")
const Letters = preload("res://press/letters.gd")

func build(b) -> void:
	var k := Kit.new(b)
	var g := P.ground()
	var vault := P.vault()
	var gallery := P.gallery()
	var lobby := P.lobby()
	k.tier(59,50,9,g,g+11,k.pier)
	k.tier(56,47,7,g+11,vault,k.wall)
	k.tier(50,41,6,vault,gallery,k.wall)
	k.tier(52,43,7,gallery,gallery+5,k.trim)
	k.tier(46,37,5,gallery+5,lobby,k.wall)
	for n: Vector3 in P.FACES:
		var front := absf(n.z) > 0.5
		var face := 47.0 if front else 56.0
		var half := 56.0 if front else 47.0
		# The foundation's flared feet frame a small gate and two blind bays.
		for u: float in [-0.62,0.62]:
			k.profile(n,Vector2(u*half,g+11),[Vector2(-7,0),Vector2(7,0),Vector2(6,23),
				Vector2(3.5,vault-g-11),Vector2(-3.5,vault-g-11),Vector2(-6,23)],face-0.3,face+2.5,k.pier)
		k.bay(n,0,g+13,11,30,face,n==Vector3.RIGHT,0.61)
		# A high barrel-vaulted archive: an outer stone surround is picked out
		# by a second, smaller arch in shadow. Wide buttresses taper into the reveal.
		face = 41.0 if front else 50.0
		var span := 58.0 if front else 50.0
		var height := gallery-vault
		k.arch(n,0,vault,span,height-7,face,1.4,k.pier)
		k.arch(n,0,vault,span-6,height-13,face+1.35,0.25,Kit.Palette.DEEP)
		for j: int in [-1,0,1]:
			k.bay(n,float(j)*span*0.22,vault+9,6.6,height*(0.62 if j==0 else 0.5),face+1.61,
				(j==0 and n==Vector3.BACK) or (j==-1 and n==Vector3.FORWARD),0.64)
		# Dawn over the archive: three horizon lines terminate inside a rising
		# disk. A small repeated motif can be read from across the canyon.
		var sunrise := Vector2(0,gallery-48)
		var disc := PackedVector2Array()
		for j in 25:
			var a := PI*j/24.0
			disc.append(Vector2(cos(a)*11.5,sin(a)*11.5))
		k.profile(n,sunrise,disc,face+1.6,face+1.9,k.pier)
		for j in 3:
			k.panel(n,0,sunrise.y-2.7*j,span*(0.62-0.11*j),0.72,face+1.91,0.27,k.trim)
		for sign_value: float in [-1,1]:
			var u := sign_value*(span/2+4)
			k.blade(n,u,vault,7,height-2,face,2.2)
		# A gallery band with three tall exhibition niches and a V-shaped
		# structural transfer beneath the arrival hall, visible from below.
		face = 37.0 if front else 46.0
		var available := 37.0 if front else 29.0
		for j: int in [-1,0,1]:
			var u := j*available*0.66
			k.bay(n,u,gallery+12,9.0,0.54*(lobby-gallery),face,j==-1 and (front or n==Vector3.RIGHT),0.62)
		for sign_value: float in [-1,1]:
			k.blade(n,sign_value*available,gallery+5,5,lobby-gallery-8,face,1.85)
		for i in 3:
			k.v_inlay(n,0,lobby-44+i*4,available*1.8,25,1.25,face+0.24,k.trim)
	# Street entrance at the actual ground plane. Pair of lit doors, flared
	# bronze jambs, a shallow marquee and the family name on its fascia.
	var south := Vector3.BACK
	for u: float in [-2.1,2.1]:
		k.bay(south,u,g+0.12,3.8,6.8,50.02,true,0.86)
	for u: float in [-7,7]:
		k.blade(south,u,g,2.1,9.3,50.0,1.8)
	var marquee := PackedVector2Array([Vector2(-13,-49.7),Vector2(13,-49.7),Vector2(13,-52),
		Vector2(10.3,-55),Vector2(-10.3,-55),Vector2(-13,-52)])
	b.prism_y(marquee,g+7.5,g+10.2,k.pier)
	Letters.emit(b,"VALE HOUSE",Vector3(0,g+8.0,55.16),south,1.65,Kit.Palette.LIT,
		{"style":"solid","track":0.28})
	var address_light := Kit.Paint.segment(Vector3(-7,g+8.7,55.5),Vector3(7,g+8.7,55.5),
		3,0.45,Kit.Palette.LIT,0.75)
	Kit.Paint.spill(b,Vector3(-10,g+7.55,55.02),Vector3.RIGHT*20,Vector3.UP*2.6,
		20,5,south,[address_light])
	# Four octagonal stair towers carry the vault corners. The bevels taper at
	# three different heights, so the load descends visibly into the heavy foot.
	for sx: float in [-1,1]:
		for sz: float in [-1,1]:
			var center := Vector2(sx*43,sz*35)
			var levels := [[g,15.8],[g+28,15.8],[vault+21,13.2],[gallery-19,13.2],
				[gallery+1,11.8],[gallery+8,11.8],[gallery+13,9.5],
				[lobby-50,9.5],[lobby-41,7.8],[lobby-22,7.8],[lobby-18,5.4]]
			for i in levels.size()-1:
				var lower: Array = levels[i]
				var upper: Array = levels[i+1]
				b.loft(_octagon(center,upper[0],upper[1]),_octagon(center,lower[0],lower[1]),
					k.trim if i==4 else k.pier)
			# One thin inset stair light below the heavy gallery collar.
			var n := Vector3(sx,0,sz).normalized()
			var u := Vector3.UP.cross(n).dot(Vector3(center.x,0,center.y))
			var s := n.dot(Vector3(center.x,0,center.y))+cos(PI/8)*13.2
			k.bay(n,u,vault+31,2.4,(gallery-vault)*0.43,s,sx==sz,0.65)

func _octagon(c: Vector2,y: float,r: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for i in 8:
		var a := PI/8+TAU*i/8
		ring.append(Vector3(c.x+cos(a)*r,y,c.y+sin(a)*r))
	return ring
