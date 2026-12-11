extends RefCounted
## THE GARDENS' PATTERNS: the rules of composition of gardens/DESIGN.md section 5, as functions the
## kits ask. Statics only and pure: every function reads only the data Dictionary it is given (or
## ctx.data) and draws only from Plan.seed_d, so it is safe in a worker thread and gives the same
## answer in every job, every piece and every run of a preset.
##   const Patterns = preload("res://gardens/kit/patterns.gd")
##
## THE IDEA (fix round of milestone 2): a face is calm stone with a FEW inhabited, planted, lit
## places on it. Per face and lap, CLUSTERS are loose patches 30-60 m wide and 2-4 ledges high,
## about one per 70-100 m of face length on every band of levels, at least 25 m of calm stone apart
## on any one ledge. Every opening and every heavy planting belongs to an EVENT, and every event
## lies in a cluster: one composition 15-35 m long (HOUSE, LOGGIA, GARDEN, or TERRACE on private
## ledges). The events of successive ledges in a cluster are staggered by 6-15 m, and no column of
## overlapping events reaches over more than three ledges (COLUMN_MAX). Outside the
## events a riser carries nothing. Per cluster one or two events are lit; some gardens are uplit.
##
## LEDGES (5.1, 5.2)
##   plan(ctx, ledge, info) -> Dictionary      the composer's entry: one ledge's plan (below)
##   ledge_plan_d(d, ledge, index) -> Dictionary  the same from the data alone (checks, tools)
##   layout_d(d, face, lap) -> Dictionary      the face and lap's clusters and events (below)
##   bays_d(d, ledge, id, private, lap, groups=[]) -> Array  the old bay words of one ledge
##   composition_d(d, face, m, a0, a1, id) -> [[a0, a1, pattern], ...]  the face's bands on a run
##   lap_of(d, face, m) -> int                 the lap a level belongs to (0 below the first street)
##   programme(lap) -> String                  "flats" (laps 0-3), "lawns" (4), "villas" (5), "summit"
##   axis_a(d, face) -> float                  the a of the face's axis (halls, bridge, highest band)
##   lit_groups_d(d, face, lap, own=null) -> Array  the clusters of a face and lap
##   hall_glow_d(d, face) -> [{a: [a0, a1], y: [y0, y1]}, ...]  the hall fronts kept clear
## STREETS (5.3)
##   street(ctx) -> Dictionary                 the street plan of ctx.piece, clipped to the piece
##   street_d(d, strip_id) -> Dictionary       the whole street (every piece of it agrees)
##   shop_front(ctx, s) -> Dictionary          the plan entry of one shops[] item
##   arcade_kind(lap) -> String                "market", "piers", "awnings", "colonnade",
##                                             "pergolas", "villa_gates", "precinct"
## CHECKS (printed as job notes: once per job for every face and lap and street it plans)
##   check_face_lap(d, face, lap) -> Dictionary, check_layout(d, lay) -> Dictionary,
##   check_face(d, face) -> Dictionary, check_line(r) -> String,
##   lit_share_d(d, face, lap) -> Dictionary, check_street(st) -> Dictionary,
##   check_street_line(r) -> String, equal_steps(xs, tol) -> int
## DEBUG
##   debug_marks(b, ctx)                       flat marks of all the above for ctx.piece
##
## THE PLAN OF A LEDGE (plan(); the composer merges its info index, id, private over it). All a
## values are on the whole ledge; a kit dresses an item when its a (or its event's mid) lies in
## [ctx.a_clip.x, ctx.a_clip.y), so neighbouring pieces split cleanly.
##   index: int, id: String, face: String, m: int, y: float, lap: int, programme: String,
##   private: bool, a: [a0, a1], riser_h: float (the data's riser_above), seed: int
##   events: [event, ...] in a order (see THE EVENT below)
##   clusters: the clusters touching this ledge, each {id, a: [a0, a1], m: [m0, m1], c (centre)}
##   walls: [[a0, a1], ...] where the riser really stands (under a tread of the level above, clear
##          of cuts and of the hall fronts' glow), the only places an opening may go
##   calm: [[a0, a1], ...] the riser outside every event; calm_share: float (of the ledge length)
##   windows: every window slot of the ledge's events, flat: [{a, w, sill, h, lit, event}, ...]
##            (sill above the ledge floor; event = index into events)
##   palms: [{a, h, crown, lit, event}, ...]   the palm groups' palms, flat
##   curtains: [{a: [a0, a1], drop, event}, ...] heavy vine curtains hanging over THIS ledge's
##            riser from the planter of the level above (drop in m from the riser top)
##   spills: [{a: [a0, a1], drop}, ...] the curtains of the ledge below that hang from THIS ledge's
##            planter; the planter's lip may pour vines over its edge only there. Draw every curtain
##            once: as a curtain of the ledge it covers, not again as a spill.
##   uplights: [{a: [a0, a1], event}, ...] an uplight wash on the riser behind a palm group with a
##            lit planter lip under it (only uplit events)
##   low_clumps: public ledges: [{a: [a0, a1], n (plants, 3-7), setting ("lush" | "normal"),
##            flowers: bool, vines: bool, event (index or -1)}, ...] covering 50-70 % of the
##            planter's length with bare coping between; vines only inside an event
##   low_top: private ledges: [[a0, a1], ...] the continuous low planted top of the parapet
##            outside the events
##   lit_area: float  m2 of lit window on this ledge
##   OLD FIELDS (kept so the kits run unchanged): bay_len, spans, runs, bays, lit, groups (= clusters)
##   bays: [{i, word, a: [a0, a1], mid, seed, pattern, run, house, lit, door, door_a, window_a,
##           porch, palm, flowers, pergola, event}, ...]. A bay outside every event is a plain B with
##     every flag false. Inside an event: G where a window slot or the door of a HOUSE or TERRACE
##     lies in the bay, L for the bay holding a LOGGIA's opening centre, V where a heavy curtain
##     covers at least 3 m of the bay, else B.
##
## THE EVENT (one composition):
##   {id, kind ("house" | "loggia" | "garden" | "terrace"), cluster (id), m, ledge (index),
##    a: [a0, a1], mid, len, side (+1: the palm group stands at the a0 end, -1: at the a1 end),
##    lit: bool (its window slots lit, its palms uplit), uplit: bool (its palm group uplit),
##    windows: [{a, w, sill, h}, ...]   HOUSE and TERRACE: the window group of 2-4 tall slots in deep
##                                      reveals; LOGGIA: the tall slots at the opening's back
##    door_a: float (NAN when none; a HOUSE on a public ledge), porch: bool (lit and a door),
##    porch_a: float (the porch lamp beside the door, NAN when none),
##    opening: [o0, o1] ([] when none) LOGGIA: the ONE wide opening (8-20 m); TERRACE: half of them
##                                      have a wide opening in place of a window group
##    open_floor, open_h: float          the opening's floor above the ledge and its height
##    piers: [a, ...]                    one or two piers in the opening
##    palms: [{a, h, crown}, ...]        the palm group (2-3 palms, 9-14 m, crowns 6-8 m)
##    clumps: [{a: [a0, a1], n, flowers}, ...]  big fern and shrub clumps (3-7 plants), lush
##    curtains: [{a: [a0, a1], drop}, ...]      heavy curtains (8-20 m wide, drop 4-9 m)
##    uplight: [[a0, a1], ...]           the uplight span(s) behind the palm group
##    pergola: [p0, p1] ([] when none), pots: [a, ...]   TERRACE furniture behind the parapet
##    seed: int}
##
## THE LAYOUT OF A FACE AND LAP (layout_d):
##   {face, lap, levels: [m, ...], ledges: [[index, ledge], ...], clusters, groups (= clusters),
##    events: {ledge index: [event, ...]}, walls: {ledge index: [[a0, a1], ...]}, lit_count,
##    candidates (events with windows)}
##
## THE PLAN OF A STREET (street_d(); street(ctx) keeps only what the piece holds):
##   strip, face, lap, y, r: [r_in, r_out], level_a: [a0, a1], arcade, programme, lamp_r, bench_r,
##   walk_r: [r0, r1] (the middle third of the clear walk), has_shops: bool
##   shops: [{index (into shops[]), kind, a: [a0, a1], w, h, front ("wide" | "double" | "kiosk" |
##           "cafe"), name (upper case), doors: [a, ...], door_w, awning: bool, umbrellas: bool,
##           same_as_neighbour: bool}, ...] in a order
##   lamps: [{a, r, y, p: Vector3, kind: "lamp" | "gate_lamp", group: int, setback: float}, ...]
##          in groups of 2-3, 8-12 m apart, a dark gap of 30-50 m between groups; some stand 1-2 m
##          back from the lamp line (setback), none within DOOR_CLEAR of a door
##   lamp_groups: [{a: [a0, a1], lamps: [lamp index, ...]}, ...]   the WHOLE street (not clipped)
##   gaps: [{a: [a0, a1], fill: "island" | "bench" | "kiosk" | ""}, ...]  the WHOLE street
##   islands: [{a, r, y, p, kind: "island", len, depth}, ...]  palm beds against the edge planter
##   benches: [{a, r, y, p, kind: "bench", facing: Vector3, where: "edge" | "walk", group}, ...]
##   planters: [{a, r, y, p, kind: "planter", len, depth, palm: bool}, ...]  on the walk's middle
##          third, staggered at irregular steps of 20-45 m with the walk benches
##   terraces: [{shop (index), a: [a0, a1], r: [r0, r1], tables: [{a, r, p, umbrella: bool}]}, ...]
##          the cafe tables out on the walk in front of each cafe front
##   umbrellas: [{a, r, y, p, kind, shop}, ...]   the terraces' umbrellas (a table under each)
##   kiosk: {} or {a, r, y, p, kind: "kiosk", facing}  one per street at most, only on laps with shops
##   clock: {} or {a, r, y, p, kind: "clock", at: "cafe" | "stair"}  one per street at most, at a
##          cafe terrace's end or beside a stair head, never in the lamp line
##   gates: [{a, r, y, p, w}, ...] villa lap only; pergolas: [[a0, a1], ...] lawns and villa laps
##
## Every number here is a named rule of section 5; every size of the mountain comes from the data.

const Plan = preload("res://gardens/plan.gd")
const Jobs = preload("res://gardens/detail/jobs.gd")

# -------------------------------------------------------------------------------------------
# words, patterns, programme

const WORD_FLAT := "G"
const WORD_LOGGIA := "L"
const WORD_BLANK := "B"
const WORD_VINE := "V"

const HANGING := "hanging_garden"
const GALLERY := "gallery"
const LOGGIA := "loggia"
const BALCONIES := "cornice_balconies"
const CORNICE := "cornice"

const HOUSE := "house"
const LOGGIA_EV := "loggia"
const GARDEN := "garden"
const TERRACE := "terrace"

## One composition per face (DESIGN 5.1): the bands from the axis (t 0) to the corners (t 1), each
## [pattern, t where it starts]; t is the distance from the axis over the half width of the level.
const COMPOSITION := {
	"S": [["hanging_garden", 0.0], ["gallery", 0.42], ["loggia", 0.76]],
	"W": [["gallery", 0.0], ["loggia", 0.42], ["hanging_garden", 0.74]],
	"E": [["gallery", 0.0], ["loggia", 0.42], ["hanging_garden", 0.76]],
	"N": [["hanging_garden", 0.0], ["cornice_balconies", 0.13], ["cornice", 0.62]],
}
## Faces whose corner band stands only at the corner shared with the previous face (W: corner 5,
## by the city face); the other corner keeps the band before it.
const CORNER_PREV_ONLY := ["W"]
## Seeded shift of every band border per ledge (fraction of the half width).
const BORDER_JITTER := 0.06
## The lap programme (DESIGN 5.1, 5.3), by lap number.
const PROGRAMME := ["flats", "flats", "flats", "flats", "lawns", "villas", "summit"]
const ARCADE := ["market", "piers", "awnings", "colonnade", "pergolas", "villa_gates", "precinct"]

# -------------------------------------------------------------------------------------------
# clusters and events (the composition)

const CLUSTER_PER_M := [70.0, 100.0]  ## m of face length per cluster on one band of levels
const CLUSTER_BAND := 2.0             ## levels per band for the cluster count (clusters are 2-4 high)
const CLUSTER_W := [30.0, 60.0]
const CLUSTER_H := [2, 4]
const CLUSTER_GAP := 25.0             ## m of calm stone between two clusters sharing a level
const CLUSTER_TOUCH := 0.4            ## clusters on touching levels overlap at most this share of the narrower
const CLUSTER_TRIES := 40             ## tries per wanted cluster
const FILL_GAP := 70.0                ## a calm run longer than this on a level gets one more cluster if it fits
const FILL_ROUNDS := 4
## How readily a pattern takes a cluster (the north face's plain cornice stays mostly calm).
const CLUSTER_TAKE := {"gallery": 1.0, "loggia": 1.0, "hanging_garden": 1.0, "cornice_balconies": 0.7, "cornice": 0.35}
## Event kinds by the face's pattern (DESIGN 5.1); on private ledges a house becomes a terrace.
const EVENT_KINDS := {
	"gallery": {"house": 55, "loggia": 15, "garden": 30},
	"loggia": {"house": 25, "loggia": 45, "garden": 30},
	"hanging_garden": {"house": 25, "loggia": 10, "garden": 65},
	"cornice_balconies": {"house": 30, "loggia": 20, "garden": 50},
	"cornice": {"house": 0, "loggia": 15, "garden": 85},
}
const PRIVATE_TERRACE_PLUS := 10      ## a private ledge's terrace weight: the house weight plus this
const LAWNS_GARDEN := 2.0             ## lap 4: gardens twice as likely
const VILLAS_ROOMS := 1.5             ## lap 5: terraces and loggias half as likely again
const EVENT_LEN := {"house": [15.0, 26.0], "loggia": [18.0, 32.0], "garden": [15.0, 30.0], "terrace": [18.0, 35.0]}
const EVENT_MIN := 14.0               ## m: a shorter place on a wall takes no event
const EVENT_SHIFT := [6.0, 15.0]      ## m: stagger between the events of successive ledges of a cluster
const EVENT_SPREAD := 20.0            ## m: an event of this length fits the cluster without a shift
const EVENT_LOOSE := 8.0              ## m: how far a staggered event may stand outside its cluster
const EVENT_KEEP := 15.0              ## m: two events on one ledge stand at least this far apart
const COLUMN_MAX := 3                 ## events overlapping each other on more successive levels make a column
const COLUMN_OVERLAP := 0.25          ## of the shorter event: what counts as overlapping for the column rule
const SHIFT_TRIES := 16
const CALM_MIN := 0.55                ## at least this share of every ledge run stays calm
const LOGGIA_PER_100 := 2             ## loggia events per 100 m of a run at most
const LIT_TWO_P := 0.75               ## chance that a cluster lights two of its events (else one)
const GARDEN_UPLIT_P := [0.6, 0.35]   ## chance a garden event is uplit: in a cluster without / with lit windows
const EDGE := 1.2                     ## m: an opening stays this far inside the riser's ends and cuts
const MIN_RISER := 4.0                ## m: lower risers (cornices) take gardens only
const STACK_A := 3.0                  ## m: windows closer than this on neighbouring ledges stack

