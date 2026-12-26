--[[
The tech tree, shared by the data stage (which makes the technology prototypes,
prototypes/technology.lua) and the control stage (which reads the researched technologies to
work out each detector's parameters, and runs the technologies' hooks, scripts/tech_runtime.lua).

Each technology and milestone lives in a file of its own under tech/, listed in order in
tech/index.lua; tech/README.md describes the fields. This module loads them, fills in what
an era gives by default, and answers questions about the whole tree.

`detector` sets detector parameters. A parameter keeps the best value among all researched
technologies (see BETTER and RANKS), so the order of research does not matter.
]]

local Strain = require("shared.strain_data")

local M = {}

-- Default detector: the 1972 design.
M.defaults = {
  passes = 1,            -- delay-line passes per arm (Weiss section 4)
  finesse = 0,           -- arm cavity finesse; 0 means no Fabry-Perot cavities
  mirror_r = 0.995,      -- mirror reflectivity; limits the useful passes (Weiss section 5.1)
  recycling = 1,         -- power recycling factor
  signal_recycling = 1,  -- signal gain of a mirror at the dark port, over a band as much narrower
  rse = false,           -- that mirror set for resonant sideband extraction instead
  laser_watts = 0.5,     -- Weiss: 0.5 W at 5000 Angstrom
  wavelength = 5e-7,     -- m; longer light upconverts less scattered-light noise
  readout = "rf",        -- heterodyne ("rf"), with a sqrt(3/2) shot-noise penalty, DC ("dc")
                         -- or balanced homodyne ("bhd"), whose readout angle can be chosen
  readout_eff = 0.5,     -- Weiss: photodetector quantum efficiency 50%
  junk_light = 0,        -- light at a DC or homodyne photodetector that carries no signal, as a
                         -- share of the local oscillator: higher-order modes, from mismatched arms
                         -- and from scattering off the mirrors, and RF sidebands, that no output
                         -- mode cleaner has removed (scripts/detector/fittings.lua)
  squeeze_db = 0,        -- observed squeezing
  squeeze_fd = false,    -- frequency-dependent squeezing (filter cavity)
  max_stages = 1,        -- usable seismic isolation stages
  ground = 1,            -- residual ground motion after active isolation
  mass = 10,             -- test mass, kg (Weiss: 10 kg)
  susp = 1,              -- suspension thermal noise factor (steel wire = 1)
  coating = 1.3,         -- coating thermal noise factor: undoped tantala. Titania doping (2.18)
                         -- cuts the loss angle by about 40% (Harry et al. 2007), to 1, the
                         -- coatings of Advanced LIGO that scripts/noise.lua is fitted to
  temperature = 300,     -- test mass temperature, K
  nn = 1,                -- Newtonian noise remaining after subtraction
  freq = 1,              -- laser frequency noise coupling
  mode_cleaner = 1,      -- what an input mode cleaner leaves of the laser noise
  sr_detuning = false,   -- the signal-recycling mirror can be detuned (the Mizuno dial)
  squeeze_angle = false, -- the squeezing angle can be chosen (the two-photon formalism)
  scatter = 1,           -- scattered light factor
  uhv = false,           -- bakeout: 24 h at 200 C removes the walls' water (M890001 IV.D)
  h2_outgassing = 1.5e-10, -- Torr L/s/cm^2 of hydrogen after 1 h: standard 304L steel
  neg_coating = false,   -- NEG-coated tube walls pump hydrogen and water everywhere
  tcs = false,           -- thermal compensation: allows high power on the beam splitter
  pi_damping = false,    -- parametric instability dampers: allows high arm power
  pulsar = false,        -- continuous-wave search for the Crab pulsar
  relock = 10,           -- s to reacquire lock after a disturbance; local damping shortens it
  stage_q = 30,          -- quality factor of each isolation stage's pendulum mode; local damping lowers it
  snr_threshold = 8,     -- the signal-to-noise ratio at which a signal counts as a detection
  superattenuator = false, -- superattenuators over the chambers can stand in for active isolation
  sapphire_mass = 23,    -- kg: the heaviest sapphire test mass that can be grown (KAGRA's)
  absorption = 1,        -- what a cold test mass absorbs of the beam, as a share of KAGRA's
  cold_suspension = false, -- sapphire fibres carry a cold mass's heat away (2.42)
  heat_cap = false,      -- the interferometer lowers its power to keep within the heat budget (K.13)
  cooler_damping = false, -- cryocoolers do not shake the masses they cool (K.4)
}

-- Which direction is better for each numeric parameter.
M.BETTER = {
  passes = "max", finesse = "max", mirror_r = "max", signal_recycling = "max", recycling = "max", laser_watts = "max",
  readout_eff = "max", squeeze_db = "max", max_stages = "max", mass = "max",
  wavelength = "max", ground = "min", susp = "min", coating = "min", temperature = "min",
  nn = "min", stage_q = "min", junk_light = "min", freq = "min", mode_cleaner = "min", relock = "min", snr_threshold = "min", scatter = "min", h2_outgassing = "min",
  sapphire_mass = "max", absorption = "min",
}
-- Parameters that take one of a list of values, worst first.
M.RANKS = {
  readout = {"rf", "dc", "bhd"},
}

-- The base game's science packs, in the order a technology's `packs` counts them.
M.PACKS = {"automation-science-pack", "logistic-science-pack", "chemical-science-pack",
           "production-science-pack", "utility-science-pack", "space-science-pack"}

-- Strain data by the tier names the tech files use.
M.DATA = {basic = Strain.BASIC, intermediate = Strain.INTERMEDIATE, cosmological = Strain.COSMOLOGICAL}
M.DATA_TIER = {[Strain.BASIC] = 1, [Strain.INTERMEDIATE] = 2, [Strain.COSMOLOGICAL] = 3}

-- The gate of era 1: researching it reveals eras 2 and 3 and the KAGRA track.
M.GATE = "gw-observatory-proposals"

-- What each era gives its technologies unless they say otherwise. hidden_until: the
-- technology whose research reveals the era (techtree.md, "Occlusion and reveals").
M.ERAS = {
  {key = 0, dir = "era0", order = 0, packs = 1, data = false, hidden_until = "gw-general-relativity"},
  {key = 1, dir = "era1", order = 1, packs = 2, data = "basic", hidden_until = "gw-interferometric-detection"},
  {key = 2, dir = "era2", order = 2, packs = 3, data = "intermediate", hidden_until = M.GATE},
  {key = "K", dir = "kagra", order = 3, packs = 3, data = "intermediate", hidden_until = M.GATE},
  {key = 3, dir = "era3", order = 4, packs = 5, data = "cosmological", hidden_until = M.GATE},
}
M.era = {}
for _, e in ipairs(M.ERAS) do M.era[e.key] = e end

------------------------------------------------------------------------------
-- Loading
------------------------------------------------------------------------------

local function copy(t)
  local c = {}
  for k, v in pairs(t) do c[k] = v end
  return c
end

-- One technology as the rest of the mod sees it, with every default filled in.
local function normalise(t, module)
  local era = M.era[t.era]
  assert(era, module .. ": unknown era " .. tostring(t.era))
  t.module = module
  t.prerequisites = t.prerequisites or {}
  t.rewards = t.rewards or {}
  t.scripted = t.trigger ~= nil
  if not t.scripted and not t.research_trigger then
    t.packs = t.packs or era.packs
    local data = t.data
    if data == nil then data = era.data end
    t.data = data and assert(M.DATA[data], module .. ": unknown data " .. tostring(data)) or false
    t.data_per_unit = t.data_per_unit or 1
    t.time = t.time or (t.data == false and 15 or 30)
  end
  if t.hidden_until == nil then t.hidden_until = era.hidden_until end
  if t.hidden_until == false or t.hidden_until == t.name then t.hidden_until = nil end
  return t
end

M.all, M.techs, M.milestones, M.by_name, M.by_id = {}, {}, {}, {}, {}

local function add(t)
  assert(not M.by_name[t.name], "two technologies are called " .. t.name)
  M.all[#M.all + 1] = t
  M.by_name[t.name] = t
  M.by_id[t.id] = M.by_id[t.id] or {}
  table.insert(M.by_id[t.id], t)
  if t.scripted then M.milestones[#M.milestones + 1] = t else M.techs[#M.techs + 1] = t end
end

for _, module in ipairs(require("tech.index")) do
  local entry = require(module)
  if entry.levels then
    -- A technology in levels: each level is the entry with its own fields on top.
    for i, level in ipairs(entry.levels) do
      local t = copy(entry)
      t.levels = nil
      t.locale_key = entry.name
      t.level = i
      for k, v in pairs(level) do t[k] = v end
      add(normalise(t, module))
    end
  else
    add(normalise(copy(entry), module))
  end
end

------------------------------------------------------------------------------
-- Questions about the tree
------------------------------------------------------------------------------

-- The science packs and strain data that one unit of research costs, as Factorio's
-- ingredient list.
function M.ingredients(t)
  local list = {}
  for i = 1, t.packs do list[#list + 1] = {M.PACKS[i], 1} end
  if t.data then list[#list + 1] = {t.data, t.data_per_unit} end
  return list
end

-- Whether a technology starts out of sight.
function M.is_gated(t) return t.hidden_until ~= nil end

-- Every technology in an order the player could research them, prerequisites first,
-- otherwise in the order of tech/index.lua. /gw-next follows it.
function M.sequence()
  local done, order = {}, {}
  local function visit(t)
    if done[t.name] then return end
    done[t.name] = true
    for _, pre in ipairs(t.prerequisites) do
      if M.by_name[pre] then visit(M.by_name[pre]) end
    end
    order[#order + 1] = t
  end
  for _, t in ipairs(M.all) do visit(t) end
  return order
end

-- Everything a technology needs before it, as a set of names (mod technologies only).
function M.ancestors(t)
  local seen = {}
  local function walk(x)
    for _, pre in ipairs(x.prerequisites) do
      local p = M.by_name[pre]
      if p and not seen[pre] then
        seen[pre] = p
        walk(p)
      end
    end
  end
  walk(t)
  return seen
end

-- Reference detectors for the calibration scripts (tests/*_calibration.lua): what a force
-- has researched at each step of the tree. A technology or milestone stands for everything
-- needed to research it, itself included.
M.REFERENCES = {
  none = {},
  era1 = {era = 1},                         -- every technology of eras 0 and 1
  aligo = {tech = "gw-advanced-ligo"},
  aplus = {tech = "gw-milestone-aplus"},
  asharp = {tech = "gw-milestone-asharp"},
  voyager = {tech = "gw-milestone-voyager"},
  all = {all = true},
}

-- is_researched for a reference detector, by its key in M.REFERENCES.
function M.researched_at(key)
  local ref = assert(M.REFERENCES[key], "no reference detector " .. tostring(key))
  if ref.all then return function(name) return M.by_name[name] ~= nil end end
  local set = {}
  if ref.era then
    for _, t in ipairs(M.all) do
      if type(t.era) == "number" and t.era <= ref.era then set[t.name] = true end
    end
  elseif ref.tech then
    set = M.ancestors(M.by_name[ref.tech])
    set[ref.tech] = true
  end
  return function(name) return set[name] ~= nil end
end

local function better(k, old, new)
  local rule = M.BETTER[k]
  if rule == "max" then return math.max(old, new) end
  if rule == "min" then return math.min(old, new) end
  local ranks = M.RANKS[k]
  if ranks then
    local rank = {}
    for i, v in ipairs(ranks) do rank[v] = i end
    return (rank[new] or 0) > (rank[old] or 0) and new or old
  end
  return old or new
end

-- Detector parameters for a force: defaults improved by every researched technology.
-- class_key: a detector class (shared/detectors.lua), for technologies whose
-- class_detector applies to one class only. class_key is a class's key, or a list of
-- them for a detector of more than one kind, such as a KAGRA-type kilometre detector.
function M.detector_params(is_researched, class_key)
  local p = copy(M.defaults)
  local keys = type(class_key) == "table" and class_key or {class_key}
  for _, t in ipairs(M.all) do
    if (t.detector or t.class_detector) and is_researched(t.name) then
      for k, v in pairs(t.detector or {}) do p[k] = better(k, p[k], v) end
      for _, key in ipairs(keys) do
        local own = t.class_detector and t.class_detector[key]
        for k, v in pairs(own or {}) do p[k] = better(k, p[k], v) end
      end
    end
  end
  return p
end

-- The noise terms a force has not worked out yet, as a set, or nil if there are none.
function M.hidden_terms(is_researched)
  local hidden
  for _, t in ipairs(M.all) do
    if t.reveals and not is_researched(t.name) then
      hidden = hidden or {}
      for _, term in ipairs(t.reveals) do hidden[term] = true end
    end
  end
  return hidden
end

-- What a detector class's parts can make of those parameters. limits holds the best
-- value of each that they can use; a false limit switches a feature off.
function M.limit_params(p, limits)
  for k, v in pairs(limits or {}) do
    local rule = M.BETTER[k]
    if rule == "max" then p[k] = math.min(p[k], v)
    elseif rule == "min" then p[k] = math.max(p[k], v)
    elseif M.RANKS[k] then p[k] = better(k, v, p[k]) == p[k] and v or p[k]
    else p[k] = p[k] and v end
  end
  return p
end

return M
