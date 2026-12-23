-- Labs used to share the generic electric machine's noise profile. Reclassify those
-- already tracked; the next sample moves their weight to the lab's own spectrum.
if storage.env and storage.env.sources then
  for _, rec in pairs(storage.env.sources) do
    if rec.type == "lab" then rec.kind = "lab" end
  end
end