# the parts of an event
const SLOT_W := [1.5, 2.0]            ## tall window slot width (at least 1.2 m)
const SLOT_PIER := [1.1, 1.8]         ## stone between two slots of a group
const SLOT_N := [0, 0, 20, 45, 35]    ## weights of 2, 3, 4 slots in a group (index = count)
const SLOT_SILL := 0.9
const SLOT_HEAD := 2.0                ## riser kept over a slot's head
const SLOT_H_MAX := 8.0               ## two storeys where the riser allows
const SLOT_H_MIN := 3.0               ## a riser that gives less takes no openings
const DOOR_W := 1.8
const DOOR_PAD := [1.0, 1.2]          ## stone before and after the door
const GROUP_PAD := 1.5                ## stone between a terrace's palm zone and its window group
const PORCH_OFF := 1.6                ## m from the door's centre to its porch lamp
const PALM_ZONE := [5.0, 7.0]         ## m of the event a palm group takes
const PALM_GAP := [2.2, 3.6]
const PALM_H := [9.0, 14.0]
const PALM_CROWN := [6.0, 8.0]
const PALM_N := [0, 0, 2, 1]          ## weights of 2 and 3 palms
const UPLIGHT_PAD := 1.0              ## the uplight reaches this far past the palm zone
const OPEN_W := [8.0, 20.0]           ## a loggia's one wide opening
const OPEN_FLOOR := 2.8               ## the opening's floor above the ledge (the walk stays clear)
const OPEN_TOP := 1.6                 ## riser kept over the opening
const OPEN_H_MAX := 6.0
const OPEN_PIER2 := 13.0              ## m: wider openings get two piers
const BACK_SLOT_W := [1.4, 1.6]
const TERRACE_OPEN_P := 0.5           ## a terrace with a wide opening (else a window group)
const TERRACE_PERGOLA_P := 0.5        ## a terrace with a pergola run (else big pots)
const POTS := [3, 5]
const CURTAIN_W := [8.0, 20.0]
const CURTAIN_W_HOUSE := [8.0, 14.0]
const CURTAIN_DROP := [4.0, 9.0]
const CURTAIN_RISER := 0.95           ## a curtain drops at most this share of the riser
const CURTAIN_CLEAR := 0.8            ## m a curtain stops short of a window group or an opening
const CURTAIN_MIN := 6.0
const CURTAIN_OVER := 3.0             ## m a curtain may reach past its event's end
const ROOM_CURTAIN_P := 0.5           ## a loggia or terrace has a curtain (a house always has one)
const CLUMP_N := [3, 7]
const CLUMP_LEN := [3.0, 6.0]
const FLOWER_P := 0.2                 ## about one clump in five holds maroon flowers
# the planter's low clumps between events (public ledges)
const LOW_LEN := [3.0, 8.0]
const LOW_GAP := [1.5, 5.5]           ## bare coping between: about 60 % of the planter is planted
const LOW_PLANT_M := 1.3              ## m of clump per plant
# the old bays
const BAY_DEFAULT := 12.0             ## m, when the data has no constants.flat_bay
const GRID_STEP := 0.38               ## of a bay: how far the bay grid moves from one level to the next
const BAY_EVENT_MIN := 3.0            ## m of overlap for a bay to belong to an event
# the hall fronts' glow kept clear
const GLOW_MARGIN := 15.0
const GLOW_ABOVE := 12.0

# -------------------------------------------------------------------------------------------
# streets (DESIGN 5.3)

const FRONT_WEIGHTS := {"wide": 45, "double": 40, "kiosk": 15}
const KIOSK_MAX_W := 9.0       ## m: wider shops never get the kiosk front
const ADJ_TOL := 0.5           ## m: shops this close are neighbours
const AWNING_P := 0.5          ## laps without the awning programme: share of shops with an awning
const LAMP_FIRST := [4.0, 12.0]
const LAMP_GROUP := [0, 0, 50, 50]     ## weights of 2 and 3 lamps in a group
const LAMP_STEP := [8.0, 12.0]         ## inside a group
const LAMP_GAP := [30.0, 50.0]         ## the dark gap between groups
const LAMP_SEARCH := 6.0               ## m a lamp may move on to find a free place
const SETBACK_P := 0.35                ## share of lamps set back from the lamp line ...
const SETBACK := [1.0, 2.0]            ## ... by this much
const GAP_FILL_MIN := 20.0             ## m: a shorter gap is left dark and empty
const ISLAND_P := 0.55                 ## a gap's filler: a palm island (else a bench group)
const ISLAND_LEN := 3.2        ## a palm island against the edge planter: m along the street ...
const ISLAND_D := 1.6          ## ... and across, flush with the planter's inner face
const ISLAND_TRY := [0.0, 5.0, -5.0, 9.0, -9.0]   ## places tried from the gap's middle
const BENCH_GROUP := [0, 0, 70, 30]    ## weights of 2 and 3 benches in a gap's bench group
const BENCH_STEP := 2.5                ## m between the benches of a group
const KIOSK_IN := 1.6                  ## m in from the edge planter's lip
const LAMP_IN := 0.6           ## m in from the edge planter's lip
const BENCH_IN := 0.9
const BENCH_HALF := 1.0
const WALK_FIRST := [10.0, 25.0]
const WALK_STEP := [20.0, 45.0]        ## planters and benches on the walk's middle third
const WALK_PLANTER_P := 0.6
const WALK_SIDE := [0.2, 0.45]         ## of the third's width, either side of its middle
const WALK_FLIP_P := 0.7
const WALK_KEEP := 3.0                 ## m from a walk item to a door, a terrace, the clock or a mouth
const PLANTER_LEN := 3.0
const PLANTER_D := 1.6
const DOOR_CLEAR := 2.2        ## m: no lamp or bench nearer a door's centre
const JUNCTION_CLEAR := 1.0    ## m beside a band or bridge mouth
const GATE_FIRST := [8.0, 16.0]
const GATE_STEP := [28.0, 42.0]
const GATE_W := 3.0
const GATE_LAMP := 2.6         ## m from a gate's centre to each of its lamps
const PERGOLA_LEN := [12.0, 30.0]
const PERGOLA_GAP := [15.0, 40.0]
const PERGOLA_DEPTH := 3.0
const UMBRELLA_STEP := 4.5
const UMBRELLA_JITTER := 0.6
const UMBRELLA_OUT := 2.0      ## m beyond the arcade
const TERRACE_IN := 0.8        ## m a cafe terrace stays inside its shop's ends
const TERRACE_R := [0.4, 4.4]  ## m out from the arcade line
const TABLE_EXTRA_P := 0.5     ## a small table without umbrella between two umbrellas
const TABLE_OUT := 3.8         ## m beyond the arcade for those
const CLOCK_OFF := 2.5         ## m past a terrace's end or a stair mouth
const CLOCK_R := [1.0, 1.5]    ## m out from the arcade line (cafe, stair)
const CLOCK_KEEP := 3.0        ## m from a door

## Shop names: invented, period, upper case (press/letters.gd has A-Z 0-9 space - . , ! ? ' : + / *).
const NAMES := {
	"hatter": ["MERRIDEW HATS", "THE BOWLER", "CROWN AND BRIM", "FENWICK HATTER", "FELT AND FEATHER"],
	"florist": ["BLOOM AND STEM", "IVY HOUSE", "PETAL ROW", "MAYFIELD FLOWERS", "THE CAMELLIA"],
	"bookshop": ["FOLIO", "THE READING ROOM", "QUILL BOOKS", "HARGROVE BOOKS", "THE LAMPLIGHT"],
	"records": ["GRAMOPHONE", "THE NEEDLE", "VELVET DISCS", "THE TURNTABLE", "SWING RECORDS"],
	"jeweller": ["VANTERPOOL", "LAVERNE JEWELLER", "THE GILT CASE", "OSTRANDER GEMS"],
	"perfumer": ["ESSENCE", "MAISON VERDE", "AMBERLEY SCENTS", "NIGHT JASMINE"],
	"cafe": ["CAFE PALMIER", "THE TERRACE", "CAFE AURORE", "CAFE VERANDA", "THE FERN ROOM", "CAFE BELVEDERE", "THE PERGOLA", "CAFE SOLANA", "THE ARBOUR", "CAFE LUMIERE"],
	"glover": ["KIDSKIN", "HOLLIS GLOVES", "THE GAUNTLET", "FINE HANDS"],
	"gallery": ["GALLERY NINE", "THE NORTH LIGHT", "HALCYON GALLERY", "ATELIER ROSE"],
	"optician": ["CLEARSIGHT", "THE MONOCLE", "PRISM OPTICAL", "LENSMAN AND SON"],
	"watchmaker": ["HALBERG CLOCKS", "THE ESCAPEMENT", "MINUTE AND HOUR", "TIMEWRIGHT"],
	"haberdasher": ["NOTIONS", "THREAD AND BUTTON", "PEMBERTON", "THE SILK SPOOL"],
	"shoe shop": ["BROGUE AND HEEL", "SOLE AND STRAP", "MARLOWE SHOES", "LASTMAKER"],
	"toy shop": ["THE TIN SOLDIER", "WHIRLIGIG", "NOAH'S ARK", "MERRY GO ROUND"],
	"photographer": ["STUDIO LUMEN", "SILVER PLATE", "PORTRAITS", "THE DARKROOM"],
	"grocer": ["PRYCE PROVISIONS", "DAILY LARDER", "HOLT AND DAWES", "GROCER"],
	"baker": ["HOT BREAD", "THE CRUST", "MILLER'S OVEN", "DAWN BAKERY"],
	"chemist": ["CHEMIST", "WARD AND LUCE", "THE DISPENSARY", "APOTHECARY"],
	"tailor": ["BESPOKE", "THE CUTTER", "KEMBLE TAILORS", "NEEDLE AND SHEARS"],
	"butcher": ["BUTCHER", "HARLAND MEATS", "THE CLEAVER", "PRIME CUTS"],
	"newsagent": ["NEWS", "THE DISPATCH", "PAPERS AND PIPES", "EVENING EDITION"],
	"laundry": ["LAUNDRY", "STEAM PRESS", "WHITE LINEN", "THE MANGLE"],
	"hardware": ["HARDWARE", "NAILS AND TWINE", "IRONMONGER", "TOOLWORKS"],
	"cobbler": ["COBBLER", "HEEL BAR", "THE LAST", "BOOT REPAIRS"],
	"greengrocer": ["GREENGROCER", "ORCHARD ROW", "FRESH FRUIT", "MARKET BASKET"],
	"post office": ["POST OFFICE"],
	"barber": ["BARBER", "THE RAZOR", "CLOSE SHAVE", "HAIRDRESSER"],
	"stationer": ["STATIONER", "INK AND NIB", "PAPER HOUSE", "THE LEDGER"],
	"tobacconist": ["TOBACCO", "CIGARS", "THE HUMIDOR", "PIPE AND LEAF"],
	"dairy": ["DAIRY", "MILK BAR", "BUTTERCUP", "CREAMERY"],
	"fishmonger": ["FISH", "THE SLIPWAY", "OYSTERS", "HARBOUR FISH"],
	"wine merchant": ["WINES", "CELLAR DOOR", "VINTNER", "THE CORKSCREW"],
	"delicatessen": ["DELICATESSEN", "FINE FOODS", "THE PANTRY"],
	"doctor": ["SURGERY", "CONSULTING ROOMS", "DOCTOR"],
	"dentist": ["DENTIST", "DENTAL SURGERY"],
	"dance school": ["DANCE SCHOOL", "BALLROOM", "THE FOXTROT"],
	"music teacher": ["MUSIC LESSONS", "PIANOFORTE", "VIOLIN AND PIANO"],
	"frame maker": ["FRAMES", "GILT FRAMES", "THE MOULDING"],
	"bank branch": ["SAVINGS BANK", "MUTUAL BANK", "THRIFT BANK"],
	"bakery": ["BAKERY", "PATISSERIE", "THE OVEN"],
	"newsstand": ["NEWS"], "flower kiosk": ["FLOWERS"], "tobacco kiosk": ["TOBACCO"], "ice kiosk": ["ICES"],
	"tea room": ["TEA ROOM"], "seed shop": ["SEEDS"], "orchid shop": ["ORCHIDS"], "kiosk": ["KIOSK"],
	"cheese": ["CHEESE"], "fruit": ["FRUIT"], "spice merchant": ["SPICES"], "coffee roaster": ["COFFEE"],
	"pasta maker": ["PASTA"], "wine": ["WINE"], "seed merchant": ["SEEDS"], "kitchenware": ["KITCHENWARE"],
	"cinema": ["CINEMA"], "observatory bar": ["OBSERVATORY"],
}

# -------------------------------------------------------------------------------------------
# debug mark colours: calm, flat, unlit; none of them the inside check's magenta

const MARK_KIND := {"house": Color("#d9a441"), "loggia": Color("#6b5e8c"), "garden": Color("#3f7a46"), "terrace": Color("#b06e4a")}
const MARK_CALM := Color("#8a857a")
const MARK_LIT := Color("#fff3c4")
const MARK_DARK := Color("#2a3134")
const MARK_DOOR := Color("#1c1a18")
const MARK_PALM := Color("#0f3a1c")
const MARK_CURTAIN := Color("#1f5a2c")
const MARK_UPLIGHT := Color("#ffb85a")
const MARK_CLUMP := Color("#2e4f2c")
const MARK_FRONT := {"wide": Color("#d9a441"), "double": Color("#a35cc4"), "kiosk": Color("#e07070"), "cafe": Color("#efe6cf")}
const MARK_LAMP := Color("#ffd27a")
const MARK_BENCH := Color("#8a5a3a")
const MARK_PLANTER := Color("#2f6a3a")
const MARK_KIOSK := Color("#e07070")
const MARK_CLOCK := Color("#f0f0ff")
const MARK_GATE := Color("#d8d8d0")
const MARK_PERGOLA := Color("#6f5a46")
const MARK_UMBRELLA := Color("#c9b99a")
const MARK_OUT := 0.15         ## m in front of the riser
const MARK_T := 0.06           ## m slab thickness

# ===========================================================================================
# ledges
# ===========================================================================================

## The composer's entry (DESIGN 5.2): the plan of one ledge (see the header). info = {index, id,
## private} from the composer. The face and lap's layout is worked out once per job (kept in the
## ctx's metadata, which only this job's worker touches); its check line is a job note.
static func plan(ctx, ledge: Dictionary, info: Dictionary) -> Dictionary:
	var d: Dictionary = ctx.data
	var li := int(info.get("index", -1))
	var id := String(info.get("id", Jobs.Ctx.ledge_id(ledge)))
	var priv := bool(info.get("private", false))
	var face := String(ledge.get("face", ""))
	var lap := lap_of(d, face, int(ledge.get("m", 0)))
	var lay := _layout_ctx(ctx, face, lap)
	return _ledge_plan(d, ledge, li, id, priv, lap, lay)


## The same plan from the data alone (no ctx, no cache): for checks and tools.
static func ledge_plan_d(d: Dictionary, ledge: Dictionary, index: int) -> Dictionary:
	var face := String(ledge.get("face", ""))
	var lap := lap_of(d, face, int(ledge.get("m", 0)))
	var priv := _private_set(d).has(index)
	return _ledge_plan(d, ledge, index, Jobs.Ctx.ledge_id(ledge), priv, lap, layout_d(d, face, lap))


## The old bay words of one ledge (see the header); groups is ignored (the layout has the clusters).
static func bays_d(d: Dictionary, ledge: Dictionary, id: String, private: bool, lap: int, _groups: Array = []) -> Array:
	var face := String(ledge.get("face", ""))
	var lay := layout_d(d, face, lap)
	var li := -1
	for e in lay["ledges"]:
		if Jobs.Ctx.ledge_id(e[1]) == id:
			li = int(e[0])
			break
	var evs: Array = (lay["events"] as Dictionary).get(li, [])
	return _bays(d, ledge, id, private, lap, evs)


