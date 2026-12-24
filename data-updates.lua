-- Let every lab that accepts red science also accept strain data.
local Strain = require("shared.strain_data")
for _, lab in pairs(data.raw.lab) do
  local accepts_red = false
  for _, input in pairs(lab.inputs or {}) do
    if input == "automation-science-pack" then accepts_red = true end
  end
  if accepts_red then
    for _, tier in ipairs(Strain.TIERS) do table.insert(lab.inputs, tier) end
  end
end
