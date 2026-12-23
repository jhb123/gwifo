--[[
Strain data: the science packs a locked detector produces. Its range for a binary
neutron star inspiral decides which one, whatever the detector was built from, and it
only ever produces one kind at a time (game choices throughout):

  below DETECTION_RANGE     basic data, written steadily, and no detections
  at or above it            intermediate data, a batch for each detection

Pure functions, no game API.
]]

local S = {}

S.BASIC = "gw-basic-strain-data"
S.INTERMEDIATE = "gw-intermediate-strain-data"

-- Mpc. Initial LIGO reached about 15 in its fifth science run (techtree.md).
S.DETECTION_RANGE = 10

-- Detections go as range cubed, the volume of space surveyed: 4 a minute at
-- DETECTION_RANGE, up to a cap that a range of about 25 Mpc reaches.
S.RATE_REF = 1 / 15
S.RATE_CAP = 1

-- A recorder takes no more basic data than this, so that a detector which is later
-- improved finds room there for its detections.
S.BASIC_CAP = 1000

function S.kind(range)
  return range >= S.DETECTION_RANGE and S.INTERMEDIATE or S.BASIC
end

-- Detections per second.
function S.detection_rate(range)
  if range < S.DETECTION_RANGE then return 0 end
  return math.min(S.RATE_CAP, S.RATE_REF * (range / S.DETECTION_RANGE) ^ 3)
end

-- Units of basic data per second. A prototype's range spans some five decades between its
-- first lock and its last upgrade, so the rate goes with the logarithm: about 2 a minute
-- at first lock, 14 a minute just short of detecting.
function S.basic_rate(range)
  if range >= S.DETECTION_RANGE then return 0 end
  return math.max(1, 14 + 2 * math.log(math.max(range, 1e-12) / S.DETECTION_RANGE, 10)) / 60
end

return S