static func _ledge_plan(d: Dictionary, ledge: Dictionary, li: int, id: String, priv: bool, lap: int, lay: Dictionary) -> Dictionary:
	var face := String(ledge.get("face", ""))
	var m := int(ledge.get("m", 0))
	var la := _a_of(ledge)
	var evs: Array = ((lay.get("events", {}) as Dictionary).get(li, []) as Array).duplicate(true)
	var bays := _bays(d, ledge, id, priv, lap, evs)
	var lit: Array = []
	for bay in bays:
		if bool(bay["lit"]):
			lit.append(int(bay["i"]))
	var groups: Array = []
	for c in lay.get("clusters", []):
		var cm = c["m"]
		var ca = c["a"]
		if m >= int(cm[0]) and m <= int(cm[1]) and float(ca[1]) > la.x and float(ca[0]) < la.y:
			groups.append(c)
	# the flat lists of the events' parts
	var windows: Array = []
	var palms: Array = []
	var curtains: Array = []
	var uplights: Array = []
	var lit_area := 0.0
	var ranges: Array = []
	for k in evs.size():
		var ev: Dictionary = evs[k]
		ranges.append(Vector2(float(ev["a"][0]), float(ev["a"][1])))
		var ev_lit := bool(ev["lit"])
		for s in ev["windows"]:
			windows.append({"a": float(s["a"]), "w": float(s["w"]), "sill": float(s["sill"]), "h": float(s["h"]), "lit": ev_lit, "event": k})
			if ev_lit:
				lit_area += float(s["w"]) * float(s["h"])
		for p in ev["palms"]:
			palms.append({"a": float(p["a"]), "h": float(p["h"]), "crown": float(p["crown"]), "lit": bool(ev["uplit"]), "event": k})
		for cu in ev["curtains"]:
			curtains.append({"a": [float(cu["a"][0]), float(cu["a"][1])], "drop": float(cu["drop"]), "event": k})
		if bool(ev["uplit"]):
			for u in ev["uplight"]:
				uplights.append({"a": [float(u[0]), float(u[1])], "event": k})
	var calm := _minus([la], ranges)
	var calm_len := 0.0
	var calm_out: Array = []
	for c in calm:
		calm_len += c.y - c.x
		calm_out.append([c.x, c.y])
	var length := maxf(la.y - la.x, 0.01)
	# the curtains of the ledges one level below that hang from this ledge's planter
	var spills: Array = []
	var evmap: Dictionary = lay.get("events", {})
	for e in lay.get("ledges", []):
		if int(e[1].get("m", -99)) != m - 1:
			continue
		for ev in evmap.get(int(e[0]), []):
			for cu in ev["curtains"]:
				var c0 := maxf(float(cu["a"][0]), la.x)
				var c1 := minf(float(cu["a"][1]), la.y)
				if c1 - c0 > 0.5:
					spills.append({"a": [c0, c1], "drop": float(cu["drop"])})
	var low := _low_clumps(d, ledge, id, face, m, la, evs) if not priv else []
	var low_top: Array = calm_out.duplicate(true) if priv else []
	var n := bays.size()
	return {
		"index": li, "id": id,
		"face": face, "m": m, "y": float(ledge.get("y", 0.0)), "lap": lap, "programme": programme(lap),
		"private": priv, "a": [la.x, la.y], "riser_h": float(ledge.get("riser_above", 0.0)),
		"seed": Plan.seed_d(d, id, "bays"),
		"events": evs, "clusters": groups, "walls": _pairs((lay.get("walls", {}) as Dictionary).get(li, [])),
		"calm": calm_out, "calm_share": calm_len / length,
		"windows": windows, "palms": palms, "curtains": curtains, "spills": spills, "uplights": uplights,
		"low_clumps": low, "low_top": low_top, "lit_area": lit_area,
		"bay_len": length / float(maxi(n, 1)), "spans": composition_d(d, face, m, la.x, la.y, id),
		"runs": _runs(bays), "bays": bays, "lit": lit, "groups": groups,
	}


## The planter's low clumps of a public ledge: clumps of 3-7 plants with bare coping between,
## about 60 % of its length, lush inside an event or a hanging-garden band, vines only in events.
static func _low_clumps(d: Dictionary, ledge: Dictionary, id: String, face: String, m: int, la: Vector2, evs: Array) -> Array:
	var rng := _rng(d, id, "low")
	var spans := composition_d(d, face, m, la.x, la.y, id)
	var out: Array = []
	var a := la.x + rng.randf_range(0.0, float(LOW_GAP[1]))
	while a < la.y - 1.0:
		var cl := rng.randf_range(float(LOW_LEN[0]), float(LOW_LEN[1]))
		cl = minf(cl, la.y - a)
		if cl < 2.0:
			break
		var mid := a + cl * 0.5
		var ev_i := -1
		for k in evs.size():
			if mid >= float(evs[k]["a"][0]) and mid <= float(evs[k]["a"][1]):
				ev_i = k
				break
		var lush := ev_i >= 0 or _span_pattern(spans, mid) == HANGING
		out.append({"a": [a, a + cl], "n": clampi(roundi(cl / LOW_PLANT_M), int(CLUMP_N[0]), int(CLUMP_N[1])),
			"setting": "lush" if lush else "normal", "flowers": rng.randf() < FLOWER_P,
			"vines": ev_i >= 0, "event": ev_i})
		a += cl + rng.randf_range(float(LOW_GAP[0]), float(LOW_GAP[1]))
	return out


## The old bay grid with words from the events (see the header). Bays are about
## constants.flat_bay long; the first bay is 0.5-1.5 bays by level so neighbouring levels never
## share their grid.
static func _bays(d: Dictionary, ledge: Dictionary, id: String, _private: bool, _lap: int, evs: Array) -> Array:
	var la := _a_of(ledge)
	var length := la.y - la.x
	if length <= 0.0:
		return []
	var bay := float(Plan.table_d(d, "constants").get("flat_bay", BAY_DEFAULT))
	var n := maxi(1, roundi(length / maxf(bay, 1.0)))
	var bl := length / float(n)
	var face := String(ledge.get("face", ""))
	var m := int(ledge.get("m", 0))
	var edges: Array = [la.x]
	if n > 1:
		var f := fposmod(float(m) * GRID_STEP + float(Plan.seed_d(d, face, "grid") % 1000) / 1000.0, 1.0)
		for j in range(1, n):
			edges.append(la.x + bl * (0.5 + f) + bl * float(j - 1))
	edges.append(la.y)
	var spans := composition_d(d, face, m, la.x, la.y, id)
	var rng := _rng(d, id, "bays")
	var out: Array = []
	var run := -1
	var last_key := -2
	for j in n:
		var a0 := float(edges[j])
		var a1 := float(edges[j + 1])
		var mid := (a0 + a1) * 0.5
		var best := -1
		var best_ov := BAY_EVENT_MIN
		for k in evs.size():
			var ov := minf(a1, float(evs[k]["a"][1])) - maxf(a0, float(evs[k]["a"][0]))
			if ov >= best_ov:
				best_ov = ov
				best = k
		if best != last_key:
			run += 1
			last_key = best
		var word := WORD_BLANK
		var door := false
		var door_a := NAN
		var window_a := NAN
		var lit := false
		var palm := false
		var flowers := false
		var pergola := false
		var house := false
		if best >= 0:
			var ev: Dictionary = evs[best]
			var kind := String(ev["kind"])
			house = kind != GARDEN
			if kind == HOUSE or kind == TERRACE:
				var near := NAN
				for s in ev["windows"]:
					var sa := float(s["a"])
					if sa >= a0 and sa < a1 and (is_nan(near) or absf(sa - mid) < absf(near - mid)):
						near = sa
				if not is_nan(near):
					word = WORD_FLAT
					window_a = near
					lit = bool(ev["lit"])
				var da := float(ev["door_a"])
				if not is_nan(da) and da >= a0 and da < a1:
					word = WORD_FLAT
					door = true
					door_a = da
			elif kind == LOGGIA_EV:
				var op: Array = ev["opening"]
				if op.size() >= 2:
					var oc := (float(op[0]) + float(op[1])) * 0.5
					if oc >= a0 and oc < a1:
						word = WORD_LOGGIA
						window_a = oc
						lit = bool(ev["lit"])
			if word == WORD_BLANK:
				for cu in ev["curtains"]:
					if minf(a1, float(cu["a"][1])) - maxf(a0, float(cu["a"][0])) >= BAY_EVENT_MIN:
						word = WORD_VINE
						break
			var ps: Array = ev["palms"]
			if not ps.is_empty():
				var pc := 0.0
				for p in ps:
					pc += float(p["a"])
				pc /= float(ps.size())
				palm = pc >= a0 and pc < a1
			for cl in ev["clumps"]:
				var cm := (float(cl["a"][0]) + float(cl["a"][1])) * 0.5
				if bool(cl["flowers"]) and cm >= a0 and cm < a1:
					flowers = true
			var pg: Array = ev["pergola"]
			if pg.size() >= 2 and minf(a1, float(pg[1])) - maxf(a0, float(pg[0])) >= BAY_EVENT_MIN:
				pergola = true
		out.append({
			"i": j, "word": word, "a": [a0, a1], "mid": mid, "seed": rng.randi(),
			"pattern": _span_pattern(spans, mid), "run": run, "house": house, "lit": lit, "door": door,
			"door_a": door_a, "window_a": window_a, "porch": lit and door, "palm": palm,
			"flowers": flowers, "pergola": pergola, "event": best,
		})
	return out


static func _runs(bays: Array) -> Array:
	var out: Array = []
	for bay in bays:
		var r := int(bay["run"])
		if out.is_empty() or int(out[-1]["run"]) != r:
			out.append({"run": r, "house": bool(bay["house"]), "i0": int(bay["i"]), "i1": int(bay["i"]) + 1,
				"pattern": String(bay["pattern"]), "a": [float(bay["a"][0]), float(bay["a"][1])]})
		else:
			out[-1]["i1"] = int(bay["i"]) + 1
			out[-1]["a"][1] = float(bay["a"][1])
	return out

# -------------------------------------------------------------------------------------------
# the layout of a face and lap: clusters and events

## The clusters and events of a face and lap (see the header). Pure and seeded.
static func layout_d(d: Dictionary, face: String, lap: int) -> Dictionary:
	var own := _ledges_of(d, face, lap)
	var priv := _private_set(d)
	var prog := programme(lap)
	var lay := {"face": face, "lap": lap, "levels": [], "ledges": own, "clusters": [], "groups": [],
		"events": {}, "walls": {}, "lit_count": 0, "candidates": 0}
	if own.is_empty():
		return lay
	# the levels of the lap and where their risers really stand
	var levels: Array = []
	for e in own:
		var mm := int(e[1].get("m", 0))
		if not levels.has(mm):
			levels.append(mm)
	levels.sort()
	var kof := {}
	for k in levels.size():
		kof[int(levels[k])] = k
	var cover := _cover_face(d, face)
	var glow := hall_glow_d(d, face)
	var walls := {}
	var avail: Array = []           # per level index: [Vector2, ...] spans of at least EVENT_MIN
	for k in levels.size():
		avail.append([])
	var by_level: Array = []
	for k in levels.size():
		by_level.append([])
	for e in own:
		var li := int(e[0])
		var l: Dictionary = e[1]
		var w := _walls(l, cover, glow)
		walls[li] = w
		var k := int(kof[int(l.get("m", 0))])
		by_level[k].append(e)
		for s in w:
			if s.y - s.x >= EVENT_MIN:
				avail[k].append(s)
	lay["levels"] = levels
	lay["walls"] = walls
	var ax := axis_a(d, face)
	var bands: Array = COMPOSITION.get(face, COMPOSITION["S"])
	var clusters := _clusters(d, face, lap, levels, avail, ax, bands)
	lay["clusters"] = clusters
	lay["groups"] = clusters
	# the events, cluster by cluster from the lowest
	var events := {}
	for e in own:
		events[int(e[0])] = []
	var slots := {}         # m -> [a, ...] every window slot placed so far
	var loggias := {}       # m -> [Vector2 opening, ...]
	var placed := {}        # m -> [Vector2 event range, ...]
	var lit_count := 0
	var cands := 0
	for c in clusters:
		var made := _cluster_events(d, face, lap, prog, c, levels, by_level, walls, events, slots, loggias, placed, priv, ax, bands)
		# light: one or two of the cluster's events with windows; some gardens uplit
		var lrng := _rng(d, String(c["id"]), "lit")
		var with_win: Array = []
		for ev in made:
			if not (ev["windows"] as Array).is_empty():
				with_win.append(ev)
		cands += with_win.size()
		_shuffle(with_win, lrng)
		var want := 2 if lrng.randf() < LIT_TWO_P else 1
		for i in mini(want, with_win.size()):
			with_win[i]["lit"] = true
			with_win[i]["uplit"] = true
			with_win[i]["porch"] = not is_nan(float(with_win[i]["door_a"]))
			if not bool(with_win[i]["porch"]):
				with_win[i]["porch_a"] = NAN
			lit_count += 1
		var p_up := float(GARDEN_UPLIT_P[0]) if with_win.is_empty() else float(GARDEN_UPLIT_P[1])
		for ev in made:
			if String(ev["kind"]) == GARDEN and lrng.randf() < p_up:
				ev["uplit"] = true
		c["events"] = made.size()
	for li in events:
		(events[li] as Array).sort_custom(func(p, q): return float(p["a"][0]) < float(q["a"][0]))
	lay["events"] = events
	lay["lit_count"] = lit_count
	lay["candidates"] = cands
	return lay


## Clusters of a face and lap: seeded patches on the field of (a, level), then one more in every
## calm run longer than FILL_GAP where the rules allow.
static func _clusters(d: Dictionary, face: String, lap: int, levels: Array, avail: Array, ax: float, bands: Array) -> Array:
	var rng := _rng(d, "%s%d" % [face, lap], "clusters")
	var out: Array = []
	var nl := levels.size()
	var total := 0.0
	var flat: Array = []        # [k, Vector2] for the weighted pick
	for k in nl:
		for s in avail[k]:
			total += s.y - s.x
			flat.append([k, s])
	if total < EVENT_MIN or nl == 0:
		return out
	var per := rng.randf_range(float(CLUSTER_PER_M[0]), float(CLUSTER_PER_M[1]))
	var n := maxi(1, roundi(total / (per * minf(CLUSTER_BAND, float(nl)))))
	var tries := 0
	while out.size() < n and tries < n * CLUSTER_TRIES:
		tries += 1
		var t := rng.randf() * total
		var sel: Array = flat[-1]
		for f in flat:
			t -= (f[1] as Vector2).y - (f[1] as Vector2).x
			if t <= 0.0:
				sel = f
				break
		var k := int(sel[0])
		var s: Vector2 = sel[1]
		var cpos := rng.randf_range(s.x, s.y)
		var w := rng.randf_range(float(CLUSTER_W[0]), float(CLUSTER_W[1]))
		var h := mini(rng.randi_range(int(CLUSTER_H[0]), int(CLUSTER_H[1])), nl)
		var pat := _pattern_plain(d, face, int(levels[k]), cpos, ax, bands)
		if rng.randf() >= float(CLUSTER_TAKE.get(pat, 1.0)):
			continue
		var k0 := clampi(k - rng.randi_range(0, h - 1), 0, nl - h)
		var c := _cluster(cpos, w, k0, k0 + h - 1, levels)
		if _cluster_ok(c, out):
			out.append(c)
	# fill the long calm runs
	for k in nl:
		for s in avail[k]:
			for _r in FILL_ROUNDS:
				var taken: Array = []
				for c in out:
					if k >= int(c["k0"]) and k <= int(c["k1"]):
						taken.append(Vector2(float(c["a"][0]) - CLUSTER_GAP, float(c["a"][1]) + CLUSTER_GAP))
				var best := Vector2.ZERO
				for f in _minus([s], taken):
					if f.y - f.x > best.y - best.x:
						best = f
				if (best.y - best.x) + 2.0 * CLUSTER_GAP < FILL_GAP or best.y - best.x < EVENT_MIN:
					break
				var w := minf(rng.randf_range(float(CLUSTER_W[0]), float(CLUSTER_W[1])), best.y - best.x)
				var cpos := rng.randf_range(best.x + w * 0.5, maxf(best.x + w * 0.5, best.y - w * 0.5))
				var got := {}
				for h in [2, 3, 1]:
					for k0 in [k, k - 1, k - int(h) + 1]:
						if int(k0) < 0 or int(k0) + int(h) - 1 >= nl:
							continue
						var c := _cluster(cpos, w, int(k0), int(k0) + int(h) - 1, levels)
						if _cluster_ok(c, out):
							got = c
							break
					if not got.is_empty():
						break
				if got.is_empty():
					break
				out.append(got)
	out.sort_custom(func(p, q): return int(p["k0"]) < int(q["k0"]) or (int(p["k0"]) == int(q["k0"]) and float(p["a"][0]) < float(q["a"][0])))
	for i in out.size():
		out[i]["id"] = "%s%d#%d" % [face, lap, i]
	return out


static func _cluster(cpos: float, w: float, k0: int, k1: int, levels: Array) -> Dictionary:
	return {"id": "", "a": [cpos - w * 0.5, cpos + w * 0.5], "c": cpos, "k0": k0, "k1": k1,
		"m": [int(levels[k0]), int(levels[k1])], "events": 0}


