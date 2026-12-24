--[[
gw-gate-valve: unlocked by 2.10 Gate valves and vacuum sections (tech/era2/gate_valves.lua).
A large valve in the beam tube. Closed, it keeps one section under vacuum while another is opened.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-gate-valve",
  kind = "building",  -- building, machine, component or item (parts/README.md)
  size = 1,
  status = "placeholder",
  recipe = {ingredients = {{"steel-plate", 10}, {"pipe", 2}, {"electronic-circuit", 5}}, time = 5},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "pump", tint = {0.9, 0.6, 0.4}},
  graphics = nil,
  todo = {
    "Sit in line in a beam tube and split the arm's vacuum (scripts/vacuum.lua) into sections, so that a broken tube vents only its section.",
  },

  -- Runtime hooks (control stage).
  on_built = function(entity)
    -- TODO(game): Join the arm it sits in, as a pump chamber does (scripts/detector/geometry.lua scan_arm).
  end,
}
