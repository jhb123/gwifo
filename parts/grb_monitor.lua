--[[
gw-grb-monitor: unlocked by 2.5 Gamma-ray burst monitor (tech/era2/gamma_ray_burst_monitor.lua).
A satellite that watches the whole sky for gamma-ray bursts. Launch it from a rocket silo.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-grb-monitor",
  kind = "item",  -- building, machine, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"satellite", 1}}, time = 10},
  -- A rocket silo launches it as soon as it is loaded, as it does a satellite, and
  -- scripts/parts_runtime.lua marks the force's monitor as in orbit.
  send_to_orbit_mode = "automated",
  placeholder = {icon = "satellite", tint = {1.0, 0.75, 0.4}},
  -- Its icon is modelled in art/parts/grb_monitor.py: just render-parts grb_monitor.
  graphics = "graphics/parts/grb-monitor/",
  done = {
    "Launch it from a rocket silo and mark the force's monitor as in orbit (storage.grb_in_orbit[force index] = true), which GW170817 (M2.5) needs.",
  },
}
