--[[
The mod's console commands. /gw-next and /gw-event step through the mod's events
(scripts/sequence.lua); the rest build demos and help try the mod (docs/guide.md, "Try it").
]]

local MirrorFactory = require("scripts.mirror_factory")
local Gallery = require("scripts.gallery")
local Env = require("scripts.environment")
local Factory = require("scripts.demo_factory")
local Demos = require("scripts.demos")
local Sequence = require("scripts.sequence")
local PartsRuntime = require("scripts.parts_runtime")
local S = require("scripts.detector.state")
local KM, BENCH, gps, gps_pos = S.KM, S.BENCH, S.gps, S.gps_pos

commands.add_command("gw-demo", {"gw.command-demo"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local n = tonumber(cmd.parameter) or KM.default_arm
  n = Demos.clamp_arm(KM, n)
  local pos = {x = player.position.x + 6, y = player.position.y + 4}
  local vertex, blocker = Demos.build(player.surface, pos, player.force, n)
  if vertex then
    player.print({"gw.demo-built", gps(vertex)})
  else
    player.print({"gw.demo-blocked", gps(blocker)})
  end
end)

commands.add_command("gw-demo-prototype", {"gw.command-demo-prototype"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  -- A demo longer than 100 m could not lock; the limit only keeps the site small.
  local n = math.min(200, Demos.clamp_arm(BENCH, tonumber(cmd.parameter) or BENCH.default_arm))
  local pos = {x = player.position.x + 8, y = player.position.y + 8}
  local vertex, blocker = Demos.build_prototype(player.surface, pos, player.force, n)
  if vertex then
    player.print({"gw.demo-prototype-built", gps(vertex)})
  else
    player.print({"gw.demo-blocked", gps(blocker)})
  end
end)

commands.add_command("gw-demo-kagra", {"gw.command-demo-kagra"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local n = Demos.clamp_arm(KM, tonumber(cmd.parameter) or Demos.KAGRA_ARM)
  local pos = {x = player.position.x + 10, y = player.position.y + 8}
  local vertex, blocker = Demos.build_kagra(player.surface, pos, player.force, n)
  if vertex then
    player.print({"gw.demo-kagra-built", n, gps(vertex)})
  else
    player.print({"gw.demo-blocked", gps(blocker)})
  end
end)

commands.add_command("gw-demo-mirrors", {"gw.command-demo-mirrors"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local pos = {x = player.position.x + 4, y = player.position.y + 6}
  local f, blocker = MirrorFactory.build(player.surface, player.force, pos)
  if not f then
    player.print({"gw.demo-blocked", gps(blocker)})
    return
  end
  player.print({"gw.demo-mirrors-built", gps(f.chest or player)})
end)

commands.add_command("gw-fast", {"gw.command-fast"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not (player and player.character) then return end
  local bonus = math.max(0, math.min(50, tonumber(cmd.parameter) or 4))
  player.character_running_speed_modifier = bonus
  player.print({"gw.fast-set", string.format("%g", bonus + 1)})
end)

commands.add_command("gw-demo-factory", {"gw.command-demo-factory"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local n = tonumber(cmd.parameter) or 200
  n = Demos.clamp_arm(KM, n)
  local pos = {x = player.position.x + 6, y = player.position.y + 4}
  local vertex, blocker = Demos.build_factory(player.surface, pos, player.force, n)
  if not vertex then
    player.print({"gw.demo-blocked", gps(blocker)})
    return
  end
  player.print({"gw.demo-factory-built", n, gps(vertex)})
end)

commands.add_command("gw-factory", {"gw.command-factory"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local arg = (cmd.parameter or ""):lower()
  local running
  if arg == "on" then running = true
  elseif arg == "off" then running = false
  else running = not (storage.demo_factory and storage.demo_factory.running) end
  local n = Factory.set_running(running)
  player.print({running and "gw.factory-on" or "gw.factory-off", n})
end)

commands.add_command("gw-demo-max", {"gw.command-demo-max"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local n = tonumber(cmd.parameter) or KM.max_arm
  n = Demos.clamp_arm(KM, n)
  local pos = {x = player.position.x + 6, y = player.position.y + 4}
  local vertex, blocker = Demos.build(player.surface, pos, player.force, n)
  if not vertex then
    player.print({"gw.demo-blocked", gps(blocker)})
    return
  end
  Demos.research_all(player.force)
  player.print({"gw.demo-max-built", n, gps(vertex)})
end)

commands.add_command("gw-kit", {"gw.command-kit"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local n = tonumber(cmd.parameter) or KM.default_arm
  n = Demos.clamp_arm(KM, n)
  local spilled = false
  for _, entry in ipairs(Demos.kit_contents(n)) do
    local name, count = entry[1], entry[2]
    local got = player.insert{name = name, count = count}
    if got < count then
      player.surface.spill_item_stack{position = player.position, stack = {name = name, count = count - got},
                                      enable_looted = true, force = player.force}
      spilled = true
    end
  end
  player.print({"gw.kit-given", n})
  if spilled then player.print({"gw.kit-spilled"}) end
end)

commands.add_command("gw-gallery", {"gw.command-gallery"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local arg = cmd.parameter and cmd.parameter:lower() or ""
  if arg == "clear" then
    player.print({"gw.gallery-cleared", Gallery.clear() + PartsRuntime.clear()})
  elseif arg == "parts" or PartsRuntime.find(arg) then
    -- Every part beside the player, or one part on its own.
    local list = arg == "parts" and PartsRuntime.list or {PartsRuntime.find(arg)}
    local origin = {x = player.position.x + 4, y = player.position.y + 3}
    local g, blocker = PartsRuntime.build(player.surface, origin, player.force, list)
    if g then
      player.print({"gw.gallery-parts-built", #list, gps_pos(player.surface, origin)})
    else
      player.print({"gw.demo-blocked", gps(blocker)})
    end
  elseif arg == "night" or arg == "day" then
    Gallery.set_night(player.surface, arg == "night")
    player.print({"gw.gallery-" .. arg})
  else
    local origin = {x = player.position.x + 8, y = player.position.y - 4}
    local g, blocker = Gallery.build(player.surface, origin, player.force)
    if g then
      player.print({"gw.gallery-built", gps_pos(player.surface, origin)})
    else
      player.print({"gw.demo-blocked", gps(blocker)})
    end
  end
end)

commands.add_command("gw-env", {"gw.command-env"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local st = Env.stats()
  player.print({"gw.env-stats", st.sources, st.active, st.groups, st.transients})
end)

commands.add_command("gw-next", {"gw.command-next"}, function(cmd)
  local player = cmd.player_index and game.get_player(cmd.player_index)
  local force = player and player.force or game.forces.player
  Sequence.command(force, player or game, cmd.parameter)
end)

commands.add_command("gw-event", {"gw.command-event"}, function(cmd)
  local player = cmd.player_index and game.get_player(cmd.player_index)
  local force = player and player.force or game.forces.player
  Sequence.event(force, player or game, cmd.parameter)
end)