## A new cluster keeps CLUSTER_GAP from every cluster sharing a level, and overlaps a cluster on a
## touching level by at most CLUSTER_TOUCH of the narrower (no tall columns of places).
static func _cluster_ok(c: Dictionary, out: Array) -> bool:
	var a0 := float(c["a"][0])
	var a1 := float(c["a"][1])
	var k0 := int(c["k0"])
	var k1 := int(c["k1"])
	for o in out:
		var o0 := float(o["a"][0])
		var o1 := float(o["a"][1])
		var gap := maxf(o0 - a1, a0 - o1)
		var share := not (k1 < int(o["k0"]) or int(o["k1"]) < k0)
		if share and gap < CLUSTER_GAP:
			return false
		var touch := k1 + 1 == int(o["k0"]) or int(o["k1"]) + 1 == k0
		if touch and -gap > CLUSTER_TOUCH * minf(a1 - a0, o1 - o0):
			return false
	return true


## The events of one cluster, level by level, staggered; added to events (ledge index -> list),
## slots and loggias. Returns the events made.
static func _cluster_events(d: Dictionary, face: String, lap: int, prog: String, c: Dictionary, levels: Array, by_level: Array, walls: Dictionary, events: Dictionary, slots: Dictionary, loggias: Dictionary, placed: Dictionary, priv: Dictionary, ax: float, bands: Array) -> Array:
	var rng := _rng(d, String(c["id"]), "events")
	var ca0 := float(c["a"][0])
	var ca1 := float(c["a"][1])
	var h := int(c["k1"]) - int(c["k0"]) + 1
	var bnd := maxf(0.0, (ca1 - ca0 - EVENT_SPREAD) * 0.5)
	# the stagger: successive levels 6-15 m apart, never back to the place two levels down
	var offs: Array = []
	for j in h:
		var o := 0.0
		if j == 0:
			o = rng.randf_range(-bnd, bnd)
		else:
			var prev := float(offs[j - 1])
			var found := false
			for _t in SHIFT_TRIES:
				var cand := prev + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(float(EVENT_SHIFT[0]), float(EVENT_SHIFT[1]))
				if absf(cand) > bnd + EVENT_LOOSE:
					continue
				if j >= 2 and absf(cand - float(offs[j - 2])) < float(EVENT_SHIFT[0]):
					continue
				o = cand
				found = true
				break
			if not found:
				o = prev + (-1.0 if prev > 0.0 else 1.0) * rng.randf_range(float(EVENT_SHIFT[0]), float(EVENT_SHIFT[1]))
		offs.append(o)
	var made: Array = []
	for j in h:
		var k := int(c["k0"]) + j
		var m := int(levels[k])
		var e_c := float(c["c"]) + float(offs[j])
		# the wall span of this level that overlaps the cluster most
		var best_li := -1
		var best_s := Vector2.ZERO
		var best_ov := 0.0
		for e in by_level[k]:
			for s in walls[int(e[0])]:
				var ov := minf(s.y, ca1 + EVENT_LOOSE) - maxf(s.x, ca0 - EVENT_LOOSE)
				if ov > best_ov:
					best_ov = ov
					best_li = int(e[0])
					best_s = s
		if best_li < 0:
			continue
		var l: Dictionary = Plan.items_d(d, "ledges")[best_li]
		var is_priv := priv.has(best_li)
		var riser := float(l.get("riser_above", 0.0))
		var pat := _pattern_plain(d, face, m, clampf(e_c, best_s.x, best_s.y), ax, bands)
		var kind := _event_kind(rng, pat, prog, is_priv, riser)
		var ln := minf(rng.randf_range(float(EVENT_LEN[kind][0]), float(EVENT_LEN[kind][1])), best_s.y - best_s.x)
		if ln < EVENT_MIN:
			continue
		var a0 := clampf(e_c - ln * 0.5, best_s.x, best_s.y - ln)
		var a1 := a0 + ln
		var mine: Array = events[best_li]
		var clash := false
		var used := ln
		for o in mine:
			used += float(o["len"])
			if a1 + EVENT_KEEP > float(o["a"][0]) and float(o["a"][1]) + EVENT_KEEP > a0:
				clash = true
		var la := _a_of(l)
		if clash or used > (1.0 - CALM_MIN) * (la.y - la.x):
			continue
		if _column(placed, m, a0, a1) > COLUMN_MAX:
			continue
		var ev := _event(rng, kind, a0, a1, riser, is_priv)
		if kind == LOGGIA_EV:
			# at most two loggias per 100 m of a run, never over a loggia on the level below
			var near := 0
			for o in mine:
				if String(o["kind"]) == LOGGIA_EV and absf(float(o["mid"]) - float(ev["mid"])) < 100.0:
					near += 1
			var below := false
			for op in loggias.get(m - 1, []):
				if op.y > float(ev["opening"][0]) and op.x < float(ev["opening"][1]):
					below = true
			if near >= LOGGIA_PER_100 or below:
				ev = _event(rng, TERRACE if is_priv else HOUSE, a0, a1, riser, is_priv)
		_unstack(ev, slots, m)
		ev["id"] = "%s/%d" % [String(c["id"]), j]
		ev["cluster"] = String(c["id"])
		ev["m"] = m
		ev["ledge"] = best_li
		mine.append(ev)
		made.append(ev)
		if not placed.has(m):
			placed[m] = []
		placed[m].append(Vector2(a0, a1))
		if not slots.has(m):
			slots[m] = []
		for s in ev["windows"]:
			slots[m].append(float(s["a"]))
		if String(ev["kind"]) == LOGGIA_EV:
			if not loggias.has(m):
				loggias[m] = []
			loggias[m].append(Vector2(float(ev["opening"][0]), float(ev["opening"][1])))
	return made


## The number of successive levels, the new event's included, whose events overlap each other in a
## column (each overlapping the one next to it by COLUMN_OVERLAP of the shorter).
static func _column(placed: Dictionary, m: int, a0: float, a1: float) -> int:
	var n := 1
	for dir in [-1, 1]:
		var r := Vector2(a0, a1)
		var mm := m + int(dir)
		while true:
			var hit := Vector2.ZERO
			for q in placed.get(mm, []):
				var ov := minf(r.y, q.y) - maxf(r.x, q.x)
				if ov > COLUMN_OVERLAP * minf(r.y - r.x, q.y - q.x):
					hit = q
					break
			if hit == Vector2.ZERO:
				break
			n += 1
			r = hit
			mm += int(dir)
	return n


static func _event_kind(rng: RandomNumberGenerator, pat: String, prog: String, is_priv: bool, riser: float) -> String:
	if riser < MIN_RISER or minf(SLOT_H_MAX, riser - SLOT_SILL - SLOT_HEAD) < SLOT_H_MIN:
		return GARDEN
	var base: Dictionary = EVENT_KINDS.get(pat, EVENT_KINDS["gallery"])
	var keys: Array = []
	var ws: Array = []
	var room := HOUSE
	var room_w := float(base["house"])
	if is_priv:
		room = TERRACE
		room_w += float(PRIVATE_TERRACE_PLUS)
	var lw := float(base["loggia"])
	var gw := float(base["garden"])
	if prog == "lawns":
		gw *= LAWNS_GARDEN
	elif prog == "villas":
		lw *= VILLAS_ROOMS
		if is_priv:
			room_w *= VILLAS_ROOMS
	for kv in [[room, room_w], [LOGGIA_EV, lw], [GARDEN, gw]]:
		if float(kv[1]) > 0.0:
			keys.append(kv[0])
			ws.append(float(kv[1]))
	return String(keys[_pick(rng, ws)])


## One event from [a0, a1] (see THE EVENT in the header). The palm group stands at one end (side),
## the windows or the opening beside it, a curtain over the palm end.
static func _event(rng: RandomNumberGenerator, kind: String, a0: float, a1: float, riser: float, is_priv: bool) -> Dictionary:
	var ln := a1 - a0
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var ev := {
		"id": "", "kind": kind, "cluster": "", "m": 0, "ledge": -1, "a": [a0, a1], "mid": (a0 + a1) * 0.5,
		"len": ln, "side": side, "lit": false, "uplit": false, "windows": [], "door_a": NAN,
		"porch": false, "porch_a": NAN, "opening": [], "open_floor": OPEN_FLOOR, "open_h": 0.0,
		"piers": [], "palms": [], "clumps": [], "curtains": [], "uplight": [], "pergola": [], "pots": [],
		"seed": rng.randi(),
	}
	var pz := rng.randf_range(float(PALM_ZONE[0]), float(PALM_ZONE[1]))
	var zone := _from_end(a0, a1, side, 0.5, pz)
	var slot_h := minf(SLOT_H_MAX, riser - SLOT_SILL - SLOT_HEAD)
	var open_h := minf(OPEN_H_MAX, riser - OPEN_FLOOR - OPEN_TOP)
	var windows: Array = []
	if kind == HOUSE or (kind == TERRACE and rng.randf() >= TERRACE_OPEN_P):
		var n := _pick(rng, SLOT_N)
		var sw := rng.randf_range(float(SLOT_W[0]), float(SLOT_W[1]))
		var pier := rng.randf_range(float(SLOT_PIER[0]), float(SLOT_PIER[1]))
		var door := kind == HOUSE and not is_priv
		var pre := float(DOOR_PAD[0]) + DOOR_W + float(DOOR_PAD[1]) if door else GROUP_PAD
		while n > 2 and 0.5 + pz + pre + float(n - 1) * (sw + pier) + sw + 0.8 > ln:
			n -= 1
		var off := 0.5 + pz
		if door:
			var dr := _from_end(a0, a1, side, off + float(DOOR_PAD[0]), DOOR_W)
			ev["door_a"] = (dr.x + dr.y) * 0.5
			ev["porch_a"] = float(ev["door_a"]) + side * PORCH_OFF
		off += pre
		var gw := float(n - 1) * (sw + pier) + sw
		var gr := _from_end(a0, a1, side, off, gw)
		for i in n:
			windows.append({"a": gr.x + sw * 0.5 + float(i) * (sw + pier), "w": sw, "sill": SLOT_SILL, "h": slot_h})
		if kind == TERRACE:
			_terrace_furniture(rng, ev, gr, side, a0, a1)
	elif kind == LOGGIA_EV or kind == TERRACE:
		var wo := rng.randf_range(float(OPEN_W[0]), maxf(float(OPEN_W[0]), minf(float(OPEN_W[1]), ln - pz - 1.5)))
		var orr := _from_end(a0, a1, side, 0.5 + pz + 1.0, wo)
		var o0 := maxf(orr.x, a0 + 0.3)
		var o1 := minf(orr.y, a1 - 0.3)
		ev["opening"] = [o0, o1]
		ev["open_h"] = open_h
		var piers: Array = []
		if o1 - o0 < OPEN_PIER2:
			piers.append(o0 + (o1 - o0) * rng.randf_range(0.42, 0.58))
		else:
			piers.append(o0 + (o1 - o0) * rng.randf_range(0.28, 0.38))
			piers.append(o0 + (o1 - o0) * rng.randf_range(0.62, 0.72))
		ev["piers"] = piers
		var cuts: Array = [o0] + piers + [o1]
		for i in cuts.size() - 1:
			windows.append({"a": (float(cuts[i]) + float(cuts[i + 1])) * 0.5, "w": rng.randf_range(float(BACK_SLOT_W[0]), float(BACK_SLOT_W[1])),
				"sill": OPEN_FLOOR, "h": maxf(open_h - 0.6, 0.0)})
		if kind == TERRACE:
			_terrace_furniture(rng, ev, Vector2(o0, o1), side, a0, a1)
	else:
		# a garden: the palm group near the middle
		var zc := (a0 + a1) * 0.5 + rng.randf_range(-ln / 6.0, ln / 6.0)
		zone = Vector2(zc - pz * 0.5, zc + pz * 0.5)
	ev["windows"] = windows
	# the palm group, its clump and its uplight
	var n_p := _pick(rng, PALM_N)
	var gaps: Array = []
	var span := 0.0
	for i in n_p - 1:
		var g := rng.randf_range(float(PALM_GAP[0]), float(PALM_GAP[1]))
		gaps.append(g)
		span += g
	var pa := rng.randf_range(zone.x, maxf(zone.x, zone.y - span))
	var palms: Array = []
	for i in n_p:
		palms.append({"a": pa, "h": rng.randf_range(float(PALM_H[0]), float(PALM_H[1])), "crown": rng.randf_range(float(PALM_CROWN[0]), float(PALM_CROWN[1]))})
		if i < n_p - 1:
			pa += float(gaps[i])
	ev["palms"] = palms
	ev["uplight"] = [[zone.x - UPLIGHT_PAD, zone.y + UPLIGHT_PAD]]
	var clumps: Array = [{"a": [zone.x, zone.y], "n": rng.randi_range(int(CLUMP_N[0]), int(CLUMP_N[1])), "flowers": rng.randf() < FLOWER_P}]
	if kind == GARDEN:
		for _i in rng.randi_range(1, 2):
			var cl := rng.randf_range(float(CLUMP_LEN[0]), float(CLUMP_LEN[1]))
			var c0 := rng.randf_range(a0, maxf(a0, a1 - cl))
			clumps.append({"a": [c0, c0 + cl], "n": rng.randi_range(int(CLUMP_N[0]), int(CLUMP_N[1])), "flowers": rng.randf() < FLOWER_P})
	ev["clumps"] = clumps
	# heavy curtains from the planter above
	var cmax := riser * CURTAIN_RISER
	var curtains: Array = []
	if kind == GARDEN:
		var k := 2 if rng.randf() < 1.0 / 3.0 else 1
		for i in k:
			var cw := minf(rng.randf_range(float(CURTAIN_W[0]), float(CURTAIN_W[1])), ln + CURTAIN_OVER if k == 1 else ln * 0.5 + 1.0)
			var c0 := rng.randf_range(a0 - 2.0, maxf(a0 - 2.0, a1 + 2.0 - cw)) if k == 1 else a0 - 1.0 + float(i) * (ln * 0.5 + 1.0)
			curtains.append({"a": [c0, c0 + cw], "drop": minf(rng.randf_range(float(CURTAIN_DROP[0]), float(CURTAIN_DROP[1])), cmax)})
	elif kind == HOUSE or rng.randf() < ROOM_CURTAIN_P:
		var cw := rng.randf_range(float(CURTAIN_W_HOUSE[0]), float(CURTAIN_W_HOUSE[1]))
		var c0 := 0.0
		var c1 := 0.0
		var op: Array = ev["opening"]
		if side > 0.0:
			c0 = a0 - rng.randf_range(0.0, CURTAIN_OVER)
			c1 = c0 + cw
			var lim := INF
			for s in windows:
				lim = minf(lim, float(s["a"]) - float(s["w"]) * 0.5)
			if op.size() >= 2:
				lim = minf(lim, float(op[0]))
			c1 = minf(c1, lim - CURTAIN_CLEAR)
		else:
			c1 = a1 + rng.randf_range(0.0, CURTAIN_OVER)
			c0 = c1 - cw
			var lim2 := -INF
			for s in windows:
				lim2 = maxf(lim2, float(s["a"]) + float(s["w"]) * 0.5)
			if op.size() >= 2:
				lim2 = maxf(lim2, float(op[1]))
			c0 = maxf(c0, lim2 + CURTAIN_CLEAR)
		if c1 - c0 >= CURTAIN_MIN:
			curtains.append({"a": [c0, c1], "drop": minf(rng.randf_range(float(CURTAIN_DROP[0]), float(CURTAIN_DROP[1])), cmax)})
	ev["curtains"] = curtains
	return ev


## A pergola run or big pots in front of a terrace's window group or opening (g: its a range).
static func _terrace_furniture(rng: RandomNumberGenerator, ev: Dictionary, g: Vector2, _side: float, a0: float, a1: float) -> void:
	if rng.randf() < TERRACE_PERGOLA_P:
		ev["pergola"] = [maxf(g.x - 1.5, a0), minf(g.y + 1.5, a1)]
	else:
		var pots: Array = []
		for _i in rng.randi_range(int(POTS[0]), int(POTS[1])):
			pots.append(rng.randf_range(g.x, g.y))
		pots.sort()
		ev["pots"] = pots


## [lo, hi] of a part `length` long that starts `off` from the event's palm end.
static func _from_end(a0: float, a1: float, side: float, off: float, length: float) -> Vector2:
	if side > 0.0:
		return Vector2(a0 + off, a0 + off + length)
	return Vector2(a1 - off - length, a1 - off)


