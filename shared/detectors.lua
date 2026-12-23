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
    metres_per_tile = 20,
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
  prototype = {
    vertex = "gw-prototype-vertex-chamber", end_station = "gw-prototype-end-chamber",
    tube = "gw-prototype-beam-tube", laser = "gw-prototype-laser",
    recorder = "gw-prototype-data-box",
    metres_per_tile = 1,
    min_arm = 3,
    max_arm = 2000,          -- the vacuum gives out long before this
    default_arm = 10,
    tube_diameter = 0.1,
    leak_per_tile = 0,
    pump_tee = 1,
    chamber_volume = 300,
    chamber_area = 3e4,
  },
}

-- Class keys by entity name.
D.by_vertex, D.by_tube = {}, {}
for key, class in pairs(D.classes) do
  class.key = key
  D.by_vertex[class.vertex] = key
  D.by_tube[class.tube] = key
end

return D
