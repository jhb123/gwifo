--[[
Strain data: the science packs a locked detector produces. Its range for a binary
neutron star inspiral decides which one, whatever the detector was built from, and it
only ever produces one kind at a time (game choices throughout):

  below DETECTION_RANGE     basic data, written steadily, and no detections
  at or above it            intermediate data, a batch for each detection
  at or above COSMOLOGICAL_RANGE   cosmological data, a batch for each detection

Pure functions, no game API.
]]

local S = {}

S.BASIC = "gw-basic-strain-data"
S.INTERMEDIATE = "gw-intermediate-strain-data"
S.COSMOLOGICAL = "gw-cosmological-strain-data"
-- In order of tier.
S.TIERS = {S.BASIC, S.INTERMEDIATE, S.COSMOLOGICAL}

-- Mpc. Initial LIGO reached about 15 in its fifth science run (techtree.md).
S.DETECTION_RANGE = 10
-- Mpc. Near the A+ design range, 325 Mpc, and above the game's Advanced LIGO, 173 Mpc
-- (techtree.md, "Strain data"). It is not yet calibrated (techtree.md, open questions).
S.COSMOLOGICAL_RANGE = 300

-- Detections go as range cubed, the volume of space surveyed: 4 a minute at
-- DETECTION_RANGE, up to a cap that a range of about 25 Mpc reaches.
S.RATE_REF = 1 / 15
S.RATE_CAP = 1

-- A recorder takes no more basic data than this, so that a detector which is later
-- improved finds room there for its detections.
S.BASIC_CAP = 1000

function S.kind(range)
  if range >= S.COSMOLOGICAL_RANGE then return S.COSMOLOGICAL end
  return range >= S.DETECTION_RANGE and S.INTERMEDIATE or S.BASIC
end

-- Signals per second loud enough for a detector of this range, however many it is let detect.
function S.signal_rate(range) return S.RATE_REF * (range / S.DETECTION_RANGE) ^ 3 end

-- Detections per second.
function S.detection_rate(range)
  if range < S.DETECTION_RANGE then return 0 end
  return math.min(S.RATE_CAP, S.signal_rate(range))
end

-- Units of basic data per second. A prototype's range spans some five decades between its
-- first lock and its last upgrade, so the rate goes with the logarithm: about 2 a minute
-- at first lock, 14 a minute just short of detecting.
function S.basic_rate(range)
  if range >= S.DETECTION_RANGE then return 0 end
  return math.max(1, 14 + 2 * math.log(math.max(range, 1e-12) / S.DETECTION_RANGE, 10)) / 60
end

return S
