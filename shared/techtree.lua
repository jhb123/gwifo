--[[
The tech tree, shared by the data stage (which makes the technology prototypes)
and the control stage (which reads the researched technologies to work out the
detector's parameters).

Epoch 1 is the prototype era (techtree.md, era 1), from Weiss's design of 1972,
LIGO-P720002, to the proposals for kilometre detectors. Later epochs follow the roadmap
in the LSC Instrument Science White Paper, 2024 edition, LIGO-T2300411 (in
docs/references). The `source` of each technology names the section of the
paper it comes from.

`detector` sets detector parameters. A parameter keeps the best value among all
researched technologies (see BETTER), so the order of research does not matter.
`data` names the strain data a technology costs (shared/strain_data.lua), or is
false for one that costs only ordinary science: whatever a player needs for a first
prototype to lock. Without it, the epoch's own data applies.
Milestones close the epochs: a milestone is a scripted technology that completes itself when
the detector reaches the milestone's condition.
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
  readout_eff = 0.5,     -- Weiss: photodetector quantum efficiency 50%
  squeeze_db = 0,        -- observed squeezing
  squeeze_fd = false,    -- frequency-dependent squeezing (filter cavity)
  max_stages = 1,        -- usable seismic isolation stages
  ground = 1,            -- residual ground motion after active isolation
  mass = 10,             -- test mass, kg (Weiss: 10 kg)
  susp = 1,              -- suspension thermal noise factor (steel wire = 1)
  coating = 1,           -- coating thermal noise factor
  temperature = 300,     -- test mass temperature, K
  nn = 1,                -- Newtonian noise remaining after subtraction
  freq = 1,              -- laser frequency noise coupling
  scatter = 1,           -- scattered light factor
  uhv = false,           -- bakeout: 24 h at 200 C removes the walls' water (M890001 IV.D)
  h2_outgassing = 1.5e-10, -- Torr L/s/cm^2 of hydrogen after 1 h: standard 304L steel
  neg_coating = false,   -- NEG-coated tube walls pump hydrogen and water everywhere
  tcs = false,           -- thermal compensation: allows high power on the beam splitter
  pi_damping = false,    -- parametric instability dampers: allows high arm power
  pulsar = false,        -- continuous-wave search for the Crab pulsar
}

-- Which direction is better for each numeric parameter.
M.BETTER = {
  passes = "max", finesse = "max", mirror_r = "max", signal_recycling = "max", recycling = "max", laser_watts = "max",
  readout_eff = "max", squeeze_db = "max", max_stages = "max", mass = "max",
  wavelength = "max", ground = "min", susp = "min", coating = "min", temperature = "min",
  nn = "min", freq = "min", scatter = "min", h2_outgassing = "min",
}

M.epochs = {
  {key = "prototype", data = Strain.BASIC, ingredients = {"automation-science-pack", "logistic-science-pack"}},
  {key = "aligo", data = Strain.INTERMEDIATE, ingredients = {"automation-science-pack", "logistic-science-pack", "chemical-science-pack"}},
  {key = "aplus", data = Strain.INTERMEDIATE, ingredients = {"automation-science-pack", "logistic-science-pack", "chemical-science-pack"}},
  {key = "asharp", data = Strain.INTERMEDIATE, ingredients = {"automation-science-pack", "logistic-science-pack", "chemical-science-pack", "production-science-pack"}},
  {key = "voyager", data = Strain.INTERMEDIATE, ingredients = {"automation-science-pack", "logistic-science-pack", "chemical-science-pack", "production-science-pack", "utility-science-pack"}},
  {key = "ce", data = Strain.INTERMEDIATE, ingredients = {"automation-science-pack", "logistic-science-pack", "chemical-science-pack", "production-science-pack", "utility-science-pack"}},
}

local function reward(type_name, modifier) return {type = type_name, modifier = modifier} end

M.techs = {
  ---------------------------------------------------------------------------
  -- Epoch 1: prototypes. The number is the technology's in techtree.md.
  ---------------------------------------------------------------------------
  -- What the first prototype needs, paid in ordinary science.
  {name = "gw-interferometric-detection", epoch = 1, icon = "radar", prerequisites = {"logistic-science-pack"},
   count = 30, data = false, source = "1.1", rewards = {}},
  {name = "gw-interferometry", epoch = 1, icon = "laser",
   prerequisites = {"gw-interferometric-detection", "steel-processing", "engine"},
   count = 50, data = false, source = "1.2",
   recipes = {"gw-prototype-vertex-chamber", "gw-prototype-end-chamber", "gw-prototype-beam-tube",
              "gw-prototype-turbo-pump", "gw-prototype-data-box", "gw-beam-splitter"},
   rewards = {}},
  {name = "gw-argon-laser", epoch = 1, icon = "laser-shooting-speed", prerequisites = {"gw-interferometry"},
   count = 40, data = false, detector = {laser_watts = 0.5}, recipes = {"gw-prototype-laser"},
   source = "1.10", rewards = {}},
  {name = "gw-fringe-lock", epoch = 1, icon = "circuit-network", prerequisites = {"gw-argon-laser"},
   count = 50, data = false, recipes = {"gw-photodetector"}, source = "1.11", rewards = {}},
  {name = "gw-pendulum-suspension", epoch = 1, icon = "steel-axe", prerequisites = {"gw-interferometry"},
   count = 40, data = false, detector = {mass = 10}, recipes = {"gw-test-mass"}, source = "1.22", rewards = {}},

  -- Theory. `reveals` names the noise terms (scripts/noise.lua) that a technology puts on
  -- the noise plot; until then they are only part of the total.
  {name = "gw-binary-pulsar", epoch = 1, icon = "space-science-pack", prerequisites = {"gw-interferometry"},
   count = 30, source = "1.4", rewards = {reward("laboratory-speed", 0.05)}},
  {name = "gw-orbital-decay", epoch = 1, icon = "space-science-pack", prerequisites = {"gw-binary-pulsar"},
   count = 50, source = "1.5", rewards = {reward("laboratory-speed", 0.05)}},
  {name = "gw-thermal-noise-theory", epoch = 1, icon = "flammables", prerequisites = {"gw-interferometry"},
   count = 30, reveals = {"suspension", "coating"}, source = "1.6",
   rewards = {reward("laboratory-productivity", 0.02)}},
  {name = "gw-quantum-noise", epoch = 1, icon = "discharge-defense-equipment", prerequisites = {"gw-fringe-lock"},
   count = 40, reveals = {"radiation"}, source = "1.7",
   rewards = {reward("laboratory-productivity", 0.02)}},

  -- Hardware for a better prototype, paid in basic strain data.
  {name = "gw-fused-silica", epoch = 1, icon = "low-density-structure",
   prerequisites = {"gw-pendulum-suspension", "gw-thermal-noise-theory"},
   count = 40, detector = {susp = 0.5}, source = "1.27", rewards = {reward("laboratory-speed", 0.05)}},
  {name = "gw-low-loss-mirrors", epoch = 1, icon = "solar-energy", prerequisites = {"gw-fused-silica"},
   count = 50, detector = {mirror_r = 0.9999}, source = "1.28", rewards = {reward("laboratory-speed", 0.05)}},
  {name = "gw-mode-cleaner", epoch = 1, icon = "fluid-handling", prerequisites = {"gw-fringe-lock"},
   count = 30, detector = {freq = 0.3}, source = "1.15",
   rewards = {reward("character-mining-speed", 0.2)}},
  {name = "gw-fabry-perot-cavities", epoch = 1, icon = "effect-transmission",
   prerequisites = {"gw-fringe-lock", "gw-low-loss-mirrors"},
   count = 60, detector = {finesse = 150}, source = "1.13", rewards = {reward("laboratory-speed", 0.1)}},
  {name = "gw-pound-drever-hall", epoch = 1, icon = "advanced-combinators",
   prerequisites = {"gw-fabry-perot-cavities"},
   count = 60, detector = {freq = 0.01}, source = "1.14", rewards = {reward("character-crafting-speed", 0.1)}},
  {name = "gw-nd-yag-laser", epoch = 1, icon = "laser-turret",
   prerequisites = {"gw-argon-laser", "gw-pound-drever-hall"},
   count = 60, detector = {laser_watts = 5, wavelength = 1.064e-6}, source = "1.17",
   rewards = {reward("character-mining-speed", 0.5)}},
  {name = "gw-power-recycling", epoch = 1, icon = "electric-energy-distribution-2",
   prerequisites = {"gw-pound-drever-hall"},
   count = 80, detector = {recycling = 10}, source = "1.16", rewards = {reward("worker-robot-speed", 0.1)}},
  {name = "gw-signal-recycling", epoch = 1, icon = "electric-energy-distribution-1",
   prerequisites = {"gw-power-recycling"},
   count = 80, detector = {signal_recycling = 1.5}, source = "1.19", rewards = {reward("laboratory-speed", 0.1)}},

  -- The gate to the kilometre detectors.
  {name = "gw-observatory-proposals", epoch = 1, icon = "production-science-pack",
   prerequisites = {"gw-orbital-decay", "gw-power-recycling", "gw-seismic-isolation-2", "gw-ultra-high-vacuum"},
   count = 150, recipes = {"gw-vertex-chamber", "gw-end-station", "gw-beam-tube", "gw-pump-turbo",
                           "gw-pump-ion", "gw-laser", "gw-data-recorder"},
   source = "1.9", rewards = {reward("laboratory-speed", 0.1)}},

  {name = "gw-delay-lines-1", epoch = 1, icon = "lamp", prerequisites = {"gw-fringe-lock"},
   count = 30, detector = {passes = 4}, source = "weiss-4",
   rewards = {reward("laboratory-speed", 0.1)}},
  {name = "gw-delay-lines-2", epoch = 1, icon = "lamp", prerequisites = {"gw-delay-lines-1"},
   count = 80, detector = {passes = 16}, source = "weiss-4",
   rewards = {reward("laboratory-speed", 0.15)}},
  {name = "gw-delay-lines-3", epoch = 1, icon = "lamp", prerequisites = {"gw-delay-lines-2"},
   count = 150, detector = {passes = 64}, source = "weiss-4",
   rewards = {reward("laboratory-speed", 0.2)}},
  {name = "gw-seismic-isolation-1", epoch = 1, icon = "mining-productivity", prerequisites = {"gw-pendulum-suspension"},
   count = 40, detector = {max_stages = 2}, recipes = {"gw-seismic-isolation-stack"}, source = "weiss-5-5",
   rewards = {reward("mining-drill-productivity-bonus", 0.1)}},
  {name = "gw-seismic-isolation-2", epoch = 1, icon = "mining-productivity", prerequisites = {"gw-seismic-isolation-1"},
   count = 100, detector = {max_stages = 3}, source = "weiss-5-5",
   rewards = {reward("mining-drill-productivity-bonus", 0.1)}},
  {name = "gw-ultra-high-vacuum", epoch = 1, icon = "fluid-handling", prerequisites = {"gw-ion-pumps"},
   count = 60, detector = {uhv = true}, source = "m890001-iv-d",
   rewards = {reward("laboratory-productivity", 0.05)}},
  -- The prototype's ion pump; the kilometre one comes with the proposals.
  {name = "gw-ion-pumps", epoch = 1, icon = "electric-energy-distribution-1", prerequisites = {"gw-interferometry"},
   count = 50, detector = {}, recipes = {"gw-prototype-ion-pump"}, source = "m890001-iv-c",
   rewards = {reward("character-running-speed", 0.1)}},

  ---------------------------------------------------------------------------
  -- Epoch 2: Advanced LIGO (white paper, "Achieving Advanced LIGO Design Sensitivity")
  ---------------------------------------------------------------------------
  -- Those that bring a detector towards its first detections, at 10 Mpc, cost basic data;
  -- tests/techtree_check.lua checks that they get there.
  -- The mirror at the dark port moves from signal recycling, which deepens the response
  -- over a narrow band, to resonant sideband extraction, which widens it. The noise model's
  -- shot noise is Advanced LIGO's as it stands, so this turns the signal-recycling factor off.
  {name = "gw-resonant-sideband-extraction", epoch = 2, icon = "effect-transmission",
   prerequisites = {"gw-observatory-proposals", "gw-signal-recycling", "chemical-science-pack"},
   count = 200, data = Strain.BASIC, detector = {finesse = 446, recycling = 43, rse = true}, source = "ins-1-1",
   rewards = {reward("laboratory-speed", 0.2), reward("worker-robot-speed", 0.1)}},
  {name = "gw-prestabilised-laser", epoch = 2, icon = "laser",
   prerequisites = {"gw-nd-yag-laser", "gw-observatory-proposals", "chemical-science-pack"},
   count = 200, data = Strain.BASIC, detector = {laser_watts = 125, freq = 0.001, wavelength = 1.064e-6}, source = "ins-5-1",
   rewards = {reward("character-crafting-speed", 0.25)}},
  {name = "gw-thermal-compensation", epoch = 2, icon = "nuclear-power",
   prerequisites = {"gw-prestabilised-laser", "gw-resonant-sideband-extraction", "gw-milestone-first-detection"},
   count = 250, detector = {tcs = true}, source = "ins-5-5",
   rewards = {reward("laboratory-productivity", 0.05)}},
  {name = "gw-output-mode-cleaner", epoch = 2, icon = "processing-unit",
   prerequisites = {"gw-mode-cleaner", "gw-resonant-sideband-extraction", "gw-milestone-first-detection"},
   count = 150, detector = {readout_eff = 0.9}, source = "ins-1-4",
   rewards = {reward("inserter-stack-size-bonus", 1)}},
  {name = "gw-cryopumps", epoch = 2, icon = "fluid-wagon",
   prerequisites = {"gw-ion-pumps", "gw-observatory-proposals", "chemical-science-pack"},
   count = 150, data = Strain.BASIC, detector = {}, recipes = {"gw-pump-cryo"}, source = "c960963",
   rewards = {reward("laboratory-speed", 0.1)}},
  {name = "gw-low-hydrogen-steel", epoch = 2, icon = "steel-processing",
   prerequisites = {"gw-ultra-high-vacuum", "gw-observatory-proposals", "chemical-science-pack"},
   count = 150, data = Strain.BASIC, detector = {h2_outgassing = 1e-12}, source = "m890001-iv-d",
   rewards = {reward("mining-drill-productivity-bonus", 0.05)}},
  {name = "gw-active-seismic-isolation", epoch = 2, icon = "advanced-material-processing-2",
   prerequisites = {"gw-seismic-isolation-2", "gw-observatory-proposals", "chemical-science-pack"},
   count = 200, data = Strain.BASIC, detector = {ground = 0.01}, source = "ins-4-1",
   rewards = {reward("mining-drill-productivity-bonus", 0.1)}},
  {name = "gw-quadruple-suspensions", epoch = 2, icon = "robotics",
   prerequisites = {"gw-active-seismic-isolation", "gw-milestone-first-detection"},
   count = 250, detector = {max_stages = 4, mass = 40, susp = 0.1}, source = "ins-4-1",
   rewards = {reward("worker-robot-storage", 1)}},
  {name = "gw-pulsar-search", epoch = 2, icon = "radar",
   prerequisites = {"gw-milestone-first-detection"},
   count = 200, detector = {pulsar = true}, source = "weiss-6",
   rewards = {reward("laboratory-productivity", 0.1)}},

  ---------------------------------------------------------------------------
  -- Epoch 3: A+ (white paper INS-1.1)
  ---------------------------------------------------------------------------
  {name = "gw-frequency-dependent-squeezing", epoch = 3, icon = "kovarex-enrichment-process",
   prerequisites = {"gw-milestone-aligo"},
   count = 400, detector = {squeeze_db = 6, squeeze_fd = true}, source = "ins-2-1",
   rewards = {reward("laboratory-speed", 0.25)}},
  {name = "gw-balanced-homodyne-readout", epoch = 3, icon = "circuit-network",
   prerequisites = {"gw-milestone-aligo"},
   count = 400, detector = {readout_eff = 0.95, freq = 0.0003}, source = "ins-2-3",
   rewards = {reward("bulk-inserter-capacity-bonus", 1)}},
  {name = "gw-low-loss-coatings", epoch = 3, icon = "low-density-structure",
   prerequisites = {"gw-milestone-aligo"},
   count = 400, detector = {coating = 0.71}, source = "ins-3-1",
   rewards = {reward("mining-drill-productivity-bonus", 0.1)}},
  {name = "gw-titanium-sublimation-pumps", epoch = 3, icon = "battery",
   prerequisites = {"gw-cryopumps", "gw-milestone-aligo"},
   count = 300, detector = {}, recipes = {"gw-pump-tsp"}, source = "virgo-2015",
   rewards = {reward("worker-robot-battery", 0.2)}},
  {name = "gw-scattered-light-baffles", epoch = 3, icon = "stone-wall",
   prerequisites = {"gw-milestone-aligo"},
   count = 300, detector = {scatter = 0.1}, source = "ins-2-2",
   rewards = {reward("character-inventory-slots-bonus", 10)}},

  ---------------------------------------------------------------------------
  -- Epoch 4: A# (white paper INS-1.2)
  ---------------------------------------------------------------------------
  {name = "gw-neg-pumps", epoch = 4, icon = "battery-equipment",
   prerequisites = {"gw-titanium-sublimation-pumps", "gw-milestone-aplus", "production-science-pack"},
   count = 500, detector = {}, recipes = {"gw-pump-neg"}, source = "zucker-2019",
   rewards = {reward("laboratory-productivity", 0.1)}},
  {name = "gw-heavy-test-masses", epoch = 4, icon = "steel-processing",
   prerequisites = {"gw-milestone-aplus", "production-science-pack"},
   count = 600, detector = {mass = 100, susp = 0.07}, source = "ins-4-3",
   rewards = {reward("worker-robot-speed", 0.3)}},
  {name = "gw-newtonian-noise-subtraction", epoch = 4, icon = "uranium-mining",
   prerequisites = {"gw-milestone-aplus", "production-science-pack"},
   count = 600, detector = {nn = 0.33}, source = "ins-1-6",
   rewards = {reward("mining-drill-productivity-bonus", 0.15)}},
  {name = "gw-parametric-instability-dampers", epoch = 4, icon = "speed-module-3",
   prerequisites = {"gw-milestone-aplus", "production-science-pack"},
   count = 500, detector = {pi_damping = true}, source = "ins-3-1",
   rewards = {reward("laboratory-productivity", 0.1)}},
  {name = "gw-megawatt-arms", epoch = 4, icon = "solar-energy",
   prerequisites = {"gw-parametric-instability-dampers", "gw-thermal-compensation"},
   count = 600, detector = {laser_watts = 250}, source = "ins-1-2",
   rewards = {reward("character-crafting-speed", 0.5)}},
  {name = "gw-10db-squeezing", epoch = 4, icon = "kovarex-enrichment-process",
   prerequisites = {"gw-frequency-dependent-squeezing", "gw-milestone-aplus"},
   count = 700, detector = {squeeze_db = 10}, source = "ins-2-1",
   rewards = {reward("laboratory-speed", 0.3)}},
  {name = "gw-crystalline-coatings", epoch = 4, icon = "productivity-module-3",
   prerequisites = {"gw-low-loss-coatings", "gw-milestone-aplus"},
   count = 700, detector = {coating = 0.4}, source = "ins-3-1",
   rewards = {reward("mining-drill-productivity-bonus", 0.15)}},

  ---------------------------------------------------------------------------
  -- Epoch 5: LIGO Voyager (white paper INS-1.2, INS-4.4, INS-5.3)
  ---------------------------------------------------------------------------
  {name = "gw-2-micron-laser", epoch = 5, icon = "laser-weapons-damage",
   prerequisites = {"gw-milestone-asharp", "utility-science-pack"},
   count = 1000, detector = {laser_watts = 300, scatter = 0.04, wavelength = 2e-6}, source = "ins-5-3",
   rewards = {reward("laboratory-productivity", 0.1)}},
  {name = "gw-cryogenic-silicon-test-masses", epoch = 5, icon = "rocket-silo",
   prerequisites = {"gw-2-micron-laser", "gw-heavy-test-masses"},
   count = 1200, detector = {mass = 200, temperature = 123, susp = 0.04}, source = "ins-4-4",
   rewards = {reward("worker-robot-speed", 0.4)}},
  {name = "gw-amorphous-silicon-coatings", epoch = 5, icon = "low-density-structure",
   prerequisites = {"gw-cryogenic-silicon-test-masses", "gw-crystalline-coatings"},
   count = 1200, detector = {coating = 0.2}, source = "ins-3-2",
   rewards = {reward("mining-drill-productivity-bonus", 0.2)}},
  {name = "gw-newtonian-noise-subtraction-2", epoch = 5, icon = "uranium-mining",
   prerequisites = {"gw-newtonian-noise-subtraction", "gw-milestone-asharp", "utility-science-pack"},
   count = 1000, detector = {nn = 0.1}, source = "ins-1-6",
   rewards = {reward("mining-drill-productivity-bonus", 0.2)}},

  ---------------------------------------------------------------------------
  -- Epoch 6: Cosmic Explorer (white paper INS-1.3)
  ---------------------------------------------------------------------------
  {name = "gw-km-filter-cavity", epoch = 6, icon = "space-science-pack",
   prerequisites = {"gw-milestone-voyager"},
   count = 2000, detector = {squeeze_db = 12}, source = "ins-1-3",
   rewards = {reward("laboratory-speed", 0.5)}},
  {name = "gw-cosmic-explorer-vacuum", epoch = 6, icon = "fluid-handling",
   prerequisites = {"gw-milestone-voyager"},
   count = 2000, detector = {scatter = 0.03, neg_coating = true}, source = "ins-1-3",
   rewards = {reward("laboratory-productivity", 0.2)}},
}

-- Milestones close each epoch. `range` is the binary neutron star range in Mpc,
-- `prototype_lock` the seconds a prototype must hold lock without a break, and
-- `basic_data` the basic strain data that a force's detectors must have recorded.
-- The Advanced LIGO, A+, and Voyager ranges are the white paper's design figures.
-- The A# and Cosmic Explorer ranges are game targets: the white paper gives none.
M.milestones = {
  {name = "gw-milestone-prototype-lock", epoch = 1, icon = "gate", prototype_lock = 600,
   prerequisites = {"gw-fringe-lock", "gw-pendulum-suspension"},
   rewards = {reward("laboratory-speed", 0.1)}},
  {name = "gw-milestone-strain-record", epoch = 1, icon = "automation-science-pack", basic_data = 100,
   prerequisites = {"gw-milestone-prototype-lock"},
   rewards = {reward("laboratory-productivity", 0.05)}},
  {name = "gw-milestone-first-detection", epoch = 2, icon = "radar",
   prerequisites = {"gw-observatory-proposals"}, first_detection = true,
   rewards = {reward("laboratory-speed", 0.1)}},
  {name = "gw-milestone-aligo", epoch = 2, icon = "laser", range = 173,
   prerequisites = {"gw-thermal-compensation", "gw-quadruple-suspensions", "gw-output-mode-cleaner",
                    "gw-cryopumps", "gw-low-hydrogen-steel"},
   rewards = {reward("laboratory-productivity", 0.1), reward("mining-drill-productivity-bonus", 0.1)}},
  {name = "gw-milestone-aplus", epoch = 3, icon = "kovarex-enrichment-process", range = 325,
   prerequisites = {"gw-frequency-dependent-squeezing", "gw-balanced-homodyne-readout",
                    "gw-low-loss-coatings", "gw-scattered-light-baffles", "gw-titanium-sublimation-pumps"},
   rewards = {reward("laboratory-productivity", 0.15), reward("mining-drill-productivity-bonus", 0.15)}},
  {name = "gw-milestone-asharp", epoch = 4, icon = "productivity-module-3", range = 600,
   prerequisites = {"gw-heavy-test-masses", "gw-newtonian-noise-subtraction", "gw-megawatt-arms",
                    "gw-10db-squeezing", "gw-crystalline-coatings", "gw-neg-pumps"},
   rewards = {reward("laboratory-productivity", 0.2), reward("mining-drill-productivity-bonus", 0.2)}},
  {name = "gw-milestone-voyager", epoch = 5, icon = "rocket-silo", range = 1100,
   prerequisites = {"gw-amorphous-silicon-coatings", "gw-newtonian-noise-subtraction-2"},
   rewards = {reward("laboratory-productivity", 0.25), reward("mining-drill-productivity-bonus", 0.25)}},
  {name = "gw-milestone-cosmic-explorer", epoch = 6, icon = "space-science-pack", range = 5000,
   prerequisites = {"gw-km-filter-cavity", "gw-cosmic-explorer-vacuum"},
   rewards = {reward("laboratory-productivity", 0.5), reward("mining-drill-productivity-bonus", 0.5)}},
}

-- Detector parameters for a force: defaults improved by every researched technology.
function M.detector_params(is_researched)
  local p = {}
  for k, v in pairs(M.defaults) do p[k] = v end
  for _, t in ipairs(M.techs) do
    if t.detector and is_researched(t.name) then
      for k, v in pairs(t.detector) do
        local rule = M.BETTER[k]
        if rule == "max" then p[k] = math.max(p[k], v)
        elseif rule == "min" then p[k] = math.min(p[k], v)
        else p[k] = p[k] or v end
      end
    end
  end
  return p
end

-- Everything after the first epoch stays out of sight until this is researched
-- (prototypes/technology.lua, and sync_reveal in control.lua).
M.GATE = "gw-observatory-proposals"
function M.is_gated(t) return t.epoch > 1 end

-- The noise terms a force has not worked out yet, as a set, or nil if there are none.
function M.hidden_terms(is_researched)
  local hidden
  for _, t in ipairs(M.techs) do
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
    else p[k] = p[k] and v end
  end
  return p
end

return M
