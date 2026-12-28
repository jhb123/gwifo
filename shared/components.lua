--[[
The categories of component that go into a chamber or a laser, and the items in each, the best
first. A slot takes one category, or for a prototype's arm mirrors two (scripts/gui/slots.lua), and each item's tooltip names its own
(prototypes/components.lua). The names are gw-category.<key> in locale/en/gwifo.cfg.
]]

return {
  ["pockels-cell"] = {"gw-pockels-cell"},
  ["laser-servo"] = {"gw-laser-servo"},
  ["frequency-reference"] = {"gw-frequency-reference"},
  ["squeezer"] = {"gw-squeezer"},
  ["beam-splitter"] = {"gw-beam-splitter"},
  ["photodetector"] = {"gw-ingaas-photodetector", "gw-photodetector"},
  ["delay-line-mirror"] = {"gw-delay-line-mirror"},
  ["input-test-mass"] = {"gw-input-test-mass"},
  ["power-recycling-mirror"] = {"gw-power-recycling-mirror"},
  ["signal-recycling-mirror"] = {"gw-signal-recycling-mirror"},
  ["mode-cleaner"] = {"gw-mode-cleaner"},
  ["output-mode-cleaner"] = {"gw-output-mode-cleaner"},
  ["filter-cavity"] = {"gw-km-filter-cavity", "gw-filter-cavity"},
  ["test-mass"] = {"gw-sapphire-test-mass", "gw-silicon-test-mass", "gw-fused-silica-test-mass", "gw-test-mass"},
  ["isolation"] = {"gw-seismic-isolation-stack"},
  ["type-a-tower"] = {"gw-type-a-tower", "gw-type-a-tower-damaged"},
  ["cryostat"] = {"gw-cryostat"},
  ["cryocooler"] = {"gw-cryocooler"},
}