## No window in a column of three ledges: if a slot of the new event would complete one, the event
## is mirrored about its middle; slots that still would are left out.
static func _unstack(ev: Dictionary, slots: Dictionary, m: int) -> void:
	if (ev["windows"] as Array).is_empty():
		return
	var bad := false
	for s in ev["windows"]:
		if _stack_bad(float(s["a"]), slots, m):
			bad = true
			break
	if bad:
		_mirror(ev)
	var keep: Array = []
	for s in ev["windows"]:
		if not _stack_bad(float(s["a"]), slots, m):
			keep.append(s)
	ev["windows"] = keep


static func _stack_bad(a: float, slots: Dictionary, m: int) -> bool:
	var t2 := 2.0 * STACK_A
	return (_has_slot(slots, m - 2, a, STACK_A) and _has_slot(slots, m - 1, a, t2)) \
		or (_has_slot(slots, m - 1, a, STACK_A) and _has_slot(slots, m + 1, a, t2)) \
		or (_has_slot(slots, m + 1, a, STACK_A) and _has_slot(slots, m + 2, a, STACK_A))


static func _has_slot(slots: Dictionary, m: int, a: float, tol: float) -> bool:
	for x in slots.get(m, []):
		if absf(float(x) - a) < tol:
			return true
	return false


static func _mirror(ev: Dictionary) -> void:
	var mid := float(ev["mid"])
	for s in ev["windows"]:
		s["a"] = 2.0 * mid - float(s["a"])
	for p in ev["palms"]:
		p["a"] = 2.0 * mid - float(p["a"])
	for key in ["door_a", "porch_a"]:
		if not is_nan(float(ev[key])):
			ev[key] = 2.0 * mid - float(ev[key])
	for cu in ev["curtains"]:
		cu["a"] = [2.0 * mid - float(cu["a"][1]), 2.0 * mid - float(cu["a"][0])]
	for cl in ev["clumps"]:
		cl["a"] = [2.0 * mid - float(cl["a"][1]), 2.0 * mid - float(cl["a"][0])]
	var ups: Array = []
	for u in ev["uplight"]:
		ups.append([2.0 * mid - float(u[1]), 2.0 * mid - float(u[0])])
	ev["uplight"] = ups
	for key2 in ["opening", "pergola"]:
		var r: Array = ev[key2]
		if r.size() >= 2:
			ev[key2] = [2.0 * mid - float(r[1]), 2.0 * mid - float(r[0])]
	var piers: Array = []
	for p in ev["piers"]:
		piers.append(2.0 * mid - float(p))
	piers.sort()
	ev["piers"] = piers
	var pots: Array = []
	for p in ev["pots"]:
		pots.append(2.0 * mid - float(p))
	pots.sort()
	ev["pots"] = pots
	ev["side"] = -float(ev["side"])


## Where the risers of a face stand: {tops: {m: [Vector2]}, cuts: {m: [Vector2]}} (the treads of
## level m and the cuts through tier m), from the ledges, strips and cuts of the face.
static func _cover_face(d: Dictionary, face: String) -> Dictionary:
	var tops := {}
	var cuts := {}
	for l in Plan.items_d(d, "ledges"):
		if String(l.get("face", "")) == face:
			var mm := int(l.get("m", -1))
			if not tops.has(mm):
				tops[mm] = []
			tops[mm].append(_a_of(l))
	for s in Plan.items_d(d, "strips"):
		if String(s.get("face", "")) == face:
			var mm := int(s.get("m", -1))
			if not tops.has(mm):
				tops[mm] = []
			tops[mm].append(_a_of(s))
	for c in Plan.items_d(d, "cuts"):
		if String(c.get("face", "")) != face:
			continue
		var c0 := minf(float(c.get("a0", 0.0)), float(c.get("a1", 0.0))) - EDGE
		var c1 := maxf(float(c.get("a0", 0.0)), float(c.get("a1", 0.0))) + EDGE
		for mm in range(int(c.get("m0", 0)), int(c.get("m1", -1)) + 1):
			if not cuts.has(mm):
				cuts[mm] = []
			cuts[mm].append(Vector2(c0, c1))
	return {"tops": tops, "cuts": cuts}


## The standing riser of a ledge: inside its a range, under a tread of the level above, clear of
## the cuts of its tier and of the hall fronts' glow, each end EDGE inside.
static func _walls(l: Dictionary, cover: Dictionary, glow: Array) -> Array:
	var m := int(l.get("m", 0))
	var la := _a_of(l)
	var spans: Array = []
	for t in (cover["tops"] as Dictionary).get(m + 1, []):
		var lo := maxf(la.x, t.x) + EDGE
		var hi := minf(la.y, t.y) - EDGE
		if hi > lo:
			spans.append(Vector2(lo, hi))
	var cuts: Array = ((cover["cuts"] as Dictionary).get(m, []) as Array).duplicate()
	var y0 := float(l.get("y", 0.0))
	var y1 := y0 + float(l.get("riser_above", 0.0))
	for g in glow:
		if y1 >= float(g["y"][0]) and y0 <= float(g["y"][1]):
			cuts.append(Vector2(float(g["a"][0]), float(g["a"][1])))
	var out := _minus(spans, cuts)
	out.sort_custom(func(p, q): return p.x < q.x)
	return out


## spans minus cuts (Vector2 a ranges), pieces under 0.05 m dropped.
static func _minus(spans: Array, cuts: Array) -> Array:
	var parts: Array = spans.duplicate()
	for c in cuts:
		var nxt: Array = []
		for p in parts:
			if c.y <= p.x or c.x >= p.y:
				nxt.append(p)
			else:
				if c.x > p.x:
					nxt.append(Vector2(p.x, c.x))
				if c.y < p.y:
					nxt.append(Vector2(c.y, p.y))
		parts = nxt
	var out: Array = []
	for p in parts:
		if p.y - p.x > 0.05:
			out.append(p)
	return out


static func _pairs(vs: Array) -> Array:
	var out: Array = []
	for v in vs:
		out.append([v.x, v.y])
	return out


## The layout of a face and lap, worked out once per job: kept in the ctx's metadata, with its
## check line as a job note.
static func _layout_ctx(ctx, face: String, lap: int) -> Dictionary:
	var key := StringName("patterns_layout_%s_%d" % [face, lap])
	if ctx.has_meta(key):
		return ctx.get_meta(key)
	var t0 := Time.get_ticks_usec()
	var lay := layout_d(ctx.data, face, lap)
	var us := Time.get_ticks_usec() - t0
	ctx.set_meta(key, lay)
	ctx.note("%s (layout %.1f ms)" % [check_line(check_layout(ctx.data, lay)), float(us) / 1000.0])
	return lay

# -------------------------------------------------------------------------------------------
# the composition of a face (DESIGN 5.1)

## The face's bands over [a0, a1] of level m, as [[a0, a1, pattern], ...] in a order. id seeds
## the soft border shifts (one draw per border and ledge).
static func composition_d(d: Dictionary, face: String, m: int, a0: float, a1: float, id: String) -> Array:
	var bands: Array = COMPOSITION.get(face, COMPOSITION["S"])
	var ax := axis_a(d, face)
	var ext := _extent(d, face, m, a0, a1)
	var rng := _rng(d, id, "borders")
	var jit: Array = []
	for k in bands.size():
		jit.append(0.0 if k == 0 else (rng.randf() * 2.0 - 1.0) * BORDER_JITTER)
	var cuts: Array = [a0, a1]
	for k in range(1, bands.size()):
		var t := float(bands[k][1]) + float(jit[k])
		for c in [ax + t * (ext.y - ax), ax - t * (ax - ext.x)]:
			if c > a0 and c < a1:
				cuts.append(c)
	cuts.sort()
	var out: Array = []
	for i in cuts.size() - 1:
		var c0 := float(cuts[i])
		var c1 := float(cuts[i + 1])
		if c1 - c0 < 0.01:
			continue
		var p := _pattern_at(face, bands, jit, ax, ext, (c0 + c1) * 0.5)
		if not out.is_empty() and String(out[-1][2]) == p:
			out[-1][1] = c1
		else:
			out.append([c0, c1, p])
	return out


static func _pattern_at(face: String, bands: Array, jit: Array, ax: float, ext: Vector2, a: float) -> String:
	var t := 0.0
	if a >= ax:
		t = (a - ax) / maxf(ext.y - ax, 1.0)
	else:
		t = (ax - a) / maxf(ax - ext.x, 1.0)
	var k := 0
	for j in range(1, bands.size()):
		if t >= float(bands[j][1]) + float(jit[j]):
			k = j
	# the corner band of some faces stands only at the corner shared with the previous face,
	# which is the low-a end (a runs along the walking direction, from the previous face)
	if k == bands.size() - 1 and k > 0 and CORNER_PREV_ONLY.has(face) and a >= ax:
		k -= 1
	return String(bands[k][0])


## The pattern at a on level m without the per-ledge border shift (the layout's choice).
static func _pattern_plain(d: Dictionary, face: String, m: int, a: float, ax: float, bands: Array) -> String:
	var jit: Array = []
	for _k in bands.size():
		jit.append(0.0)
	return _pattern_at(face, bands, jit, ax, _extent(d, face, m, a, a), a)


static func _span_pattern(spans: Array, a: float) -> String:
	for s in spans:
		if a >= float(s[0]) and a <= float(s[1]):
			return String(s[2])
	return String(spans[-1][2]) if not spans.is_empty() else GALLERY


## The level's a extent on the face (levels.a_extent), widened to hold [a0, a1].
static func _extent(d: Dictionary, face: String, m: int, a0: float, a1: float) -> Vector2:
	var ext = Plan.table_d(Plan.table_d(d, "levels"), "a_extent").get(face, [])
	var lo := a0
	var hi := a1
	if ext is Array and m >= 0 and m < ext.size() and ext[m] is Array and (ext[m] as Array).size() >= 2:
		lo = minf(lo, float(ext[m][0]))
		hi = maxf(hi, float(ext[m][1]))
	return Vector2(lo, hi)


## The a of the face's axis: the halls standing on it, else the bridge landing highest on one of
## its streets, else the stair band that climbs highest, else 0.
static func axis_a(d: Dictionary, face: String) -> float:
	var acc := 0.0
	var n := 0
	for h in Plan.items_d(d, "halls"):
		if _hall_face(d, h) == face:
			var xr = h.get("x", [0.0, 0.0])
			acc += Plan.AR_d(d, face, Vector2((float(xr[0]) + float(xr[1])) * 0.5, float(h.get("z_front", 0.0)))).x
			n += 1
	if n > 0:
		return acc / float(n)
	var best_y := -INF
	var best_a := NAN
	for br in Plan.items_d(d, "bridges"):
		var to := Plan.by_id_d(d, "strips", String(br.get("to", "")))
		var rc = br.get("rect", null)
		if to.is_empty() or String(to.get("face", "")) != face or not (rc is Array):
			continue
		if float(br.get("y", 0.0)) > best_y:
			best_y = float(br.get("y", 0.0))
			best_a = Plan.AR_d(d, face, Vector2((float(rc[0]) + float(rc[1])) * 0.5, (float(rc[2]) + float(rc[3])) * 0.5)).x
	if not is_nan(best_a):
		return best_a
	for run in Plan.table_d(d, "bands").get("runs", []):
		if String(run.get("face", "")) == face and float(run.get("top_y", 0.0)) > best_y:
			best_y = float(run.get("top_y", 0.0))
			best_a = float(run.get("a", 0.0))
	return 0.0 if is_nan(best_a) else best_a


## The face a hall stands on: the face its front centre lies farthest out from.
static func _hall_face(d: Dictionary, h: Dictionary) -> String:
	var xr = h.get("x", [0.0, 0.0])
	var q := Vector2((float(xr[0]) + float(xr[1])) * 0.5, float(h.get("z_front", 0.0)))
	var best := ""
	var best_r := -INF
	for f in Plan.FACES:
		var r := Plan.AR_d(d, f, q).y
		if r > best_r:
			best_r = r
			best = f
	return best


## The lap a level of a face belongs to: the lap of the highest street of that face below it
## (0 below the face's first street).
static func lap_of(d: Dictionary, face: String, m: int) -> int:
	var best := -1
	var lap := 0
	for s in Plan.items_d(d, "strips"):
		if String(s.get("face", "")) != face:
			continue
		var sm := int(s.get("m", -1))
		if sm < m and sm > best:
			best = sm
			lap = int(s.get("lap", 0))
	return lap


static func programme(lap: int) -> String:
	return PROGRAMME[clampi(lap, 0, PROGRAMME.size() - 1)]


static func arcade_kind(lap: int) -> String:
	return ARCADE[clampi(lap, 0, ARCADE.size() - 1)]


## The clusters of a face and lap (the old lit groups): [{id, a: [a0, a1], m: [m0, m1], c, ...}].
static func lit_groups_d(d: Dictionary, face: String, lap: int, _own = null) -> Array:
	return layout_d(d, face, lap)["clusters"]


## The glow of the hall fronts on a face: [{a: [a0, a1], y: [y0, y1]}, ...] with their margins.
static func hall_glow_d(d: Dictionary, face: String) -> Array:
	var out: Array = []
	for h in Plan.items_d(d, "halls"):
		if _hall_face(d, h) != face:
			continue
		var xr = h.get("x", null)
		if not (xr is Array):
			continue
		var zf := float(h.get("z_front", 0.0))
		var p0 := Plan.AR_d(d, face, Vector2(float(xr[0]), zf))
		var p1 := Plan.AR_d(d, face, Vector2(float(xr[1]), zf))
		var y0 := float(h.get("y0", 0.0))
		var y1 := float(Plan.table_d(h, "gable").get("crest_y", h.get("y1", y0)))
		out.append({"a": [minf(p0.x, p1.x) - GLOW_MARGIN, maxf(p0.x, p1.x) + GLOW_MARGIN], "y": [y0, y1 + GLOW_ABOVE]})
	return out

# ===========================================================================================
# streets (DESIGN 5.3)
# ===========================================================================================

## The street plan of ctx.piece (see the header): the whole street's plan, keeping the shops the
## piece owns and the things whose a lies inside its a range. {} when the piece has no street.
static func street(ctx) -> Dictionary:
	var sid = ctx.piece.get("strip", null)
	if not (sid is String) or String(sid) == "":
		return {}
	var full := _street_ctx(ctx, String(sid))
	if full.is_empty():
		return {}
	var out := full.duplicate()
	var mine := {}
	var ow = ctx.piece.get("owns", {})
	if ow is Dictionary:
		for i in ow.get("shops", []):
			mine[int(i)] = true
	var shops: Array = []
	for s in full["shops"]:
		if mine.has(int(s["index"])):
			shops.append(s)
	out["shops"] = shops
	var lo: float = ctx.a_clip.x
	var hi: float = ctx.a_clip.y
	for key in ["lamps", "benches", "gates", "umbrellas", "islands", "planters"]:
		var kept: Array = []
		for it in full.get(key, []):
			if float(it["a"]) >= lo and float(it["a"]) < hi:
				kept.append(it)
		out[key] = kept
	var ter: Array = []
	for t in full.get("terraces", []):
		var tm := (float(t["a"][0]) + float(t["a"][1])) * 0.5
		if tm >= lo and tm < hi:
			ter.append(t)
	out["terraces"] = ter
	for key2 in ["kiosk", "clock"]:
		var it2: Dictionary = full.get(key2, {})
		out[key2] = it2 if not it2.is_empty() and float(it2["a"]) >= lo and float(it2["a"]) < hi else {}
	var pg: Array = []
	for r in full["pergolas"]:
		var a0 := maxf(float(r[0]), lo)
		var a1 := minf(float(r[1]), hi)
		if a1 > a0:
			pg.append([a0, a1])
	out["pergolas"] = pg
	return out


## The plan entry of one shops[] item (the shop the composer hands to street.shop), {} if the
## shop has no front on a street.
static func shop_front(ctx, s: Dictionary) -> Dictionary:
	var p0 = s.get("p0", null)
	if p0 == null:
		return {}
	var full := _street_ctx(ctx, String(s.get("floor", "")))
	for e in full.get("shops", []):
		var o: Dictionary = Plan.items_d(ctx.data, "shops")[int(e["index"])]
		if is_same(o, s) or str(o.get("p0", null)) == str(p0):
			return e
	return {}


static func _street_ctx(ctx, strip_id: String) -> Dictionary:
	var key := StringName("patterns_street_" + strip_id)
	if ctx.has_meta(key):
		return ctx.get_meta(key)
	var t0 := Time.get_ticks_usec()
	var st := street_d(ctx.data, strip_id)
	var us := Time.get_ticks_usec() - t0
	ctx.set_meta(key, st)
	if not st.is_empty():
		ctx.note("%s (plan %.1f ms)" % [check_street_line(check_street(st)), float(us) / 1000.0])
	return st


