--[[
gw-sapphire-test-mass: unlocked by K.3 Cryogenic sapphire (tech/kagra/cryogenic_sapphire.lua).
A sapphire crystal mirror. Its mechanical loss falls when it is cooled, and it conducts heat
well, so it can be cold where fused silica cannot. Crystals grow only so large: a detector
with sapphire test masses has their mass, `sapphire_mass`, 23 kg until K.16 or 2.43
(scripts/detector/cryogenics.lua). Its absorption sets the heat it takes from the beam;
K.14 and the item's quality lower it.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-sapphire-test-mass",
  kind = "component",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"gw-polished-sapphire", 1}, {"gw-sputtering-target", 2}}, time = 20, category = "gw-coating"},
  -- Its icon is modelled in art/parts/sapphire_test_mass.py: just render-parts sapphire_test_mass.
  graphics = "graphics/parts/sapphire-test-mass/",
  done = {
    "A test mass for a KAGRA-type detector, whose thermal noise falls with `temperature`.",
    "Make it from a polished sapphire substrate coated in the coating chamber.",
  },
}
