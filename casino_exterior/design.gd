extends RefCounted
## Coordinates match the default openworld/plan.gd: L1=0, L4=244, L7=480, L8=568.
## The nominal 112 x 104 m base fits within one 120 m city lot.
const GROUND_Y := -450.0
const TOP_Y := 750.0
const HEIGHT := TOP_Y - GROUND_Y
const HALL_Y := 568.0
const SERVICE_Y := 244.0
const BASE := Vector2(112, 104)
const WALL := {"front": "#18272e", "back": "#14232a", "left": "#16282f",
	"right": "#253a41", "top": "#2e4147", "bottom": "#101b22"}
const RIB := {"front": "#2b3d42", "back": "#1c3038", "left": "#172a32",
	"right": "#35494d", "top": "#405357", "bottom": "#101c24"}
const BASE_SHADE := {"front": "#111e25", "back": "#101c23", "left": "#13232b",
	"right": "#20333b", "top": "#2c4047", "bottom": "#0d171e"}
const DARK := "#0e1c23"
const BRONZE := "#625641"
const GOLD := "#9e7d4b"
const AMBER := "#d79b53"
const COOL := "#35515d"

## Each tier overlaps its neighbour; no skyline cracks or open shell ends.
const TIERS := [
	[112.0, 104.0, -450.0, 0.0, 9.0],
	[104.0, 96.0, -0.5, 244.0, 8.0],
	[98.0, 90.0, 243.5, 480.0, 8.0],
	[90.0, 82.0, 479.5, 622.0, 7.0],
	[72.0, 64.0, 621.5, 674.0, 6.0],
	[50.0, 44.0, 673.5, 708.0, 5.0],
	[26.0, 24.0, 707.5, 738.0, 4.0],
	[7.0, 7.0, 737.5, 750.0, 1.5],
]