## The plan of a whole street (strip id): see the header.
static func street_d(d: Dictionary, strip_id: String) -> Dictionary:
	var s := Plan.by_id_d(d, "strips", strip_id)
	if s.is_empty():
		return {}
	var face := String(s.get("face", ""))
	var lap := int(s.get("lap", 0))
	var y := float(s.get("y", 0.0))
	var rr = s.get("r", [0.0, 0.0])
	var r_in := float(rr[0])
	var r_out := float(rr[1])
	var params := Plan.table_d(d, "params")
	var planter := float(params.get("edge_planter", 0.0))
	var arcade := float(params.get("arcade", 0.0))
	var r_af := r_in + arcade
	var r_walk := r_out - planter
	var third := (r_walk - r_af) / 3.0
	var walk_r := Vector2(r_af + third, r_af + 2.0 * third)
	var lvl := _rect_a(d, face, s.get("level_rect", null), _a_of(s))
	var lamp_r := r_walk - LAMP_IN
	var bench_r := r_walk - BENCH_IN
	var prog := programme(lap)
	var kinds = Plan.table_d(Plan.table_d(d, "laps"), str(lap)).get("kinds", [])
	var has_shops: bool = kinds is Array and not (kinds as Array).is_empty()
	var out_n := Plan.out_n_d(d, face)
	# shops in a order, with their fronts, names and doors
	var shops: Array = []
	var all_shops := Plan.items_d(d, "shops")
	for i in all_shops.size():
		var sh: Dictionary = all_shops[i]
		if String(sh.get("floor", "")) != strip_id or not (sh.get("p0", null) is Array):
			continue
		var q0 := Plan.AR_d(d, face, Vector2(float(sh["p0"][0]), float(sh["p0"][2])))
		var q1 := Plan.AR_d(d, face, Vector2(float(sh["p1"][0]), float(sh["p1"][2])))
		shops.append({"index": i, "kind": String(sh.get("kind", "")), "a": [minf(q0.x, q1.x), maxf(q0.x, q1.x)],
			"w": absf(q1.x - q0.x), "h": float(sh.get("h", 0.0))})
	shops.sort_custom(func(p, q): return float(p["a"][0]) < float(q["a"][0]))
	_fronts(d, strip_id, lap, shops)
	# where nothing may stand: doors, band and bridge mouths
	var doors: Array = []
	for sh in shops:
		doors.append_array(sh["doors"])
	for h in Plan.items_d(d, "halls"):
		if _hall_face(d, h) != face or absf(float(h.get("y0", -1.0)) - y) > 0.5:
			continue
		for dx in h.get("doors", []):
			doors.append(Plan.AR_d(d, face, Vector2(float(dx), float(h.get("z_front", 0.0)))).x)
	var mouths := _mouths(d, face, strip_id)
	var rng := _rng(d, strip_id, "street")
	# cafe terraces and their umbrellas
	var terraces: Array = []
	var umbrellas: Array = []
	for sh in shops:
		if not bool(sh["umbrellas"]):
			continue
		var t0 := float(sh["a"][0]) + TERRACE_IN
		var t1 := float(sh["a"][1]) - TERRACE_IN
		if t1 - t0 < 2.0:
			continue
		var k := maxi(1, floori((t1 - t0) / UMBRELLA_STEP))
		var tables: Array = []
		var prev_a := NAN
		for j in k:
			var ua := t0 + (t1 - t0) * (float(j) + 0.5) / float(k) + rng.randf_range(-UMBRELLA_JITTER, UMBRELLA_JITTER)
			var u := _spot(d, face, ua, r_af + UMBRELLA_OUT, y, "umbrella")
			u["shop"] = int(sh["index"])
			umbrellas.append(u)
			tables.append({"a": ua, "r": r_af + UMBRELLA_OUT, "p": u["p"], "umbrella": true})
			if not is_nan(prev_a) and rng.randf() < TABLE_EXTRA_P:
				var ta := (prev_a + ua) * 0.5
				tables.append({"a": ta, "r": r_af + TABLE_OUT, "p": Plan.P_d(d, face, ta, r_af + TABLE_OUT, y), "umbrella": false})
			prev_a = ua
		terraces.append({"shop": int(sh["index"]), "a": [t0, t1], "r": [r_af + float(TERRACE_R[0]), r_af + float(TERRACE_R[1])], "tables": tables})
	var lamps: Array = []
	var lamp_groups: Array = []
	var gaps: Array = []
	var gates: Array = []
	if prog == "villas":
		gates = _gates(d, face, y, r_in, lvl, mouths, rng)
		for g in gates:
			for sd in [-1.0, 1.0]:
				var ga: float = float(g["a"]) + float(sd) * GATE_LAMP
				var gl := _spot(d, face, ga, r_in + 1.0, y, "gate_lamp")
				gl["group"] = -1
				gl["setback"] = 0.0
				lamps.append(gl)
	else:
		var lr := _lamps(d, face, y, lamp_r, lvl, doors, mouths, rng)
		lamps = lr["lamps"]
		lamp_groups = lr["groups"]
		gaps = lr["gaps"]
	# the gaps' fillers: one kiosk per street (laps with shops), palm islands and bench groups
	var islands: Array = []
	var benches: Array = []
	var kiosk := {}
	var facing := -out_n
	if not gaps.is_empty():
		var big: Array = []
		for gi in gaps.size():
			if float(gaps[gi]["a"][1]) - float(gaps[gi]["a"][0]) >= GAP_FILL_MIN:
				big.append(gi)
		var kg := -1
		if has_shops and not big.is_empty():
			var aim := rng.randf_range(lvl.x, lvl.y)
			for gi in big:
				var gm := (float(gaps[gi]["a"][0]) + float(gaps[gi]["a"][1])) * 0.5
				if kg < 0 or absf(gm - aim) < absf((float(gaps[kg]["a"][0]) + float(gaps[kg]["a"][1])) * 0.5 - aim):
					kg = gi
		for gi in big:
			var g: Dictionary = gaps[gi]
			var gm := (float(g["a"][0]) + float(g["a"][1])) * 0.5
			if gi == kg and _free(gm, 1.5, [], mouths):
				kiosk = _spot(d, face, gm, r_walk - KIOSK_IN, y, "kiosk")
				kiosk["facing"] = facing
				g["fill"] = "kiosk"
				continue
			if prog != "villas" and rng.randf() < ISLAND_P:
				for dt in ISLAND_TRY:
					var a := gm + float(dt)
					if a - ISLAND_LEN * 0.5 < lvl.x + 1.0 or a + ISLAND_LEN * 0.5 > lvl.y - 1.0:
						continue
					if not _free(a, ISLAND_LEN * 0.5, [], mouths):
						continue
					var isl := _spot(d, face, a, r_walk - ISLAND_D * 0.5, y, "island")
					isl["len"] = ISLAND_LEN
					isl["depth"] = ISLAND_D
					islands.append(isl)
					g["fill"] = "island"
					break
				if String(g["fill"]) != "":
					continue
			var nb := _pick(rng, BENCH_GROUP)
			var placed := 0
			for j in nb:
				var ba := gm + (float(j) - float(nb - 1) * 0.5) * BENCH_STEP
				if _free(ba, BENCH_HALF, [], mouths):
					var bn := _spot(d, face, ba, bench_r, y, "bench")
					bn["facing"] = facing
					bn["where"] = "edge"
					bn["group"] = gi
					benches.append(bn)
					placed += 1
			if placed > 0:
				g["fill"] = "bench"
	# the clock: at a cafe terrace's end, else beside a stair head; never in the lamp line
	var clock := {}
	if prog != "villas":
		var cands: Array = []
		for t in terraces:
			for e in [float(t["a"][1]) + CLOCK_OFF, float(t["a"][0]) - CLOCK_OFF]:
				cands.append([e, float(CLOCK_R[0]), "cafe"])
		if cands.is_empty():
			for mo in mouths:
				for e in [mo.y + CLOCK_OFF, mo.x - CLOCK_OFF]:
					cands.append([e, float(CLOCK_R[1]), "stair"])
		for cd in cands:
			var ca := float(cd[0])
			if ca < lvl.x + 1.0 or ca > lvl.y - 1.0 or not _free(ca, CLOCK_KEEP - DOOR_CLEAR, doors, mouths):
				continue
			clock = _spot(d, face, ca, r_af + float(cd[1]), y, "clock")
			clock["at"] = String(cd[2])
			break
	# planters and benches staggered on the walk's middle third
	var planters: Array = []
	var keep: Array = []
	for t in terraces:
		keep.append(Vector2(float(t["a"][0]) - WALK_KEEP, float(t["a"][1]) + WALK_KEEP))
	if not clock.is_empty():
		keep.append(Vector2(float(clock["a"]) - WALK_KEEP, float(clock["a"]) + WALK_KEEP))
	for da in doors:
		keep.append(Vector2(float(da) - WALK_KEEP, float(da) + WALK_KEEP))
	for mo in mouths:
		keep.append(Vector2(mo.x - WALK_KEEP, mo.y + WALK_KEEP))
	var wa := lvl.x + rng.randf_range(float(WALK_FIRST[0]), float(WALK_FIRST[1]))
	var wside := 1.0 if rng.randf() < 0.5 else -1.0
	var wmid := (walk_r.x + walk_r.y) * 0.5
	while wa < lvl.y - 5.0:
		var blocked := false
		for kv in keep:
			if wa > kv.x and wa < kv.y:
				blocked = true
				break
		if not blocked:
			var wr := wmid + wside * rng.randf_range(float(WALK_SIDE[0]), float(WALK_SIDE[1])) * third
			if rng.randf() < WALK_PLANTER_P:
				var pl := _spot(d, face, wa, wr, y, "planter")
				pl["len"] = PLANTER_LEN
				pl["depth"] = PLANTER_D
				pl["palm"] = true
				planters.append(pl)
			else:
				var wb := _spot(d, face, wa, wr, y, "bench")
				wb["facing"] = out_n
				wb["where"] = "walk"
				wb["group"] = -1
				benches.append(wb)
			if rng.randf() < WALK_FLIP_P:
				wside = -wside
		wa += rng.randf_range(float(WALK_STEP[0]), float(WALK_STEP[1]))
	benches.sort_custom(func(p, q): return float(p["a"]) < float(q["a"]))
	var pergolas: Array = []
	if prog == "lawns" or prog == "villas":
		pergolas = _pergolas(lvl, doors, mouths, rng)
	return {
		"strip": strip_id, "face": face, "lap": lap, "y": y, "r": [r_in, r_out], "level_a": [lvl.x, lvl.y],
		"arcade": arcade_kind(lap), "programme": prog, "lamp_r": lamp_r, "bench_r": bench_r,
		"walk_r": [walk_r.x, walk_r.y], "has_shops": has_shops,
		"shops": shops, "lamps": lamps, "lamp_groups": lamp_groups, "gaps": gaps, "benches": benches,
		"islands": islands, "planters": planters, "terraces": terraces, "umbrellas": umbrellas,
		"kiosk": kiosk, "clock": clock, "gates": gates, "pergolas": pergolas,
	}


## Front types, names, doors and awnings of a street's shops (in a order). Neighbours always
## differ; a cafe kind always gets the cafe front, a kiosk kind the kiosk front.
static func _fronts(d: Dictionary, strip_id: String, lap: int, shops: Array) -> void:
	var rng := _rng(d, strip_id, "fronts")
	var used := {}
	var prev := ""
	for i in shops.size():
		var sh: Dictionary = shops[i]
		var adj_prev := i > 0 and absf(float(shops[i - 1]["a"][1]) - float(sh["a"][0])) < ADJ_TOL
		var t := _fixed_front(String(sh["kind"]))
		if t == "":
			var ban := {}
			if adj_prev:
				ban[prev] = true
			if i + 1 < shops.size() and absf(float(sh["a"][1]) - float(shops[i + 1]["a"][0])) < ADJ_TOL:
				ban[_fixed_front(String(shops[i + 1]["kind"]))] = true
			if float(sh["w"]) > KIOSK_MAX_W:
				ban["kiosk"] = true
			var keys: Array = []
			var ws: Array = []
			for f in FRONT_WEIGHTS:
				if not ban.has(f):
					keys.append(f)
					ws.append(FRONT_WEIGHTS[f])
			t = String(keys[_pick(rng, ws)]) if not keys.is_empty() else "wide"
		sh["front"] = t
		sh["same_as_neighbour"] = adj_prev and prev == t
		prev = t
		sh["name"] = _name(String(sh["kind"]), rng, used)
		var a0 := float(sh["a"][0])
		var a1 := float(sh["a"][1])
		var side := rng.randf() < 0.5
		match t:
			"wide":
				sh["doors"] = [a0 + 1.5 if side else a1 - 1.5]
				sh["door_w"] = 1.4
			"double", "cafe":
				sh["doors"] = [(a0 + a1) * 0.5]
				sh["door_w"] = 2.4
			_:
				sh["doors"] = [a0 + 1.0 if side else a1 - 1.0]
				sh["door_w"] = 1.0
		sh["umbrellas"] = t == "cafe"
		sh["awning"] = t == "cafe" or arcade_kind(lap) == "awnings" or rng.randf() < AWNING_P


static func _fixed_front(kind: String) -> String:
	if kind == "cafe" or kind == "tea room":
		return "cafe"
	if kind.contains("kiosk") or kind == "newsstand":
		return "kiosk"
	return ""


## An invented name for a shop kind, unique on its street where the list allows.
static func _name(kind: String, rng: RandomNumberGenerator, used: Dictionary) -> String:
	var names: Array = NAMES.get(kind, [kind.to_upper()])
	var k := rng.randi_range(0, names.size() - 1)
	for j in names.size():
		var n := String(names[(k + j) % names.size()])
		if not used.has(n):
			used[n] = true
			return n
	return String(names[k])


## The a ranges where a stair band or a bridge meets the street (nothing stands there).
static func _mouths(d: Dictionary, face: String, strip_id: String) -> Array:
	var out: Array = []
	var bands := Plan.table_d(d, "bands")
	var bw := float(bands.get("width", 0.0)) * 0.5 + JUNCTION_CLEAR
	for run in bands.get("runs", []):
		if String(run.get("face", "")) == face and (run.get("stops", []) as Array).has(strip_id):
			out.append(Vector2(float(run["a"]) - bw, float(run["a"]) + bw))
	for br in Plan.items_d(d, "bridges"):
		if String(br.get("to", "")) != strip_id and String(br.get("from", "")) != strip_id:
			continue
		var rc = br.get("rect", null)
		if rc is Array:
			var r := _rect_a(d, face, rc, Vector2.ZERO)
			out.append(Vector2(r.x - JUNCTION_CLEAR, r.y + JUNCTION_CLEAR))
	return out


static func _free(a: float, half: float, doors: Array, mouths: Array) -> bool:
	for da in doors:
		if absf(a - float(da)) < DOOR_CLEAR + half:
			return false
	for mo in mouths:
		if a + half > mo.x and a - half < mo.y:
			return false
	return true


