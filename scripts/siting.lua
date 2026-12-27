--[[
How good a piece of ground is for a detector: the share of its range that a detector keeps with
one of its chambers there. Pure functions, no game API, so plain Lua can check them
(tests/environment_calibration.lua).

The survey (scripts/survey.lua) asks this of a thousand places, so it takes a coarser grid than
the noise curve: the mean power of each GROUP points of the band, which keeps the power of
spectral lines that taking every third point would miss.
]]

local N = require("scripts.noise")
local G = require("scripts.ground")

local M = {}

M.GROUP = 3
-- The nearest a machine can stand to the middle of a chamber, in tiles.
M.NEAREST = 4
-- Sources in one square of BLOCK tiles count as one from further than FAR away, where they are
-- all at nearly the same distance.
M.BLOCK, M.FAR = 32, 128

local GROUPS = {}   -- {first, last, middle} indices into N.FREQS
for i = N.BAND_FIRST, N.BAND_LAST, M.GROUP do
  local last = math.min(i + M.GROUP - 1, N.BAND_LAST)
  GROUPS[#GROUPS + 1] = {i, last, math.floor((i + last) / 2)}
end

local QUIET = {}
for g = 1, #GROUPS do QUIET[g] = 0 end

--[[
What the range of one kind of detector depends on, for its parameters p and configuration c
(scripts/noise.lua). Plain data, so that it can be kept in storage.
]]
function M.reference(p, c)
  local curve = N.curve(p, c)
  local ref = {rest = {}, isolation = {}, length = c.length, scatter = N.scatter_amplitude(p, curve.optics),
               p = {ground = p.ground, nn = p.nn, wavelength = p.wavelength}}
  for g, group in ipairs(GROUPS) do
    local sum = 0
    for i = group[1], group[2] do
      for _, k in ipairs(N.TERMS) do
        if k ~= "env_seismic" and k ~= "env_newtonian" and k ~= "scatter" then sum = sum + curve.terms[k][i] ^ 2 end
      end
    end
    ref.rest[g] = sum / (group[2] - group[1] + 1)
    ref.isolation[g] = N.isolation(N.FREQS[group[3]], p, c.stages)
  end
  ref.quiet = M.range(ref, QUIET, 0)
  return ref
end

-- The range for ground noise of power d[g] (m^2/Hz) in each group and velocity v_rms (m/s).
-- Its scale is arbitrary: only ratios to ref.quiet mean anything.
function M.range(ref, d, v_rms)
  local sum = 0
  for g, group in ipairs(GROUPS) do
    local f = N.FREQS[group[3]]
    local a, b, s = N.factory_terms(f, ref.p, ref.isolation[g], ref.scatter, math.sqrt(d[g]) / N.METRES_PER_UNIT, 0, v_rms)
    local h2 = ref.rest[g] + (a * a + b * b + s * s) / (ref.length * ref.length)
    sum = sum + f ^ (-4 / 3) / h2 * (group[2] - group[1] + 1)
  end
  return math.sqrt(sum)
end

-- What a source of spectrum psd (at 10 m) gives a chamber at distance bucket b: the power in each
-- group, and the square of the velocity below 10 Hz.
function M.profile(psd, b)
  local t2, out = G.T2[b], {v2 = 0}
  for g, group in ipairs(GROUPS) do
    local sum = 0
    for i = group[1], group[2] do sum = sum + psd[i + G.OFFSET] * t2[i + G.OFFSET] end
    out[g] = sum / (group[2] - group[1] + 1)
  end
  for k = 1, G.K_LOW do
    local w = 2 * math.pi * G.FREQS[k]
    out.v2 = out.v2 + psd[k] * t2[k] * w * w * (G.HI[k] - G.LO[k])
  end
  return out
end

-- Sort sources, an array of {x, y, w = power weight, key}, into blocks for M.share_kept: each has
-- the weight and the middle of its parts.
function M.blocks(sources)
  local out, by_key = {}, {}
  for _, s in ipairs(sources) do
    local squares = by_key[s.key]
    if not squares then squares = {}; by_key[s.key] = squares end
    local square = math.floor(s.x / M.BLOCK) * 1e6 + math.floor(s.y / M.BLOCK)
    local block = squares[square]
    if not block then
      block = {x = 0, y = 0, w = 0, key = s.key, parts = {}}
      squares[square] = block
      out[#out + 1] = block
    end
    block.x, block.y, block.w = block.x + s.w * s.x, block.y + s.w * s.y, block.w + s.w
    block.parts[#block.parts + 1] = s
  end
  for _, block in ipairs(out) do block.x, block.y = block.x / block.w, block.y / block.w end
  return out
end

--[[
The share of its range, 0 to 1, that a detector keeps with its vertex chamber at x, y. blocks
comes from M.blocks, and profile(key, bucket) gives M.profile for a key's
spectrum. The two arms are perpendicular, so between them they feel all of the ground's motion,
whatever its direction.
]]
function M.share_kept(ref, blocks, x, y, profile)
  local weights = {}
  local function add(s, r)
    if r <= G.R_MAX then
      local b = G.bucket(math.max(r, M.NEAREST))
      local row = weights[s.key]
      if not row then row = {}; weights[s.key] = row end
      row[b] = (row[b] or 0) + s.w
    end
  end
  for _, block in ipairs(blocks) do
    local dx, dy = block.x - x, block.y - y
    local r = math.sqrt(dx * dx + dy * dy)
    if r > M.FAR then
      add(block, r)
    else
      for _, s in ipairs(block.parts) do
        local ex, ey = s.x - x, s.y - y
        add(s, math.sqrt(ex * ex + ey * ey))
      end
    end
  end
  local d, v2 = {}, 0
  for g = 1, #GROUPS do d[g] = 0 end
  -- In a fixed order, as sums of floats depend on it.
  local keys = {}
  for key in pairs(weights) do keys[#keys + 1] = key end
  table.sort(keys)
  for _, key in ipairs(keys) do
    local row = weights[key]
    for b = 1, G.NB do
      local w = row[b]
      if w then
        local from = profile(key, b)
        for g = 1, #d do d[g] = d[g] + w * from[g] end
        v2 = v2 + w * from.v2
      end
    end
  end
  return M.range(ref, d, math.sqrt(v2)) / ref.quiet
end

return M
