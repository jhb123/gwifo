--[[
Detector classes: what tells one kind of interferometer from another. Every class
follows the same rules, a vertex chamber with two straight, perpendicular arms of beam
tube that end in end stations, and differs in its parts and its scale.

Pure data, shared by the control stage and the calibration scripts.

  vertex, end_station, tube, laser, recorder   entity names. The vertex chamber and
                    the end station are square and the same size.
  metres_per_tile   length of arm that one tile stands for, in the strain and the vacuum
  min_arm, max_arm  tiles of tube and pump chambers in an arm
  default_arm       arm length of a demo or a kit when none is given
  tube_diameter     m
  leak_per_tile     air leaking in, Torr L/s
  permeation_per_tile  water coming through rubber seals, Torr L/s, or nil
  needs_configuration  whether it locks only with input test masses and a power-recycling
                    mirror in its vertex chamber
  limits            the best value of a technology parameter that the class's parts can
                    use (shared/techtree.lua limit_params), or nil
  free_stages       isolation stages the bare suspension gives, before any stack
  lamps             whether status lamps are drawn along the arms
  unit              what the pressure profile measures distance in, "km" or "m"
  text              suffix of the messages worded for this class, or ""
  chamber_pumps     pumps that stand beside the chambers, or nil if they go in line
  pump_tee          volume and wall area of a pump chamber's tile, relative to a tube's
  chamber_volume    L
  chamber_area      gas-emitting surface in a chamber, cm^2
]]

local D = {}

D.classes = {
  -- Kilometre-scale observatories. LIGO's tube is 48 in. (1.22 m) in diameter
  -- (LIGO-M890001 table IV-D-2), and its air leaks are at most 3e-11 Torr L/s per 2 km
  -- module after leak checking (section IV.D.2). A test-mass chamber is about 30 m^3
  -- (the HAM and BSC chambers are 2.5 m across), and its isolation stacks and optics
  -- outgas as well as its walls; both that and the size of a pump tee are game choices.
  km = {
    vertex = "gw-vertex-chamber", end_station = "gw-end-station", tube = "gw-beam-tube",
    laser = "gw-laser", recorder = "gw-data-recorder",
    metres_per_tile = 20, unit = "km", text = "",
    free_stages = 0, lamps = true,
    needs_configuration = true,  -- the parts of initial LIGO (2.2), scripts/detector/fittings.lua
    min_arm = 8,
    max_arm = 2000,          -- 40 km: Cosmic Explorer
    default_arm = 24,
    tube_diameter = 1.22,
    leak_per_tile = 3e-11 / 100,
    pump_tee = 1.2,
    chamber_volume = 30000,
    chamber_area = 6e5 * 3,
  },
  -- Laboratory prototypes: hand-built, 1x1 parts. The real ones had arms of 1.5 m (MIT)
  -- to 40 m (Caltech), so a tile is 1 m, the factory's own scale. The tube's width, and
  -- the chamber's volume and gas-emitting surface, are game choices.
  --
  -- Two things keep a prototype from rivalling a kilometre detector, however long it is.
  -- 1. Its tube is bolted together with rubber O-rings, one a metre. Atmospheric water
  --    permeates about 1e-7 mbar L/s through a Viton ring 6 cm across (Chiggiato,
  --    "Outgassing properties of vacuum materials for particle accelerators",
  --    arXiv:2006.07124, section 6.2): 4e-9 Torr L/s per cm of seal, for ever. Air is
  --    taken as a tenth of that (game choice). A tube pumped only from its ends then has
  --    a pressure that grows with the square of its length, whatever the pumps. The same
  --    source limits a Viton seal to about 150 C, so the 200 C bake is not for it.
  -- 2. Its small chambers hold only small mirrors (1.6 kg, a game choice), on simple
  --    suspensions, without active platforms. Gas and light push a light mirror about.
  prototype = {
    vertex = "gw-prototype-vertex-chamber", end_station = "gw-prototype-end-chamber",
    tube = "gw-prototype-beam-tube", laser = "gw-prototype-laser",
    recorder = "gw-prototype-data-box",
    metres_per_tile = 1, unit = "m", text = "-prototype",
    free_stages = 1,         -- the pendulum
    lamps = false,
    min_arm = 3,
    max_arm = 2000,          -- the vacuum gives out long before this
    default_arm = 10,
    tube_diameter = 0.1,
    leak_per_tile = 4e-10 * math.pi * 10,
    permeation_per_tile = 4e-9 * math.pi * 10,
    limits = {mass = 1.6, max_stages = 3, susp = 0.3, ground = 1, temperature = 300,
              laser_watts = 5, uhv = false, neg_coating = false},
    chamber_pumps = {"gw-prototype-turbo-pump", "gw-prototype-ion-pump"},
    pump_tee = 1,
    chamber_volume = 300,
    chamber_area = 3e4,
  },
}

-- Class keys by entity name. A class's `tubes` are its own tube and the beam tubes of
-- parts/ that join it (kind "tube", such as 3.5's long-run tube), which arms mix freely.
local Parts = require("shared.parts")
D.by_vertex, D.by_tube = {}, {}
for key, class in pairs(D.classes) do
  class.key = key
  class.tubes = {class.tube}
  for _, part in ipairs(Parts.list) do
    if part.kind == "tube" and part.tube_of == class.tube then class.tubes[#class.tubes + 1] = part.name end
  end
  D.by_vertex[class.vertex] = key
  for _, name in ipairs(class.tubes) do D.by_tube[name] = key end
end

-- Whether a square laser shines straight down an arm: it touches the side of the square
-- chamber opposite the arm, and the arm's axis runs through it. Given their centres and
-- half widths, and the arm's direction as a unit vector.
function D.shines_down(chamber, chamber_half, laser, laser_half, dir)
  local dx, dy = laser.x - chamber.x, laser.y - chamber.y
  local along = dx * dir.x + dy * dir.y
  local across = math.abs(dx * dir.y - dy * dir.x)
  return math.abs(along + chamber_half + laser_half) < 0.1 and across < laser_half - 0.1
end

return D