## Street lamps along the level part in groups of 2-3, 8-12 m apart, a dark gap of 30-50 m
## between groups; some set back from the lamp line; none in front of a door or in a mouth.
## Returns {lamps, groups, gaps} (see the header).
static func _lamps(d: Dictionary, face: String, y: float, r: float, lvl: Vector2, doors: Array, mouths: Array, rng: RandomNumberGenerator) -> Dictionary:
	var lamps: Array = []
	var groups: Array = []
	var gaps: Array = []
	var a := lvl.x + rng.randf_range(float(LAMP_FIRST[0]), float(LAMP_FIRST[1]))
	var last := lvl.x
	while a < lvl.y - 2.0:
		var n := _pick(rng, LAMP_GROUP)
		var idx: Array = []
		var q := a
		for _k in n:
			var t := q
			while t < q + LAMP_SEARCH and not _free(t, 0.2, doors, mouths):
				t += 1.0
			if t >= lvl.y - 2.0 or not _free(t, 0.2, doors, mouths):
				break
			var sb := rng.randf_range(float(SETBACK[0]), float(SETBACK[1])) if rng.randf() < SETBACK_P else 0.0
			var lp := _spot(d, face, t, r - sb, y, "lamp")
			lp["group"] = groups.size()
			lp["setback"] = sb
			idx.append(lamps.size())
			lamps.append(lp)
			q = t + rng.randf_range(float(LAMP_STEP[0]), float(LAMP_STEP[1]))
		if idx.is_empty():
			a = maxf(q, a + LAMP_SEARCH)
			continue
		var g0 := float(lamps[int(idx[0])]["a"])
		var g1 := float(lamps[int(idx[-1])]["a"])
		if g0 - last > 0.5:
			gaps.append({"a": [last, g0], "fill": ""})
		groups.append({"a": [g0, g1], "lamps": idx})
		last = g1
		a = g1 + rng.randf_range(float(LAMP_GAP[0]), float(LAMP_GAP[1]))
	if lvl.y - last > 0.5:
		gaps.append({"a": [last, lvl.y], "fill": ""})
	# no straight line through all of them: if no lamp stands back, the second one does
	var any_back := false
	for lp in lamps:
		if float(lp["setback"]) > 0.0:
			any_back = true
	if not any_back and lamps.size() >= 3:
		var sb2 := float(SETBACK[0])
		var lp2: Dictionary = lamps[1]
		lamps[1] = _spot(d, face, float(lp2["a"]), r - sb2, y, "lamp")
		lamps[1]["group"] = int(lp2["group"])
		lamps[1]["setback"] = sb2
	return {"lamps": lamps, "groups": groups, "gaps": gaps}


