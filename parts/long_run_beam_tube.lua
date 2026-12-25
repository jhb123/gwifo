--[[
gw-long-run-beam-tube: unlocked by 3.5 Cosmic Explorer beam tube (tech/era3/beam_tube_40km.lua).
A cheaper beam tube for Cosmic Explorer's 40 km arms, which are 2000 tiles. The horizon
study names the beam tube as the dominant cost and asks for cheaper vacuum per kilometre:
this one takes a quarter of the steel of the kilometre tube for the same vacuum.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-long-run-beam-tube",
  kind = "tube",  -- building, machine, tube, component or item (parts/README.md)
  tube_of = "gw-beam-tube",
  status = "working",
  -- The kilometre tube makes 2 from 2 steel plates and a pipe; this makes 4.
  recipe = {ingredients = {{"steel-plate", 1}, {"pipe", 1}}, time = 1, count = 4},
  placeholder = {icon = "pipe", tint = {0.85, 0.8, 0.7}},
  -- Drawn as the kilometre tube, tinted; its icon is modelled in art/parts/long_run_beam_tube.py: just render-parts long_run_beam_tube.
  graphics = "graphics/parts/long-run-beam-tube/",
  done = {
    "A beam tube that joins the kilometre tube in an arm and costs a quarter of its steel.",
  },
}
