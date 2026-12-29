--[[
Alerts when a detector loses lock: the game's own alert, beside the toolbar, which plays its
sound and takes the player to the detector on a click.

S.record_lock_loss sets v.alert = {tick, reason} for every loss, and the alert stands until the
detector locks again, or for LASTS ticks if it does not, as a player may have taken it apart on
purpose. It names what keeps the detector out of lock now, or what broke it if only the relocking
is left. A player who has the detector's window open can see why, and gets none.
]]

local S = require("scripts.detector.state")
local W = require("scripts.gui.widgets")

local M = {}

M.LASTS = 5 * 60 * 60

-- What the alert says of a reason that is not one of the status pane's problems, each of which
-- has a short form already.
local BRIEF = {
  ["gw.env-lock-loss-blast"] = {"gw.alert-blast"},
  ["gw.env-lock-loss-launch"] = {"gw.alert-launch"},
  ["gw.pi-lock-loss"] = {"gw.alert-instability"},
  ["gw.earthquake"] = {"gw.alert-earthquake"},
}

local function icon_of(v) return {type = "item", name = v.entity.name} end

-- The key of the reason, by which a change of it is known, and the reason in a few words.
local function reason_now(v)
  local reason = v.alert.reason
  for _, problem in ipairs(v.last and v.last.problems or {}) do
    if problem[1] ~= "gw.problem-relocking" then reason = problem break end
  end
  return reason[1], BRIEF[reason[1]] or W.short(reason)
end

local function remove(v)
  for _, player in pairs(v.entity.force.players) do
    player.remove_alert{entity = v.entity, type = defines.alert_type.custom, icon = icon_of(v)}
  end
end

local function watching(player, unit)
  local u = storage.facility_ui and storage.facility_ui[player.index]
  return u ~= nil and u.unit == unit
end

-- Once an update, when every detector's lock is settled. The game drops a custom alert after some
-- seconds, so it is given again each time.
function M.update(v)
  local alert = v.alert
  if not alert then return end
  if v.locked or game.tick - alert.tick > M.LASTS then
    remove(v)
    v.alert = nil
    return
  end
  local key, reason = reason_now(v)
  -- The text stays while the reason does, though a pressure in it may change each second: a new
  -- text would be a new alert.
  if alert.key ~= key then
    if alert.key then remove(v) end
    alert.key, alert.message = key, {"gw.alert-lock-lost", v.name or "?", reason}
  end
  for _, player in pairs(v.entity.force.connected_players) do
    if watching(player, v.unit) then
      player.remove_alert{entity = v.entity, type = defines.alert_type.custom, icon = icon_of(v)}
    else
      player.add_custom_alert(v.entity, icon_of(v), alert.message, true)
    end
  end
end

return M