## Villa gates (lap 5) along the riser, every 28-42 m, clear of the mouths.
static func _gates(d: Dictionary, face: String, y: float, r_in: float, lvl: Vector2, mouths: Array, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var a := lvl.x + rng.randf_range(float(GATE_FIRST[0]), float(GATE_FIRST[1]))
	while a < lvl.y - GATE_W:
		if _free(a, GATE_W, [], mouths):
			var g := _spot(d, face, a, r_in, y, "gate")
			g["w"] = GATE_W
			out.append(g)
		a += rng.randf_range(float(GATE_STEP[0]), float(GATE_STEP[1]))
	return out


## Pergola runs along the planter side (lawns and villa laps), with gaps, clear of the mouths and
## of the doors.
static func _pergolas(lvl: Vector2, doors: Array, mouths: Array, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var a := lvl.x + rng.randf_range(float(PERGOLA_GAP[0]), float(PERGOLA_GAP[1])) * 0.5
	while a < lvl.y - float(PERGOLA_LEN[0]):
		var a1 := minf(a + rng.randf_range(float(PERGOLA_LEN[0]), float(PERGOLA_LEN[1])), lvl.y - 2.0)
		var cut := a1
		for mo in mouths:
			if mo.x > a and mo.x < cut:
				cut = mo.x
		for da in doors:
			if float(da) - DOOR_CLEAR > a and float(da) - DOOR_CLEAR < cut:
				cut = float(da) - DOOR_CLEAR
		if cut - a >= 6.0 and _free((a + cut) * 0.5, (cut - a) * 0.5, [], mouths):
			out.append([a, cut])
		a = maxf(cut, a + 1.0) + rng.randf_range(float(PERGOLA_GAP[0]), float(PERGOLA_GAP[1]))
	return out


static func _spot(d: Dictionary, face: String, a: float, r: float, y: float, kind: String) -> Dictionary:
	return {"a": a, "r": r, "y": y, "p": Plan.P_d(d, face, a, r, y), "kind": kind}

# ===========================================================================================
# checks
# ===========================================================================================

## The numbers of one face and lap (check_layout of layout_d).
static func check_face_lap(d: Dictionary, face: String, lap: int) -> Dictionary:
	return check_layout(d, layout_d(d, face, lap))


## The expected lit-window share of a face and lap: {face, lap, lit_area (m2), riser_area (m2,
## the ledges' risers), share (lit over riser area), lit_events, windows}. The view's share is
## smaller (the frame holds sky, streets and other faces): measure it with lit_share.py.
static func lit_share_d(d: Dictionary, face: String, lap: int) -> Dictionary:
	var r := check_layout(d, layout_d(d, face, lap))
	return {"face": face, "lap": lap, "lit_area": r["lit_area"], "riser_area": r["riser_area"],
		"share": r["lit_share"], "lit_events": r["lit"], "windows": r["windows"]}


## The numbers of a layout: clusters, events by kind, calm share per ledge run (runs of 30 m or
## more), events per 100 m, calm gaps between events, the largest count of equal steps in a row
## (event middles, palm groups and curtains along every run), window stacks (pairs on neighbouring
## ledges within STACK_A, columns of three), loggias over loggias, the expected lit share.
static func check_layout(d: Dictionary, lay: Dictionary) -> Dictionary:
	var kinds := {"house": 0, "loggia": 0, "garden": 0, "terrace": 0}
	var calm_min := 1.0
	var calm_sum := 0.0
	var calm_n := 0
	var calm_low := 0
	var per100_sum := 0.0
	var per100_max := 0.0
	var gap_min := INF
	var gap_max := 0.0
	var eq := 0
	var lit_area := 0.0
	var riser_area := 0.0
	var n_lit := 0
	var n_up := 0
	var n_win := 0
	var n_ev := 0
	var pts: Array = []
	var logs: Array = []
	var evmap: Dictionary = lay.get("events", {})
	for e in lay.get("ledges", []):
		var l: Dictionary = e[1]
		var la := _a_of(l)
		var ln := la.y - la.x
		riser_area += ln * float(l.get("riser_above", 0.0))
		var evs: Array = evmap.get(int(e[0]), [])
		var used := 0.0
		var mids: Array = []
		var palm_c: Array = []
		var cur: Array = []
		for k in evs.size():
			var ev: Dictionary = evs[k]
			n_ev += 1
			kinds[String(ev["kind"])] = int(kinds.get(String(ev["kind"]), 0)) + 1
			used += float(ev["len"])
			mids.append(float(ev["mid"]))
			var ps: Array = ev["palms"]
			if not ps.is_empty():
				var pc := 0.0
				for p in ps:
					pc += float(p["a"])
				palm_c.append(pc / float(ps.size()))
			for cu in ev["curtains"]:
				cur.append(float(cu["a"][0]))
			if bool(ev["lit"]):
				n_lit += 1
				for s in ev["windows"]:
					lit_area += float(s["w"]) * float(s["h"])
			if bool(ev["uplit"]):
				n_up += 1
			for s in ev["windows"]:
				n_win += 1
				pts.append(Vector2(float(l.get("m", 0)), float(s["a"])))
			if String(ev["kind"]) == LOGGIA_EV and (ev["opening"] as Array).size() >= 2:
				logs.append([int(l.get("m", 0)), float(ev["opening"][0]), float(ev["opening"][1])])
			if k > 0:
				var gp := float(ev["a"][0]) - float(evs[k - 1]["a"][1])
				gap_min = minf(gap_min, gp)
				gap_max = maxf(gap_max, gp)
		if ln >= 30.0:
			var cs := 1.0 - used / ln
			calm_min = minf(calm_min, cs)
			calm_sum += cs
			calm_n += 1
			if cs < CALM_MIN - 0.005:
				calm_low += 1
			var p100 := float(evs.size()) / ln * 100.0
			per100_sum += p100
			per100_max = maxf(per100_max, p100)
		eq = maxi(eq, maxi(equal_steps(mids, 1.0), maxi(equal_steps(palm_c, 1.0), equal_steps(cur, 1.0))))
	var pairs := 0
	var cols := 0
	for p in pts:
		var up1 := false
		var up2 := false
		for q in pts:
			if absf(q.y - p.y) >= STACK_A:
				continue
			if is_equal_approx(q.x, p.x + 1.0):
				up1 = true
			elif is_equal_approx(q.x, p.x + 2.0):
				up2 = true
		if up1:
			pairs += 1
		if up1 and up2:
			cols += 1
	var log_stack := 0
	for p in logs:
		for q in logs:
			if int(q[0]) == int(p[0]) + 1 and float(q[2]) > float(p[1]) and float(q[1]) < float(p[2]):
				log_stack += 1
	var nlv := (lay.get("levels", []) as Array).size()
	return {
		"face": lay.get("face", ""), "lap": int(lay.get("lap", 0)), "levels": nlv,
		"ledges": (lay.get("ledges", []) as Array).size(), "clusters": (lay.get("clusters", []) as Array).size(),
		"events": n_ev, "kinds": kinds, "lit": n_lit, "uplit": n_up, "windows": n_win,
		"calm_min": calm_min, "calm_mean": calm_sum / float(maxi(calm_n, 1)), "calm_low": calm_low, "runs": calm_n,
		"per100_mean": per100_sum / float(maxi(calm_n, 1)), "per100_max": per100_max,
		"gap_min": 0.0 if gap_min == INF else gap_min, "gap_max": gap_max, "equal_steps": eq,
		"stack_pairs": pairs, "stack_columns": cols, "loggia_stacks": log_stack,
		"lit_area": lit_area, "riser_area": riser_area, "lit_share": 100.0 * lit_area / maxf(riser_area, 1.0),
	}


## The whole face, every lap: the per-lap results and their sums.
static func check_face(d: Dictionary, face: String) -> Dictionary:
	var laps: Array = []
	var top := 0
	for s in Plan.items_d(d, "strips"):
		if String(s.get("face", "")) == face:
			top = maxi(top, int(s.get("lap", 0)))
	var sum := {"face": face, "lap": -1, "clusters": 0, "events": 0, "lit": 0, "windows": 0, "stack_columns": 0,
		"loggia_stacks": 0, "calm_low": 0, "equal_steps": 0, "lit_area": 0.0, "riser_area": 0.0}
	for lap in range(0, top + 1):
		var r := check_face_lap(d, face, lap)
		if int(r["ledges"]) == 0:
			continue
		laps.append(r)
		for k in ["clusters", "events", "lit", "windows", "stack_columns", "loggia_stacks", "calm_low"]:
			sum[k] = int(sum[k]) + int(r[k])
		sum["equal_steps"] = maxi(int(sum["equal_steps"]), int(r["equal_steps"]))
		sum["lit_area"] = float(sum["lit_area"]) + float(r["lit_area"])
		sum["riser_area"] = float(sum["riser_area"]) + float(r["riser_area"])
	sum["laps"] = laps
	sum["lit_share"] = 100.0 * float(sum["lit_area"]) / maxf(float(sum["riser_area"]), 1.0)
	return sum


## One plain line for a check result (check_layout or check_face).
static func check_line(r: Dictionary) -> String:
	if int(r["lap"]) < 0:
		return "patterns face %s: %d clusters, %d events, %d lit, %d windows; columns of three %d, loggias over loggias %d, runs under %.0f %% calm %d; largest equal steps in a row %d; lit %.0f m2 of %.0f m2 riser = %.2f %%" % [
			String(r["face"]), int(r["clusters"]), int(r["events"]), int(r["lit"]), int(r["windows"]),
			int(r["stack_columns"]), int(r["loggia_stacks"]), 100.0 * CALM_MIN, int(r["calm_low"]),
			int(r["equal_steps"]), float(r["lit_area"]), float(r["riser_area"]), float(r["lit_share"])]
	var k: Dictionary = r["kinds"]
	return "patterns %s lap %d: %d levels, %d ledges, %d clusters, %d events (house %d, loggia %d, garden %d, terrace %d), %d lit, %d uplit, %d windows; calm per run min %.2f mean %.2f (%d of %d runs under %.2f); events per 100 m mean %.2f max %.2f; calm gaps %.0f-%.0f m; largest equal steps in a row %d; window pairs stacked within %.0f m %d, columns of three %d; loggias over loggias %d; lit %.0f m2 of %.0f m2 riser = %.2f %%" % [
		String(r["face"]), int(r["lap"]), int(r["levels"]), int(r["ledges"]), int(r["clusters"]), int(r["events"]),
		int(k.get("house", 0)), int(k.get("loggia", 0)), int(k.get("garden", 0)), int(k.get("terrace", 0)),
		int(r["lit"]), int(r["uplit"]), int(r["windows"]), float(r["calm_min"]), float(r["calm_mean"]),
		int(r["calm_low"]), int(r["runs"]), CALM_MIN, float(r["per100_mean"]), float(r["per100_max"]),
		float(r["gap_min"]), float(r["gap_max"]), int(r["equal_steps"]), STACK_A, int(r["stack_pairs"]),
		int(r["stack_columns"]), int(r["loggia_stacks"]), float(r["lit_area"]), float(r["riser_area"]), float(r["lit_share"])]


## The numbers of a whole street plan: lamps, groups and their sizes, steps inside groups, dark
## gaps, set-back lamps, the largest count of equal lamp steps in a row, the gaps' fillers, the
## walk's planters and benches with their steps, cafe tables, kiosk and clock.
static func check_street(st: Dictionary) -> Dictionary:
	var lamps: Array = st.get("lamps", [])
	var la: Array = []
	var back := 0
	for lp in lamps:
		la.append(float(lp["a"]))
		if float(lp.get("setback", 0.0)) > 0.0:
			back += 1
	var in_min := INF
	var in_max := 0.0
	var sizes: Array = []
	var groups: Array = st.get("lamp_groups", [])
	for g in groups:
		var ix: Array = g["lamps"]
		sizes.append(ix.size())
		for j in range(1, ix.size()):
			var s := float(lamps[int(ix[j])]["a"]) - float(lamps[int(ix[j - 1])]["a"])
			in_min = minf(in_min, s)
			in_max = maxf(in_max, s)
	var gap_min := INF
	var gap_max := 0.0
	for j in range(1, groups.size()):
		var gp := float(groups[j]["a"][0]) - float(groups[j - 1]["a"][1])
		gap_min = minf(gap_min, gp)
		gap_max = maxf(gap_max, gp)
	var fills := {"island": 0, "bench": 0, "kiosk": 0, "": 0}
	for g in st.get("gaps", []):
		fills[String(g["fill"])] = int(fills.get(String(g["fill"]), 0)) + 1
	var walk: Array = []
	for p in st.get("planters", []):
		walk.append(float(p["a"]))
	var wb := 0
	for b in st.get("benches", []):
		if String(b.get("where", "")) == "walk":
			walk.append(float(b["a"]))
			wb += 1
	var tables := 0
	for t in st.get("terraces", []):
		tables += (t["tables"] as Array).size()
	return {
		"strip": st.get("strip", ""), "programme": st.get("programme", ""), "lamps": lamps.size(),
		"groups": groups.size(), "group_sizes": sizes, "step_min": 0.0 if in_min == INF else in_min, "step_max": in_max,
		"gap_min": 0.0 if gap_min == INF else gap_min, "gap_max": gap_max, "setback": back,
		"equal_steps": equal_steps(la, 1.0), "fills": fills, "islands": (st.get("islands", []) as Array).size(),
		"planters": (st.get("planters", []) as Array).size(), "walk_benches": wb,
		"walk_equal_steps": equal_steps(walk, 1.0), "terraces": (st.get("terraces", []) as Array).size(), "tables": tables,
		"kiosk": 0 if (st.get("kiosk", {}) as Dictionary).is_empty() else 1,
		"clock": 0 if (st.get("clock", {}) as Dictionary).is_empty() else 1,
		"clock_at": String((st.get("clock", {}) as Dictionary).get("at", "")),
		"shops": (st.get("shops", []) as Array).size(),
	}


static func check_street_line(r: Dictionary) -> String:
	var f: Dictionary = r["fills"]
	return "patterns street %s (%s): %d shops; %d lamps in %d groups %s, steps in a group %.1f-%.1f m, dark gaps %.0f-%.0f m, %d set back, largest equal lamp steps in a row %d; gaps filled: %d islands, %d bench groups, %d kiosk, %d left; walk: %d planters, %d benches, largest equal steps in a row %d; %d cafe terraces with %d tables; kiosk %d, clock %d%s" % [
		String(r["strip"]), String(r["programme"]), int(r["shops"]), int(r["lamps"]), int(r["groups"]), str(r["group_sizes"]),
		float(r["step_min"]), float(r["step_max"]), float(r["gap_min"]), float(r["gap_max"]), int(r["setback"]),
		int(r["equal_steps"]), int(f.get("island", 0)), int(f.get("bench", 0)), int(f.get("kiosk", 0)), int(f.get("", 0)),
		int(r["planters"]), int(r["walk_benches"]), int(r["walk_equal_steps"]), int(r["terraces"]), int(r["tables"]),
		int(r["kiosk"]), int(r["clock"]), (" at a " + String(r["clock_at"])) if String(r["clock_at"]) != "" else ""]


## The largest count of equal steps in a row (two steps are equal within tol) between the sorted
## values xs: 0 for fewer than two values, 1 when no two neighbouring steps are equal.
static func equal_steps(xs: Array, tol: float) -> int:
	if xs.size() < 2:
		return 0
	var v := xs.duplicate()
	v.sort()
	var best := 1
	var run := 1
	var prev := float(v[1]) - float(v[0])
	for i in range(2, v.size()):
		var s := float(v[i]) - float(v[i - 1])
		if absf(s - prev) < tol:
			run += 1
		else:
			run = 1
		best = maxi(best, run)
		prev = s
	return best

# ===========================================================================================
# debug marks (--gardens-detail-debug=1; FULL pass only)
# ===========================================================================================

## For ctx.piece: on the riser above every owned ledge one flat slab per event coloured by its
## kind (house amber, loggia violet, garden green, terrace rust; calm stone gets nothing), a bright
## slab per lit window slot and a dark one per unlit slot, a dark door, a green bar per heavy
## curtain (its width and drop), a dark green post with a crown square per palm, a warm strip at the
## riser foot per uplight, low green strips on the planter for the low clumps; for the street: a
## box above every owned shop coloured by its front type, a post per lamp, a box per bench,
## planter, island, kiosk and clock, the cafe tables, gates and pergolas.
static func debug_marks(b, ctx) -> void:
	if ctx.pass_ != "full":
		return
	var d: Dictionary = ctx.data
	var ledges := Plan.items_d(d, "ledges")
	var ow = ctx.piece.get("owns", {})
	var seqs: Array = []
	if ow is Dictionary:
		for i in ow.get("ledges", []):
			var li := int(i)
			var l: Dictionary = ledges[li]
			var pl := plan(ctx, l, {"index": li, "id": Jobs.Ctx.ledge_id(l), "private": ctx.is_private(li)})
			_marks_ledge(b, ctx, l, pl)
			seqs.append(_seq_text(pl))
	if not seqs.is_empty():
		ctx.note("patterns ledges: " + " / ".join(PackedStringArray(seqs)))
	var st := street(ctx)
	if not st.is_empty():
		_marks_street(b, ctx, st)


## A ledge's events as text: id, then per event its kind letter, "*" when lit, "^" when uplit,
## and its a range.
static func _seq_text(pl: Dictionary) -> String:
	var s := String(pl.get("id", "?")) + (" private" if bool(pl.get("private", false)) else "")
	s += " calm %.2f:" % float(pl.get("calm_share", 1.0))
	for ev in pl.get("events", []):
		s += " %s%s%s[%d..%d]" % [String(ev["kind"]).substr(0, 1).to_upper(), "*" if bool(ev["lit"]) else "",
			"^" if bool(ev["uplit"]) else "", roundi(float(ev["a"][0])), roundi(float(ev["a"][1]))]
	return s


static func _mark(c: Color) -> Dictionary:
	return {"all": c, "fog": 0.0, "light": 0.0}


static func _marks_ledge(b, ctx, l: Dictionary, pl: Dictionary) -> void:
	var d: Dictionary = ctx.data
	var f := String(l.get("face", ctx.face))
	var m := int(l.get("m", 0))
	var yb := float(l.get("y", 0.0))
	var yt := yb + float(l.get("riser_above", 0.0))
	if yt - yb < 1.0:
		return
	var rb := float(l.get("r", 0.0)) - float(l.get("depth", 0.0))
	var rt := Plan.edge_d(d, f, m + 1)
	if is_nan(rt):
		rt = rb
	var h := yt - yb
	var lo: float = ctx.a_clip.x
	var hi: float = ctx.a_clip.y
	for ev in pl.get("events", []):
		var mid := float(ev["mid"])
		if mid < lo or mid >= hi:
			continue
		var a0 := float(ev["a"][0])
		var a1 := float(ev["a"][1])
		_riser_slab(b, d, f, a0, a1, rb, rt, yb, yt, yb + 0.12 * h, yb + 0.96 * h, MARK_OUT, _mark(MARK_KIND.get(String(ev["kind"]), Color.WHITE)))
		for s in ev["windows"]:
			var sa := float(s["a"])
			var hw := float(s["w"]) * 0.5
			var s0 := minf(yb + float(s["sill"]), yt - 0.2)
			var s1 := minf(s0 + float(s["h"]), yt - 0.1)
			_riser_slab(b, d, f, sa - hw, sa + hw, rb, rt, yb, yt, s0, s1, MARK_OUT + 0.12, _mark(MARK_LIT if bool(ev["lit"]) else MARK_DARK))
		var da := float(ev["door_a"])
		if not is_nan(da):
			_riser_slab(b, d, f, da - DOOR_W * 0.5, da + DOOR_W * 0.5, rb, rt, yb, yt, yb + 0.02, minf(yb + 3.0, yt - 0.1), MARK_OUT + 0.12, _mark(MARK_DOOR))
		for cu in ev["curtains"]:
			var c0 := float(cu["a"][0])
			var c1 := float(cu["a"][1])
			_riser_slab(b, d, f, c0, c1, rb, rt, yb, yt, maxf(yt - float(cu["drop"]), yb + 0.05), yt - 0.05, MARK_OUT + 0.24, _mark(MARK_CURTAIN))
		if bool(ev["uplit"]):
			for u in ev["uplight"]:
				_riser_slab(b, d, f, float(u[0]), float(u[1]), rb, rt, yb, yt, yb + 0.02, yb + 0.1 * h, MARK_OUT + 0.3, _mark(MARK_UPLIGHT))
		for p in ev["palms"]:
			var pa := float(p["a"])
			var ph := float(p["h"])
			var cr := float(p["crown"]) * 0.5
			var rp := rb + 1.2
			_abox(b, d, f, pa - 0.25, pa + 0.25, rp - 0.25, rp + 0.25, yb, yb + ph, _mark(MARK_PALM))
			_abox(b, d, f, pa - cr, pa + cr, rp - 0.3, rp + 0.3, yb + ph - 1.2, yb + ph, _mark(MARK_PALM))
	# the low clumps on the planter, at the ledge's outer edge
	var ro := float(l.get("r", 0.0))
	var top := yb + float(Plan.table_d(d, "surface_rules").get("planter_raise", 0.0))
	for cl in pl.get("low_clumps", []):
		var c0 := maxf(float(cl["a"][0]), lo)
		var c1 := minf(float(cl["a"][1]), hi)
		if c1 - c0 > 0.1:
			_abox(b, d, f, c0, c1, ro - 1.2, ro - 0.3, top + 0.05, top + (1.1 if String(cl["setting"]) == "lush" else 0.6), _mark(MARK_CLUMP))
	for lt in pl.get("low_top", []):
		var t0 := maxf(float(lt[0]), lo)
		var t1 := minf(float(lt[1]), hi)
		if t1 - t0 > 0.1:
			_abox(b, d, f, t0, t1, ro - 1.0, ro - 0.3, top + 0.05, top + 0.45, _mark(MARK_CLUMP))


static func _marks_street(b, ctx, st: Dictionary) -> void:
	var d: Dictionary = ctx.data
	var f := String(st["face"])
	var y := float(st["y"])
	var r_in := float(st["r"][0])
	for s in st["shops"]:
		var h := float(s["h"])
		var a0 := float(s["a"][0]) + 0.3
		var a1 := float(s["a"][1]) - 0.3
		_abox(b, d, f, a0, a1, r_in + 1.0, r_in + 1.6, y + h + 0.3, y + h + 1.3, _mark(MARK_FRONT.get(String(s["front"]), Color.WHITE)))
		var dw := float(s["door_w"]) * 0.5
		for da in s["doors"]:
			_abox(b, d, f, float(da) - dw, float(da) + dw, r_in + 0.8, r_in + 1.4, y + 0.1, y + 2.8, _mark(MARK_DOOR))
	for l in st["lamps"]:
		var a := float(l["a"])
		var r := float(l["r"])
		_abox(b, d, f, a - 0.2, a + 0.2, r - 0.2, r + 0.2, y + 0.05, y + 4.5, _mark(MARK_LAMP))
	for bn in st["benches"]:
		var a := float(bn["a"])
		var r := float(bn["r"])
		_abox(b, d, f, a - BENCH_HALF, a + BENCH_HALF, r - 0.3, r + 0.3, y + 0.05, y + 0.7, _mark(MARK_BENCH))
	for pl in st.get("planters", []):
		var a := float(pl["a"])
		var r := float(pl["r"])
		_abox(b, d, f, a - PLANTER_LEN * 0.5, a + PLANTER_LEN * 0.5, r - PLANTER_D * 0.5, r + PLANTER_D * 0.5, y + 0.05, y + 1.0, _mark(MARK_PLANTER))
		_abox(b, d, f, a - 0.2, a + 0.2, r - 0.2, r + 0.2, y + 1.0, y + 7.0, _mark(MARK_PALM))
	for isl in st.get("islands", []):
		var a := float(isl["a"])
		var r := float(isl["r"])
		_abox(b, d, f, a - ISLAND_LEN * 0.5, a + ISLAND_LEN * 0.5, r - ISLAND_D * 0.5, r + ISLAND_D * 0.5, y + 0.05, y + 1.2, _mark(MARK_PLANTER))
		_abox(b, d, f, a - 0.2, a + 0.2, r - 0.2, r + 0.2, y + 1.2, y + 8.0, _mark(MARK_PALM))
	var kk: Dictionary = st.get("kiosk", {})
	if not kk.is_empty():
		var a := float(kk["a"])
		var r := float(kk["r"])
		_abox(b, d, f, a - 1.3, a + 1.3, r - 0.9, r + 0.9, y + 0.05, y + 2.7, _mark(MARK_KIOSK))
	var ck: Dictionary = st.get("clock", {})
	if not ck.is_empty():
		var a := float(ck["a"])
		var r := float(ck["r"])
		_abox(b, d, f, a - 0.15, a + 0.15, r - 0.15, r + 0.15, y + 0.05, y + 3.6, _mark(MARK_CLOCK))
		_abox(b, d, f, a - 0.6, a + 0.6, r - 0.2, r + 0.2, y + 3.6, y + 4.6, _mark(MARK_CLOCK))
	for g in st["gates"]:
		var a := float(g["a"])
		_abox(b, d, f, a - GATE_W * 0.5, a + GATE_W * 0.5, r_in + 0.2, r_in + 0.8, y + 0.05, y + 3.5, _mark(MARK_GATE))
	var pr := float(st["lamp_r"]) - PERGOLA_DEPTH * 0.5
	for pg in st["pergolas"]:
		_abox(b, d, f, float(pg[0]), float(pg[1]), pr - 0.15, pr + 0.15, y + 3.0, y + 3.3, _mark(MARK_PERGOLA))
	for t in st.get("terraces", []):
		for tb in t["tables"]:
			var a := float(tb["a"])
			var r := float(tb["r"])
			if bool(tb["umbrella"]):
				_abox(b, d, f, a - 1.2, a + 1.2, r - 1.2, r + 1.2, y + 2.3, y + 2.5, _mark(MARK_UMBRELLA))
			_abox(b, d, f, a - 0.4, a + 0.4, r - 0.4, r + 0.4, y + 0.05, y + 0.75, _mark(MARK_BENCH))


## A closed slab in front of the riser that runs from (rb, yb) up to (rt, yt): over a0..a1 and
## y0..y1, `out` m in front of it, MARK_T thick.
static func _riser_slab(b, d: Dictionary, f: String, a0: float, a1: float, rb: float, rt: float, yb: float, yt: float, y0: float, y1: float, out: float, sh) -> void:
	if y1 - y0 < 0.01 or a1 - a0 < 0.01:
		return
	var r0 := lerpf(rb, rt, (y0 - yb) / (yt - yb))
	var r1 := lerpf(rb, rt, (y1 - yb) / (yt - yb))
	var o0 := out
	var o1 := out + MARK_T
	_hexa(b, [
		Plan.P_d(d, f, a0, r0 + o0, y0), Plan.P_d(d, f, a1, r0 + o0, y0), Plan.P_d(d, f, a1, r0 + o1, y0), Plan.P_d(d, f, a0, r0 + o1, y0),
		Plan.P_d(d, f, a0, r1 + o0, y1), Plan.P_d(d, f, a1, r1 + o0, y1), Plan.P_d(d, f, a1, r1 + o1, y1), Plan.P_d(d, f, a0, r1 + o1, y1),
	], sh)


## A closed box in the face frame: a0..a1, r0..r1, y0..y1.
static func _abox(b, d: Dictionary, f: String, a0: float, a1: float, r0: float, r1: float, y0: float, y1: float, sh) -> void:
	_hexa(b, [
		Plan.P_d(d, f, a0, r0, y0), Plan.P_d(d, f, a1, r0, y0), Plan.P_d(d, f, a1, r1, y0), Plan.P_d(d, f, a0, r1, y0),
		Plan.P_d(d, f, a0, r0, y1), Plan.P_d(d, f, a1, r0, y1), Plan.P_d(d, f, a1, r1, y1), Plan.P_d(d, f, a0, r1, y1),
	], sh)


## A closed hexahedron: corners 0-3 round the bottom, 4-7 above them. Each face gets its normal
## pointing away from the centre.
static func _hexa(b, v: Array, sh) -> void:
	var c := Vector3.ZERO
	for p in v:
		c += p
	c /= 8.0
	for fc in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		var p0: Vector3 = v[fc[0]]
		var p1: Vector3 = v[fc[1]]
		var p2: Vector3 = v[fc[2]]
		var p3: Vector3 = v[fc[3]]
		var n := (p1 - p0).cross(p3 - p0)
		if n.length() < 1e-9:
			n = (p2 - p1).cross(p0 - p1)
		n = n.normalized()
		if n.dot((p0 + p1 + p2 + p3) * 0.25 - c) < 0.0:
			n = -n
		b.quad(p0, p1, p2, p3, sh, n)

# ===========================================================================================
# helpers
# ===========================================================================================

static func _rng(d: Dictionary, id, salt) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = Plan.seed_d(d, id, salt)
	return r


## Index drawn from weights (index = value; zero weights never drawn). 0 if all are zero.
static func _pick(rng: RandomNumberGenerator, w: Array) -> int:
	var sum := 0.0
	for x in w:
		sum += float(x)
	if sum <= 0.0:
		return 0
	var t := rng.randf() * sum
	for i in w.size():
		t -= float(w[i])
		if t < 0.0:
			return i
	return w.size() - 1


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t


static func _a_of(it: Dictionary) -> Vector2:
	var a = it.get("a", [0.0, 0.0])
	if not (a is Array) or a.size() < 2:
		return Vector2.ZERO
	return Vector2(minf(float(a[0]), float(a[1])), maxf(float(a[0]), float(a[1])))


## The a range of a plan rect [x0, x1, z0, z1] on face f; def when the rect is missing.
static func _rect_a(d: Dictionary, f: String, rc, def: Vector2) -> Vector2:
	if not (rc is Array) or rc.size() < 4:
		return def
	var p0 := Plan.AR_d(d, f, Vector2(float(rc[0]), float(rc[2])))
	var p1 := Plan.AR_d(d, f, Vector2(float(rc[1]), float(rc[3])))
	return Vector2(minf(p0.x, p1.x), maxf(p0.x, p1.x))


## [[index, ledge], ...] of the ledges of a face and lap, in data order.
static func _ledges_of(d: Dictionary, face: String, lap: int) -> Array:
	var lap_at := {}              # m -> lap, worked out once per level
	var out: Array = []
	var ls := Plan.items_d(d, "ledges")
	for i in ls.size():
		var l: Dictionary = ls[i]
		if String(l.get("face", "")) != face:
			continue
		var m := int(l.get("m", 0))
		if not lap_at.has(m):
			lap_at[m] = lap_of(d, face, m)
		if int(lap_at[m]) == lap:
			out.append([i, l])
	return out


static func _private_set(d: Dictionary) -> Dictionary:
	var out := {}
	for i in Plan.game_d(d, "private_ledges"):
		out[int(i)] = true
	return out
